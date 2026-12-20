-- Noninteractive hints and edge-triggered actions for the player's own inventory.
local i18n=require('gothic_i18n')
local M={}
function M.new(api,live,queue)
    local self={}
    local results={'queued','expired','page_changed','no_unique_item','protected','drop_dispatched','use_dispatched','row_changed','selection_changed','container_not_droppable'}
    local classes={}
    local function cls(path)
        if not classes[path] then classes[path]=assert(api:find_uobject(path),path) end
        return classes[path]
    end
    local function lib(name)return cls('Class /Script/'..name):get_class_default_object()end
    local function vec(x,y)
        local v=StructObject.new(cls('ScriptStruct /Script/CoreUObject.Vector2D'))
        v.X=x;v.Y=y;return v
    end
    local function field(w,k)
        local ok,v=pcall(function()return w[k]end)
        if ok and live(v) then return v end
    end
    function self.close(abandon)
        local layer=self.layer
        if abandon then self.input_owner=nil;self.quantity_back=nil;self.receipt=nil end
        if not abandon and layer and live(layer) then pcall(function()layer:RemoveFromParent() end) end
        self.grid=nil;self.other_grid=nil;self.container=nil;self.rects=nil;self.rect_selection=nil;self.rect_width=nil;self.rect_height=nil;self.obstacle_due=nil;self.quantity=nil;self.layer=nil;self.screen=nil;self.caption=nil;self.card=nil;self.slot=nil;self.outer=nil;self.host=nil;self.owner=nil;self.pointer=nil;self.pending=nil;self.lang=nil;self.layout_due=nil
    end
    -- Poll only button bits here. Widget operations run on the game thread.
    function self.buttons(g,owner)
        local bits=g.wButtons or 0
        local a=math.floor(bits/4096)%2==1
        local b=math.floor(bits/16384)%2==1
        if not a then self.a=false end
        if not b then self.b=false end
        local active=owner and self.owner==owner and owner or nil
        local same=self.input_owner==active
        self.input_owner=active
        if active then
            if same and (g.bLeftTrigger or 0)<45 and
                (a and not self.a)~=(b and not self.b) and not self.pending then
                self.pending={owner=owner,drop=b and not self.b,time=os.clock(),pointer=self.pointer}
            end
            if a then self.a=true end
            if b then self.b=true end
        end
        if self.a and a then g.wButtons=g.wButtons-4096 end
        if self.b and b then g.wButtons=g.wButtons-16384 end
        return self.b and b
    end
    function self.layout(kind,w,h,one,two,balance,desired,obstacles)
        local x1,x2=one.r+6,w-10
        local top,bottom=math.max(one.t,8),math.min(one.b,h-12)
        if kind=='trade' and (not two or two.r<=two.l or two.b<=two.t or (two.l<one.r and two.r>one.l)) then
            two=balance
            if not two or two.r<=two.l or two.b<=two.t then return end
        end
        if two then
            if two.l<one.l then one,two=two,one end
            x1,x2=one.r+4,two.l-4
            top,bottom=math.max(one.t,two.t,8),math.min(one.b,two.b,h-12)
        end
        local width=math.min(desired.X,x2-x1)
        if width<=0 or desired.X<=0 or desired.Y<=0 then return end
        local scale=math.min(1,width/desired.X)
        if scale<.48 then return end
        local height=desired.Y*scale
        local y=bottom-height
        local x=kind=='trade' and (x1+x2-width)/2 or x1
        local function avoid(rect)
            if rect and rect.r>x-3 and rect.l<x+width+3 and rect.b>y-3 and rect.t<y+height+3 then
                y=rect.t-height-5;return true
            end
        end
        -- A desktop tooltip or a price can move after selection. Try the
        -- nearest free height inside the same column before hiding the hint.
        repeat
            local moved=avoid(balance)
            for _,rect in ipairs(obstacles or {}) do if avoid(rect) then moved=true end end
            if y<top then return end
        until not moved
        return x,y,scale
    end
    local function attach(screen,kind,container)
        local host=container.WidgetTree.RootWidget
        local canvas=cls('Class /Script/UMG.CanvasPanel')
        local overlay=cls('Class /Script/UMG.Overlay')
        for _=1,12 do
            if host:is_a(canvas) or host:is_a(overlay) then break end
            if host:GetChildrenCount()~=1 then return end
            host=host:GetChildAt(0)
        end
        local function spawn(name)return lib('Engine.GameplayStatics'):SpawnObject(cls('Class /Script/UMG.'..name),container.WidgetTree) end
        local layer=spawn('CanvasPanel')
        local outer
        if host:is_a(canvas) then
            outer=host:AddChildToCanvas(layer);outer:SetZOrder(12)
        elseif host:is_a(overlay) then
            local slot=host:AddChildToOverlay(layer);slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
        else return end
        self.layer=layer
        local function color(r,g,b,a)
            local c=StructObject.new(cls('ScriptStruct /Script/CoreUObject.LinearColor'))
            c.R=r;c.G=g;c.B=b;c.A=a;return c
        end
        local function pad(x,y)
            local m=StructObject.new(cls('ScriptStruct /Script/SlateCore.Margin'))
            m.Left=x;m.Right=x;m.Top=y;m.Bottom=y;return m
        end
        local card=spawn('Border');local inner=spawn('Border')
        card:SetBrushColor(color(.29,.215,.12,.87));card:SetPadding(pad(1,1))
        inner:SetBrushColor(color(.028,.021,.015,.88));inner:SetPadding(pad(7,4))
        card:SetContent(inner)
        local caption=spawn('TextBlock')
        inner:SetContent(caption)
        caption:SetJustification(kind=='trade' and 1 or 0)
        local font=caption.Font
        local face=api:find_uobject('Font /Game/UI/Fonts/NotoSerif-Regular_Font.NotoSerif-Regular_Font')
        if live(face) then font.FontObject=face end
        font.Size=18;caption:SetFont(font)
        local color=StructObject.new(cls('ScriptStruct /Script/CoreUObject.LinearColor'))
        color.R=.035;color.G=.022;color.B=.012;color.A=.95
        caption:SetShadowColorAndOpacity(color);caption:SetShadowOffset(vec(1.5,1.5))
        -- Build106 UTextBlock uses the line spacing of its font.
        card:SetRenderTransformPivot(vec(0,0))
        local slot=layer:AddChildToCanvas(card);slot:SetAutoSize(true)
        self.slot,self.caption,self.outer,self.host,self.card=slot,caption,outer,host,card
        self.screen,self.kind,self.container=screen,kind,container
        layer:SetVisibility(1)
    end
    local function box(w,slate,geo)
        local g=w:GetCachedGeometry();local size=slate:GetLocalSize(g)
        if size.X<=0 or size.Y<=0 then return end
        local lo=slate:AbsoluteToLocal(geo,slate:LocalToAbsolute(g,vec(0,0)))
        local hi=slate:AbsoluteToLocal(geo,slate:LocalToAbsolute(g,size))
        return {l=lo.X,r=hi.X,t=lo.Y,b=hi.Y}
    end
    local function collect(w,depth,list)
        if depth>20 or #list>=128 or not live(w) or w==self.layer or w==self.grid or w==self.other_grid or not w:IsVisible() then return end
        if w:is_a(cls('Class /Script/UMG.TextBlock')) or w:is_a(cls('Class /Script/UMG.RichTextBlock')) or
            w:is_a(cls('Class /Script/UMG.Button')) or w:is_a(cls('Class /Script/CommonUI.CommonButtonBase')) then
            list[#list+1]=w;return
        end
        local tree=field(w,'WidgetTree')
        if tree then collect(tree.RootWidget,depth+1,list);return end
        if not w:is_a(cls('Class /Script/UMG.PanelWidget')) then return end
        for i=0,w:GetChildrenCount()-1 do collect(w:GetChildAt(i),depth+1,list) end
    end
    function self.tick(menu,pc,now)
        local receipt=self.receipt
        if receipt then
            if live(receipt.runtime) then
                local status=results[receipt.runtime:GetVRInventoryActionResult()] or 'unavailable'
                if status~='queued' then
                    receipt.report.result=status
                    if json then pcall(json.dump_file,'gothic_vr_inventory_action.json',receipt.report,0) end
                    self.receipt=nil
                end
            else self.receipt=nil end
        end
        local screen=menu.widget;local kind=menu.menu_kind
        if not menu.widget_mounted or menu.overlay or not live(screen) or (kind~='inventory' and kind~='trade') or
            not menu.visible(screen,pc) or (menu.close_grace or 0)>0 then
            self.close();return
        end
        local panel=kind=='trade' and field(screen,'W_TradingInventory_Buy') or field(screen,'W_Inventory_Main') or screen
        local view=panel and field(panel,'TileView_Items')
        local grid=view and field(view,'TileView_Grid')
        local quantity=field(screen,'W_QuantitySelector') or field(panel,'W_QuantitySelector')
        if quantity and menu.visible(quantity,pc) then self.close();self.quantity=screen;return end
        self.quantity=nil
        if kind=='trade' and (not grid or not menu.visible(grid,pc)) then
            panel=field(screen,'W_TradingInventory_Sell')
            view=panel and field(panel,'TileView_Items')
            grid=view and field(view,'TileView_Grid')
        end
        if not grid or not grid:GetIsEnabled() or not panel:GetIsEnabled() or not menu.visible(grid,pc) then self.close();return end
        local container=screen
        if kind=='inventory' and live(menu.management_owner) and menu.visible(menu.management_owner,pc) then container=menu.management_owner end
        if self.screen~=screen or self.container~=container then
            self.close()
            self.screen,self.container=screen,container
        end
        if kind=='inventory' then
            if panel:GetInventoryOpenedState()~=0 or panel:IsWearableEquipmentMode() then self.close();return end
            self.owner=screen
        else self.owner=nil end
        local request=self.pending;self.pending=nil
        if request and request.owner==self.owner and now-request.time<.8 then
            local data,pointed
            if self.hit_row and request.pointer then data,pointed=self.hit_row(grid,request.pointer,pc) end
            if not pointed then data=view:GetHoveredOrSelectedItem() end
            local report={version='0.3.501',action=request.drop and 'drop' or 'use',result='no_current_row',source=pointed and 'ray' or 'selection'}
            if live(data) and not data.m_IsEmpty and (data.m_Amount or 0)>0 then
                local index=view:GetIndexForItem(data)
                if index>=0 and view:GetItemAt(index)==data then
                    report.position=data.m_Pos;report.kind=data.m_InventoryType;report.amount=data.m_Amount
                    local sent,runtime,route=queue(panel,data,index,request.drop)
                    report.result=sent and (route or 'queued') or 'rejected';report.index=index
                    if sent and runtime then self.receipt={runtime=runtime,report=report} end
                end
            end
            if json then pcall(json.dump_file,'gothic_vr_inventory_action.json',report,0) end
        end
        if (self.layout_due or 0)>now then return end
        self.layout_due=now+.2
        if not self.caption then
            if self.layer and live(self.layer) then self.layer:RemoveFromParent();self.layer=nil end
            attach(screen,kind,container)
        end
        if not self.caption then return end
        local lang=i18n.language()
        if lang~=self.lang then
            self.lang=lang
            cls('ASClass /Script/Angelscript.GothicVRRecipeCards'):get_class_default_object():SetSectionCaption(self.caption,i18n.text(kind=='trade' and 'hint_trade373' or 'hint_inventory373',lang))
            self.card:ForceLayoutPrepass()
        end
        local slate=lib('UMG.SlateBlueprintLibrary');local geo=self.host:GetCachedGeometry();local area=slate:GetLocalSize(geo)
        local grid_changed=self.grid~=grid
        self.grid=grid;self.other_grid=nil
        local one=box(grid,slate,geo);local two,balance
        if kind=='trade' then
            local buy=field(screen,'W_TradingInventory_Buy')
            local other=panel==buy and field(screen,'W_TradingInventory_Sell') or buy
            local other_view=other and field(other,'TileView_Items')
            local other_grid=other_view and field(other_view,'TileView_Grid')
            if other_grid and other_grid~=grid and menu.visible(other_grid,pc) then
                two=box(other_grid,slate,geo)
                if two then self.other_grid=other_grid end
            end
            local bal=field(screen,'W_Trading_Balance')
            if bal and bal:IsVisible() then balance=box(bal,slate,geo) end
        end
        local x,y,k
        if one and (kind~='trade' or two or balance) then
            local selection=view:GetCurrentIndex()
            if grid_changed or now>=(self.obstacle_due or 0) or self.rect_selection~=selection or
                self.rect_width~=area.X or self.rect_height~=area.Y then
                local list={};collect(self.host,0,list)
                local rects={}
                for _,widget in ipairs(list) do
                    local r=box(widget,slate,geo)
                    if r then rects[#rects+1]=r end
                end
                self.rects=rects;self.rect_selection=selection
                self.rect_width=area.X;self.rect_height=area.Y;self.obstacle_due=now+1.25
            end
            x,y,k=self.layout(kind,area.X,area.Y,one,two,balance,self.card:GetDesiredSize(),self.rects)
        end
        if x then
            if self.outer then self.outer:SetSize(area) end
            self.slot:SetPosition(vec(x,y));self.card:SetRenderScale(vec(k,k))
        end
        self.layer:SetVisibility(x and 3 or 1)
    end
    return self
end
return M

