-- The actual selected actor owns the anchor. The HMD contributes billboard rotation only.
local I=require('gothic_i18n')
local M={}
function M.new(api,valid,vec,spawn,visible,assets)
    local m={serial=0,due=0,hidden={},reports=0}
    local function cls(path) return api:find_uobject(path) end
    local function lib(path) return assert(cls('Class /Script/'..path)):get_class_default_object() end
    local function bp(path,name)
        local key='/Game/UI/'..path..'/'..name..'.'..name..'_C'
        if assets and assets.resident_class then return assets.resident_class(key,true) end
        return cls('WidgetBlueprintGeneratedClass '..key)
    end
    local function vec2(x,y)
        local v=StructObject.new(assert(cls('ScriptStruct /Script/CoreUObject.Vector2D')))
        v.X=x;v.Y=y;return v
    end
    local function field(w,name)
        if not valid(w) then return end
        local ok,result=pcall(function() return w[name] end)
        if ok and valid(result) then return result end
    end
    local function asset(kind,folder,name)
        local package=folder..'/'..name
        local loaded=cls(kind..' '..package..'.'..name)
        if valid(loaded) then return loaded end
        local key=lib('Engine.KismetStringLibrary')
        local data=StructObject.new(assert(cls('ScriptStruct /Script/CoreUObject.AssetData')))
        data.PackageName=key:Conv_StringToName(package);data.PackagePath=key:Conv_StringToName(folder)
        data.AssetName=key:Conv_StringToName(name)
        data.AssetClassPath.PackageName=key:Conv_StringToName('/Script/Engine')
        data.AssetClassPath.AssetName=key:Conv_StringToName(kind)
        return lib('AssetRegistry.AssetRegistryHelpers'):GetAsset(data)
    end
    local function child(panel,index)
        if not valid(panel) then return end
        local ok,node=pcall(function() return panel:GetChildAt(index) end)
        if ok and valid(node) then return node end
    end
    local function root(w)
        return field(field(w,'WidgetTree'),'RootWidget')
    end
    local function drop_hint()
        if valid(m.hint) then pcall(function() m.hint:RemoveFromParent() end) end
        m.hint=nil;m.hint_host=nil;m.hint_title=nil;m.hint_language=nil
    end
    local function show_hint(source)
        local lang=I.language()
        local function set_caption(title)
            local bridge=assert(cls('ASClass /Script/Angelscript.GothicVRRecipeCards')):get_class_default_object()
            bridge:SetSectionCaption(title,I.text('pick_up',lang))
            m.hint_language=lang
        end
        if m.hint_host==source.primary and valid(m.hint) and valid(m.hint_title) then
            if m.hint_language~=lang then set_caption(m.hint_title) end
            return
        end
        drop_hint()
        local outer=source.prompt.WidgetTree
        local factory=lib('Engine.GameplayStatics')
        local function widget(name)
            return assert(factory:SpawnObject(assert(cls('Class /Script/UMG.'..name)),outer))
        end
        local row=widget('HorizontalBox')
        row:SetVisibility(3)
        local box=widget('SizeBox')
        box:SetWidthOverride(46);box:SetHeightOverride(40)
        local canvas=widget('CanvasPanel')
        box:SetContent(canvas)
        row:AddChildToHorizontalBox(box):SetVerticalAlignment(2)
        local function icon(name,x,y,w,h)
            local ok,texture=pcall(asset,'Texture2D','/Game/UI/Textures/Common/Icons',name)
            if not ok or not valid(texture) then return end
            local image=widget('Image')
            image:SetBrushFromTexture(texture,false)
            local slot=canvas:AddChildToCanvas(image)
            slot:SetPosition(vec2(x,y));slot:SetSize(vec2(w,h))
        end
        -- The native white pickup pouch hangs from the fingertips of the native hand.
        icon('T_Interaction_Loot',7,17,21,22)
        icon('T_Interaction_Steal',12,0,29,25)
        local title=widget('TextBlock')
        title:SetFont(source.name.Font)
        set_caption(title)
        row:AddChildToHorizontalBox(title):SetVerticalAlignment(2)
        source.primary:AddChildToHorizontalBox(row)
        m.hint=row;m.hint_host=source.primary;m.hint_title=title
    end
    local function restore()
        for w,opacity in pairs(m.hidden) do
            if valid(w) then pcall(function() if w:GetRenderOpacity()==0 then w:SetRenderOpacity(opacity) end end) end
        end
        m.hidden={}
    end
    function m.clear(safe,forget)
        if safe then
            drop_hint()
            restore()
            if valid(m.component) and m.shown then pcall(function() m.component:SetVisibility(false,false) end) end
        else
            if m.hint then m.deferred_hint=m.hint end
            m.hint=nil;m.hint_host=nil;m.hint_title=nil;m.hint_language=nil
            if next(m.hidden) then m.deferred=m.hidden end
            m.hidden={}
        end
        m.target=nil;m.shown=false;m.request=nil;m.sources=nil;m.due=0;m.pipe=nil;m.applied_mask=nil;m.source_mask=nil
        m.mesh=nil;m.head=nil;m.npc=nil;m.classic=nil
        if forget then
            m.component=nil;m.output=nil;m.widget=nil;m.hud=nil;m.classic=nil;m.next_lookup=nil;m.next_build=nil
            m.typeface=nil
            m.reports=0;m.reported=nil
        end
    end
    function m.resume(pc)
        if valid(m.deferred_hint) then pcall(function() m.deferred_hint:RemoveFromParent() end) end
        m.deferred_hint=nil
        if not m.deferred then return end
        local game=lib('Engine.GameplayStatics'):GetGameInstance(pc)
        for w,opacity in pairs(m.deferred) do
            if valid(w) then pcall(function()
                local outer=w
                for _=1,12 do
                    if not valid(outer) then break end
                    local has_owner,owner=pcall(function() return outer:GetOwningPlayer() end)
                    if outer==game or (has_owner and owner==pc) then
                        if w:GetRenderOpacity()==0 then w:SetRenderOpacity(opacity) end
                        break
                    end
                    if has_owner and valid(owner) then break end
                    outer=outer:get_outer()
                end
            end) end
        end
        m.deferred=nil
    end
    local function make(pawn,pc,where)
        local interaction=bp('Interact','W_ObjectInteraction')
        local label=interaction or bp('Crosshair','W_DisplayName_GothicFont')
        local w=assert(lib('UMG.WidgetBlueprintLibrary'):Create(pawn,assert(label),pc))
        local text=assert(field(w,'Text_CharacterName') or child(root(w),interaction and 1 or 0))
        local ok,font=pcall(asset,'Font','/Game/UI/Fonts','NotoSerif-Regular_Font')
        m.typeface=ok and font or nil
        if interaction then
            local box=w.WidgetTree.RootWidget
            text:RemoveFromParent();box:ClearChildren()
            local slot=box:AddChildToHorizontalBox(text)
            local size=StructObject.new(assert(cls('ScriptStruct /Script/UMG.SlateChildSize')))
            size.Value=1;size.SizeRule=1;slot:SetSize(size)
            slot:SetHorizontalAlignment(2);slot:SetVerticalAlignment(2)
        else
            local slot=text.Slot
            local anchors=slot:GetAnchors()
            anchors.Minimum=vec2(.5,.5);anchors.Maximum=vec2(.5,.5)
            slot:SetAnchors(anchors);slot:SetAlignment(vec2(.5,.5));slot:SetAutoSize(true);slot:SetPosition(vec2(0,0))
        end
        w:SetVisibility(4);text:SetVisibility(4)
        text:SetJustification(1)
        m.km=lib('Engine.KismetMathLibrary');m.sys=lib('Engine.KismetSystemLibrary')
        m.hit=StructObject.new(assert(cls('ScriptStruct /Script/Engine.HitResult')))
        local c=valid(m.component) and m.component or spawn(pawn,'WidgetComponent',nil,0,true,where)
        m.component=c
        c:SetWidgetSpace(0);c:SetDrawSize(vec2(768,112));c:SetCastShadow(false)
        c:SetManuallyRedraw(true);c:SetWidget(w);c:SetWorldScale3D(vec(.16625,.16625,.16625))
        c:SetHiddenInGame(false,false);m.widget=w;m.output=text
    end
    local function candidate(w,pc)
        if not valid(w) or w==m.widget then return false end
        local owner=w:GetOwningPlayer()
        if valid(owner) and owner~=pc then return false end
        if visible(w,pc,true) or (not valid(owner) and w:IsInViewport()) then return true end
        return owner==pc and w:get_full_name():find('.Player_UI.',1,true) and visible(w)
    end
    local function roots(pc)
        if m.next_lookup and os.clock()<m.next_lookup then return end
        m.next_lookup=os.clock()+2
        m.hud={}
        for _,spec in ipairs({{'Interact','W_ObjectInteraction'},{'Crosshair','W_DisplayName_GothicFont'}}) do
            local c=bp(spec[1],spec[2])
            for _,w in ipairs(c and c:get_objects_matching(false) or {}) do
                if candidate(w,pc) then
                    -- Actor-attached NPC labels are collected separately from the target.
                    m.hud[#m.hud+1]={w=w,classic=spec[2]=='W_DisplayName_GothicFont'}
                end
            end
        end
    end
    local function actor_parts(target)
        local classic=bp('Crosshair','W_DisplayName_GothicFont')
        if classic then
            for _,comp in ipairs(target:K2_GetComponentsByClass(cls('Class /Script/UMG.WidgetComponent')) or {}) do
                local owned=comp:GetWidget()
                if valid(owned) and owned:is_a(classic) then m.classic=owned;break end
            end
        end
        local class=cls('Class /Script/G1R.NPCHealthBarComponent')
        local list=class and target:K2_GetComponentsByClass(class)
        local overhead=list and valid(list[1]) and list[1]:GetWidget()
        m.npc=overhead
        m.head=nil;m.mesh=nil
        if list and valid(list[1]) then
            local mesh=field(target,'Mesh')
            if mesh and mesh:DoesSocketExist('head') then m.head=mesh end
        else
            -- Item actors can include larger proximity triggers. Use the shown mesh bounds.
            for _,name in ipairs({'StaticMeshComponent','SkeletalMeshComponent'}) do
                local components=target:K2_GetComponentsByClass(cls('Class /Script/Engine.'..name))
                for _,part in ipairs(components or {}) do
                    if valid(part) and part:IsVisible() and (field(part,'StaticMesh') or field(part,'SkeletalMesh')) then
                        m.mesh=part;return
                    end
                end
            end
        end
    end
    local function anchor(a)
        if valid(m.head) then
            local p=m.head:GetSocketLocation('head');return vec(p.X,p.Y,p.Z+40)
        end
        local o,e={},{}
        if valid(m.mesh) then m.sys:GetComponentBounds(m.mesh,o,e,{})
        else a:GetActorBounds(true,o,e,false) end
        local p,ext=o.result or o,e.result or e
        local base=a:K2_GetActorLocation()
        if not p.X or not ext.Z or (math.abs(ext.Z or 0)<.01 and math.abs(ext.X or 0)<.01) then
            return vec(base.X,base.Y,base.Z+30)
        end
        return vec(p.X,p.Y,p.Z+ext.Z+24)
    end
    local function queue(runtime,pc)
        roots(pc)
        local sources,known={},{}
        local function add(w,classic,owned)
            if not valid(w) or w==m.widget or (not owned and not visible(w)) then return end
            local name=field(w,'Text_CharacterName')
            if not name and w~=m.npc then name=child(root(w),classic and 0 or 1) end
            if not name or name==m.output or known[name] or #sources>=16 then return end
            known[name]=true
            local source={name=name}
            if not classic then
                -- W_ObjectInteraction owns both action rows. Its NPC health-bar
                -- parent has a separate name, which can match while the child text is blank.
                local prompt=w
                if w==m.npc then prompt=field(w,'ObjectInteraction') end
                if valid(prompt) then
                    source.prompt=prompt
                    local rows=child(root(prompt),0)
                    source.primary=field(prompt,'HorizontalBox_Action1') or child(rows,0)
                    source.secondary=field(prompt,'HorizontalBox_Action2') or child(rows,1)
                end
            end
            sources[#sources+1]=source
        end
        for _,hud in ipairs(m.hud or {}) do add(hud.w,hud.classic,false) end
        add(m.npc,false,true);add(field(m.npc,'ObjectInteraction'),false,true);add(m.classic,true,true)
        m.sources=sources
        m.serial=m.serial+1
        runtime:QueueFocusName(m.serial,m.target,m.output,m.typeface)
        for _,source in ipairs(sources) do runtime:QueueFocusSource(m.serial,source.name) end
        m.request=m.serial
    end
    local function matched(mask,i) return math.floor(mask/2^(i-1))%2==1 end
    local function mask_hud(mask,source_mask)
        local wanted={}
        local hint_source
        for i,s in ipairs(m.sources) do
            if m.pipe and matched(source_mask or mask,i) and s.primary and not hint_source then hint_source=s end
            if matched(mask,i) then
                wanted[s.name]=true
                if not m.pipe then
                    if s.primary then wanted[s.primary]=true end
                    if s.secondary then wanted[s.secondary]=true end
                end
            end
        end
        if hint_source then show_hint(hint_source) else drop_hint() end
        for w,opacity in pairs(m.hidden) do
            if not wanted[w] then
                if valid(w) and w:GetRenderOpacity()==0 then w:SetRenderOpacity(opacity) end
                m.hidden[w]=nil
            end
        end
        for w in pairs(wanted) do
            if valid(w) then
                local opacity=w:GetRenderOpacity()
                if opacity>0 then m.hidden[w]=opacity;w:SetRenderOpacity(0) end
            end
        end
    end
    function m.tick(pawn,pc,runtime,gaze,dt,pipe_focus)
        if not m.target then
            m.poll=(m.poll or 0)-dt
            if m.poll>0 then return end
            m.poll=.10
        end
        local a,eye=gaze:focus()
        if not valid(a) or not eye or not valid(runtime) then
            if m.target or m.shown then m.clear(true,false) end
            return
        end
        if not valid(m.component) or not valid(m.output) then
            m.clear(true,false)
            if m.next_build and os.clock()<m.next_build then return end
            m.next_build=os.clock()+2
            make(pawn,pc,a:K2_GetActorLocation())
        end
        if m.target~=a then
            m.clear(true,false);m.target=a;m.report_mask=nil;actor_parts(a)
        end
        local pipe=pipe_focus~=nil and pipe_focus==a
        if m.pipe~=pipe then
            m.pipe=pipe
            if not pipe then drop_hint() end
            if m.sources and m.applied_mask then mask_hud(m.applied_mask,m.source_mask) end
        end
        if m.request and runtime.FocusNameResult==m.request then
            if not m.shown then m.component:SetVisibility(true,false) end
            local mask=runtime.FocusDuplicateMask
            m.source_mask=mask
            if not m.shown or runtime.FocusNameChanged then m.component:RequestRenderUpdate() end
            if not valid(m.component:GetRenderTarget()) then mask=0 end
            m.applied_mask=mask
            mask_hud(mask,m.source_mask)
            m.shown=true;m.request=nil
        elseif m.request and runtime.FocusNameResult==-m.request then
            m.clear(true,false);return
        end
        m.due=m.due-dt
        if m.due<=0 then queue(runtime,pc);m.due=.2 end
        if m.shown then
            local p=anchor(a)
            m.component:K2_SetWorldLocationAndRotation(p,m.km:FindLookAtRotation(p,vec(eye.x,eye.y,eye.z)),false,m.hit,true)
            if json and m.reports<8 and not m.request and m.report_mask~=m.applied_mask then
                m.report_mask=m.applied_mask
                local name=a:get_full_name()
                local signature=name..':'..tostring(m.applied_mask)
                if m.reported~=signature then
                    local base=a:K2_GetActorLocation()
                    m.reported=signature;m.reports=m.reports+1
                    pcall(json.dump_file,'gothic_vr_target_label.json',{sample=m.reports,actor=name,
                        actor_cm={base.X,base.Y,base.Z},label_cm={p.X,p.Y,p.Z},eye_cm={eye.x,eye.y,eye.z},
                        source=m.head and 'head' or (m.mesh and 'mesh_bounds' or 'actor_bounds'),
                        duplicate_mask=m.applied_mask,source_count=#m.sources},0)
                end
            end
        end
    end
    return m
end
return M
