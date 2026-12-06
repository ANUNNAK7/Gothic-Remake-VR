local i18n=require('gothic_i18n')
-- The native recipe menu owns the selection, quantity and crafting action.
-- Right-stick edges are submitted to its setters while this canvas owns input.
local Cards={}
local stations={['action.crafting.cook.cauldron']='pot',['space.cauldron']='pot',
    ['action.crafting.cook.pan']='pan',['space.pan']='pan',
    ['action.crafting.alchemy']='alchemy',['space.alchemylab']='alchemy'}

function Cards.page(index,count)
    local first=math.max(1,math.min(index-1,count-2))
    return first,math.min(count,first+2)
end

function Cards.layout(w,h,u,v,rows,ingredients)
    local height=104+rows*56+(ingredients>0 and (52+ingredients*44) or 0)
    local scale=math.min(w*.33/480,h*.66/height)
    local right=math.max(.34,math.min(.40,u-.14))*w
    local y=math.max(.045*h,math.min(h*.85-scale*height,(v-.20)*h-scale*height*.5))
    return math.max(.04*w,right-480*scale),y,scale,height
end

function Cards.new(api,valid,asset)
    local self={elapsed=0,moves={}}
    -- XInput only records cardinal edges. All reads/writes to the actual
    -- UCraftingMenu occur on the game tick, with a verified owner.
    function self.buttons(a,x)
        if x and not self.x_down then self.back_pending=true end
        if not a or x then self.hold_time=0;self.hold_recipe=nil;self.a_spent=false end
        self.a_down=a and not x
        self.x_down=x
        if self.a_down or x then self.moves={};self.repeat_after=nil end
    end
    function self.capture(direction,buttons)
        local changed=direction~=self.held
        self.held=direction
        if not self.input_ready then return false end

        if self.a_down or self.x_down or self.back_pending then
            self.moves={};self.repeat_after=nil
        elseif direction==0 then self.repeat_after=nil
        elseif changed then
            if #self.moves<8 then self.moves[#self.moves+1]=direction end
            self.repeat_after=.40
        end
        return true
    end
    local classes={}
    local function cls(name)
        if not classes[name] then classes[name]=assert(api:find_uobject('Class /Script/'..name),name) end
        return classes[name]
    end
    local function cdo(name) return cls(name):get_class_default_object() end
    local function vec(x,y)
        if not self.vec_type then self.vec_type=api:find_uobject('ScriptStruct /Script/CoreUObject.Vector2D') end
        local val=StructObject.new(self.vec_type);val.X=x;val.Y=y
        return val
    end
    local function tint(r,g,b,a)
        if not self.color_type then self.color_type=api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor') end
        local color=StructObject.new(self.color_type);color.R=r;color.G=g;color.B=b;color.A=a
        return color
    end
    local function log(status,err)
        if not json or self.status==status and self.error==err then return end
        self.status,self.error=status,err
        pcall(json.dump_file,'gothic_vr_recipe_cards.json',{status=status,error=err,station=self.kind},0)
    end
    local function restore()
        for node,opacity in pairs(self.hidden or {}) do
            if valid(node) then pcall(function()
                if node:GetRenderOpacity()==0 then node:SetRenderOpacity(opacity) end
            end) end
        end
        self.hidden={}
    end
    function self.close(abandon)
        if not abandon then
            restore()
            if valid(self.layer) then pcall(function()self.layer:RemoveFromParent() end) end
        end
        self.root=nil;self.layer=nil;self.hidden=nil;self.rows=nil;self.host=nil;self.placement=nil
        self.stick=nil;self.back=nil;self.lang=nil;self.action=nil;self.fill=nil;self.fill_slot=nil;self.footer_slot=nil
        self.session=nil;self.kind=nil;self.layer_slot=nil;self.card_slot=nil
        self.bg=nil;self.bg_slot=nil;self.cards=nil
        self.requirements=nil;self.requirements_slot=nil;self.title=nil;self.title_slot=nil
        self.input_ready=false;self.repeat_after=nil;self.moves={};self.a_down=false;self.feedback=nil;self.footer=nil;self.x_down=false;self.back_pending=false;self.hold_recipe=nil;self.hold_time=0;self.a_spent=false
    end
    local function spawn(root,name)
        return assert(cdo('Engine.GameplayStatics'):SpawnObject(cls('UMG.'..name),root.WidgetTree),name)
    end
    local function child(parent,widget,x,y,w,h)
        local slot=assert(parent:AddChildToCanvas(widget))
        slot:SetPosition(vec(x,y));slot:SetSize(vec(w,h))
        return slot
    end
    local function rectangle(root,parent,x,y,w,h,color)
        local img=spawn(root,'Image')
        img:SetBrushFromTexture(self.white,false);img:SetColorAndOpacity(color)
        local slot=child(parent,img,x,y,w,h)
        return img,slot
    end
    local function fitted_label(root,parent,x,y,w,h)
        local text=spawn(root,'TextBlock')
        local fit=spawn(root,'ScaleBox')
        fit:SetVisibility(3) -- HitTestInvisible
        fit:SetStretch(2) -- ScaleToFit
        fit:SetStretchDirection(1) -- DownOnly
        local content=assert(fit:SetContent(text))
        content:SetHorizontalAlignment(1)
        content:SetVerticalAlignment(2)
        -- Leave room for the font's final pixel-rounded advances at VR UI scale.
        return text,child(parent,fit,x,y,w*.93,h-2)
    end
    local function mount(root,s)
        local as=api:find_uobject('ASClass /Script/Angelscript.GothicVRRecipeCards') or
            api:find_uobject('Class /Script/Angelscript.GothicVRRecipeCards')
        self.bridge=assert(as,'recipe bridge'):get_class_default_object()
        self.white=assert(asset('Texture2D','/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture'))
        local host=root.WidgetTree.RootWidget
        -- Nested SafeZone, ScaleBox and SizeBox wrappers have only one child.
        -- Preserve them so the new panel inherits the game's viewport scaling.
        for i=1,10 do
            if host:is_a(cls('UMG.CanvasPanel')) or host:is_a(cls('UMG.Overlay')) then break end
            assert(host:GetChildrenCount()==1,'no full-size recipe panel')
            host=host:GetChildAt(0)
        end
        self.root,self.host,self.session,self.kind=root,host,s,s.kind
        self.hidden,self.rows={},{}
        self.layer=spawn(root,'CanvasPanel')
        self.layer:SetVisibility(3);self.layer:SetRenderOpacity(0)
        if host:is_a(cls('UMG.CanvasPanel')) then
            self.layer_slot=host:AddChildToCanvas(self.layer);self.layer_slot:SetZOrder(100)
        else
            self.layer_slot=nil
            local slot=assert(host:AddChildToOverlay(self.layer))
            slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
        end
        self.cards=spawn(root,'CanvasPanel')
        self.card_slot=child(self.layer,self.cards,0,0,480,400)
        self.cards:SetRenderTransformPivot(vec(0,0))
        self.bg,self.bg_slot=rectangle(root,self.cards,0,0,480,400,tint(.032,.021,.012,.94))
        self.requirements,self.requirements_slot=rectangle(root,self.cards,0,0,480,44,tint(.048,.038,.022,.97))
        self.title,self.title_slot=fitted_label(root,self.cards,14,0,444,34)
        self.lang=nil
        self.footer=spawn(root,'CanvasPanel')
        self.footer_slot=child(self.cards,self.footer,0,0,480,80)
        rectangle(root,self.footer,0,0,480,80,tint(.046,.031,.017,.97))
        self.stick=fitted_label(root,self.footer,14,3,458,34)
        self.action=fitted_label(root,self.footer,14,39,290,34)
        self.back=fitted_label(root,self.footer,320,39,150,34)
        self.fill,self.fill_slot=rectangle(root,self.footer,14,74,1,4,tint(.94,.69,.30,1))
    end
    local function update_feedback(root,lang)
        local bar=root.W_CraftingProgressBar
        local progress
        if valid(bar) then
            local ok,fraction=pcall(function()
                local anim=bar.Anim_Fill
                if valid(anim) and bar:IsAnimationPlaying(anim) then
                    local start,finish=anim:GetStartTime(),anim:GetEndTime()
                    if finish>start then return (bar:GetAnimationCurrentTime(anim)-start)/(finish-start) end
                end
            end)
            if ok and fraction then progress=math.max(0,math.min(1,fraction)) end
        end
        local brewing=self.kind=='alchemy'
        if self.lang~=lang then
            self.lang=lang
            self.bridge:SetSectionCaption(self.title,i18n.text('ingredients',lang))
            self.bridge:SetSectionCaption(self.stick,i18n.text('recipe_stick',lang))
            self.bridge:SetSectionCaption(self.back,i18n.text('recipe_back',lang))
        end
        local key=progress and (brewing and 'brewing' or 'cooking') or
            (self.a_down and (brewing and 'brew_hold' or 'cook_hold') or (brewing and 'brew' or 'cook'))
        local state=i18n.text(key,lang)
        if self.feedback~=state then
            self.bridge:SetSectionCaption(self.action,state)
            self.fill:SetVisibility(progress and 3 or 1)
            self.feedback=state
        end
        if progress then self.fill_slot:SetSize(vec(math.max(1,280*progress),4)) end
    end
    local function navigate(menu,direction)
        local before=menu:GetCurrentRecipeIndex()
        local qty=menu:GetCraftingQuantity()
        local selected=menu:GetCurrentRecipeUIData()
        local list=menu.m_RecipeUIData
        if not list or before<0 or list[before+1]~=selected or not valid(selected) then return end
        if direction==1 or direction==2 then
            local to=math.max(0,math.min(#list-1,before+(direction==2 and 1 or -1)))
            if to~=before then
                menu:SetCurrentRecipeUIData(list[to+1])
                if menu:GetCurrentRecipeIndex()~=to then menu:SetCurrentRecipeIndex(to) end
                if menu:GetCurrentRecipeUIData()==list[to+1] then
                    menu:SetCraftingQuantity(1)
                    menu:UpdateIngredientInventory(list[to+1])
                    menu:UpdateProductInventory(list[to+1])
                end
            end
        elseif (direction==4 or direction==8) and menu:CanCraftMultipleItems() then
            local to=math.max(1,math.min(selected:GetCraftableAmount(),qty+(direction==8 and 1 or -1)))
            if to~=qty then menu:SetCraftingQuantity(to) end
        end
        if json then pcall(json.dump_file,'gothic_vr_recipe_input.json',{station=self.kind,direction=direction,
            from=before,to=menu:GetCurrentRecipeIndex(),old_quantity=qty,quantity=menu:GetCraftingQuantity(),rows=#list},0) end
    end
    local function row(id,y,is_recipe)
        local card=self.rows[id]
        if not card then
            local root=self.root
            local box=spawn(root,'CanvasPanel')
            local height=is_recipe and 52 or 40
            card={box=box,slot=child(self.cards,box,8,y,464,height)}
            self.rows[id]=card
            card.bg=rectangle(root,box,0,0,464,height,tint(.10,.083,.052,.96))
            if is_recipe then
                card.selection=rectangle(root,box,0,0,4,height,tint(.94,.69,.30,1))
            end
            card.icon=spawn(root,'Image');child(box,card.icon,6,3,height-6,height-6)
            card.text=fitted_label(root,box,height+5,3,452-height,height-6)
        end
        if card.y~=y then card.slot:SetPosition(vec(8,y));card.y=y end
        card.box:SetVisibility(3)
        return card
    end
    local function refresh(root,pc,s)
        local menu=root.W_CraftingMenu
        local list,selected=menu.m_RecipeUIData,menu:GetCurrentRecipeUIData()
        assert(list and #list>0 and valid(selected),'waiting_for_recipes')
        local index=menu:GetCurrentRecipeIndex()+1
        assert(list[index]==selected,'waiting_for_selection')
        local ingredients=selected:GetIngredients()
        assert(ingredients,'waiting_for_ingredients')
        if self.root~=root or self.session~=s then self.close(false);mount(root,s) end
        local first,last=Cards.page(index,#list)
        local shown={}
        local qty=menu:GetCraftingQuantity()
        local lang=i18n.language()
        for i=first,last do
            local r=list[i]
            local id='r'..(i-first);shown[id]=true
            local c=row(id,8+(i-first)*56,true)
            local chosen=i==index
            local craftable=r:IsCraftable()
            if c.lang~=lang or c.data~=r or c.chosen~=chosen or c.qty~=qty or c.craftable~=craftable then
                assert(self.bridge:PaintRecipe(c.text,c.icon,r,chosen,qty),'waiting_for_recipe_icon')
                c.bg:SetColorAndOpacity(chosen and tint(.29,.18,.067,1) or tint(.092,.070,.045,.98))
                c.selection:SetVisibility(chosen and 3 or 1)
                c.lang=lang
                c.data,c.chosen,c.qty,c.craftable=r,chosen,qty,craftable
            end
        end
        local count=last-first+1
        for i,data in ipairs(ingredients) do
            local id='i'..i;shown[id]=true
            local c=row(id,60+count*56+(i-1)*44,false)
            local owned=data:GetAvailableAmount()
            if c.lang~=lang or c.data~=data or c.owner~=selected or c.owned~=owned or c.qty~=qty then
                assert(self.bridge:PaintIngredient(c.text,c.icon,menu,data,i-1),'waiting_for_ingredient')
                c.lang=lang
                c.data,c.owner,c.owned,c.qty=data,selected,owned,qty
            end
        end
        for id,c in pairs(self.rows) do if not shown[id] then c.box:SetVisibility(1) end end
        local size=cdo('UMG.SlateBlueprintLibrary'):GetLocalSize(self.host:GetCachedGeometry())
        assert(size.X>100 and size.Y>80,'waiting_for_geometry')
        local u,v=.5,.50
        if valid(s.actor) then pcall(function()
            local loc=s.actor:K2_GetActorLocation()
            local pixel=vec(0,0)
            local viewport=cdo('UMG.WidgetLayoutLibrary'):GetViewportSize(root)
            if viewport.X>0 and viewport.Y>0 and pc:ProjectWorldLocationToScreen(loc,pixel,false) then
                u,v=pixel.X/viewport.X,pixel.Y/viewport.Y
            end
        end) end
        local x,y,scale,height=Cards.layout(size.X,size.Y,u,v,count,#ingredients)
        local prev=self.placement
        if not prev or prev.w~=size.X or prev.h~=size.Y or prev.height~=height or
            math.abs(prev.x-x)>1 or math.abs(prev.y-y)>1 then
            if self.layer_slot then self.layer_slot:SetSize(vec(size.X,size.Y)) end
            self.card_slot:SetPosition(vec(x,y));self.card_slot:SetSize(vec(480,height))
            self.bg_slot:SetSize(vec(480,16+count*56))
            self.requirements_slot:SetPosition(vec(0,24+count*56))
            self.requirements_slot:SetSize(vec(480,44+#ingredients*44))
            self.title_slot:SetPosition(vec(16,26+count*56))
            self.requirements:SetVisibility(#ingredients>0 and 3 or 1)
            self.title:SetVisibility(#ingredients>0 and 3 or 1)
            self.footer_slot:SetPosition(vec(0,height-80))
            self.cards:SetRenderScale(vec(scale,scale))
            self.placement={x=x,y=y,height=height,w=size.X,h=size.Y}
        end
        for id in pairs(shown) do
            if not valid(self.rows[id].icon.Brush.ResourceObject) then
                self.layer:SetRenderOpacity(0)
                -- If selection changed after mounting, retain the same input
                -- owner while the next texture streams. A held stick must not
                -- be dispatched a second time as a native D-pad press.
                restore();log('streaming_icons')
                return
            end
        end
        update_feedback(root,lang)
        self.layer:SetRenderOpacity(1)
        self.input_ready=true
        for i=0,self.host:GetChildrenCount()-1 do
            local node=self.host:GetChildAt(i)
            if node~=self.layer and valid(node) and self.hidden[node]==nil then
                self.hidden[node]=node:GetRenderOpacity()
                node:SetRenderOpacity(0)
            end
        end
        log('mounted')
    end
    function self.tick(root,pc,s,dt,nav_direction)
        -- Refresh the readback promptly when the right stick changes direction.
        local moving=(nav_direction or 0)~=0
        if moving and self.direction~=nav_direction then self.elapsed=0 end
        self.direction=nav_direction
        -- A mounted crafting widget can own input before the arm rig enters
        -- the working montage. Verify its station tag independently of hand IK.
        if not s and valid(root) then
            if self.widget_root~=root then self.widget_root=root;self.widget_station=nil end
            local tag=root.m_TagStationType
            local kind=tag and stations[tag.TagName:to_string():lower():gsub('%z','')]
            if kind and root:GetOwningPlayer()==pc then
                if not self.widget_station or self.widget_station.kind~=kind then
                    self.widget_station={kind=kind,observed='ready'}
                end
                s=self.widget_station
            end
        elseif not root then self.widget_root=nil;self.widget_station=nil end
        if not s or not valid(root) or s.observed~='ready' or s.wrong then
            if self.root then self.close(false) end
            self.elapsed=0;return
        end
        if self.input_ready and self.root==root and self.session==s then
            local back=self.back_pending
            self.back_pending=false
            if self.a_down and not self.a_spent then
                local selected=root.W_CraftingMenu:GetCurrentRecipeUIData()
                self.hold_recipe=self.hold_recipe or selected
                if not valid(selected) or self.hold_recipe~=selected then self.a_spent=true end
                self.hold_time=(self.hold_time or 0)+dt
            end
            if back or (self.a_down and not self.a_spent and self.hold_time>=.5) then
                self.a_spent=true
                local ok,accepted=pcall(function()
                    if not back then
                        local menu=root.W_CraftingMenu
                        local selected=menu:GetCurrentRecipeUIData()
                        if not valid(selected) or not selected:IsCraftable() or
                            menu:GetCraftingQuantity()>selected:GetCraftableAmount() then return false end
                        local button=root.Button_Craft
                        if valid(button) and not button:GetIsEnabled() then return false end
                        local bar=root.W_CraftingProgressBar
                        if valid(bar) and valid(bar.Anim_Fill) and bar:IsAnimationPlaying(bar.Anim_Fill) then return false end
                    end
                    return self.bridge:ApplyRecipeInput(root,pc,back)
                end)
                if json then pcall(json.dump_file,'gothic_vr_recipe_action.json',{action=back and 'back' or 'craft',
                    accepted=ok and accepted or false,error=not ok and tostring(accepted) or nil,station=self.kind},0) end
                if back and ok and accepted then return end
            end
            if self.repeat_after and #self.moves==0 then
                self.repeat_after=self.repeat_after-dt
                if self.repeat_after<=0 then self.moves[1]=self.held;self.repeat_after=.16 end
            end
            if #self.moves>0 then
                local moves=self.moves;self.moves={};self.elapsed=0
                for _,direction in ipairs(moves) do navigate(root.W_CraftingMenu,direction) end
            end
        end
        self.elapsed=self.elapsed-dt
        if self.elapsed>0 and (not self.root or self.root==root and self.session==s) then return end
        self.elapsed=moving and .04 or .10
        local ok,err=pcall(refresh,root,pc,s)
        if not ok then
            self.close(false);self.elapsed=.35;self.kind=s.kind;log('native_fallback',tostring(err))
        end
    end
    return self
end
return Cards
