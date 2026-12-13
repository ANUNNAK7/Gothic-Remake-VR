-- UEVR OpenXR Slate quad, tracking-space metres. The compositor and the
-- mouse projection share these offsets. Never change the HMD tracking origin.
local P={}
local function inverse(q) return {x=-q.x,y=-q.y,z=-q.z,w=q.w} end
local function same_rotation(a,b)
    return math.abs(a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w)>.999999
end
local defaults={UI_FollowView='false',UI_X_Offset='0',UI_Y_Offset='0',UI_Distance='2'}
function P.new(pointer,vr,api,valid)
    local m={}
    local function write(key,value)
        if m.last[key]~=value then
            vr.set_mod_value(key,value)
            m.last[key]=value
        end
    end
    function m.release_heading()
        if not m.owned then return end
        local current=UEVR_Quaternionf.new()
        vr.get_rotation_offset(current)
        -- A user recenter/reconnect invalidates our temporary offset.
        if same_rotation(current,m.owned) then vr.set_rotation_offset(m.previous) end
        m.camera_yaw=nil;m.owned=nil;m.previous=nil;m.anchor=nil;m.frame=nil
    end
    function m.close()
        m.clear_surface(true)
        m.release_heading()
        if m.saved then
            for key,value in pairs(m.saved) do
                if m.last[key] then pcall(vr.set_mod_value,key,value) end
            end
        end
        m.saved=nil;m.last=nil;m.anchor=nil;m.kind=nil;m.frame=nil
    end
    -- Ordinary HUD shares Slate's quad with modal menus. Keep separate
    -- ownership so opening an inventory restores its exact size and projection.
    function m.play_view(active)
        if not vr.set_mod_value then return end
        if active and (m.play_saved or m.saved) then return end
        if not active then
            if m.play_saved then
                for key,value in pairs(m.play_saved) do vr.set_mod_value(key,value) end
                m.play_saved=nil
            end
            return
        end
        local distance=tonumber(pointer.setting('UI_Distance','2')) or 2
        local width=tonumber(pointer.setting('UI_Size','2')) or 2
        local target={UI_FollowView='true',UI_X_Offset='0',UI_Y_Offset='0'}
        if width>0 and distance>.1 and width>distance*.84 then
            target.UI_Size=string.format('%.4f',distance*.84)
        end
        m.play_saved={}
        for key,wanted in pairs(target) do
            local original=tostring(pointer.setting(key,defaults[key] or '2'))
            if original~=wanted and (not tonumber(original) or tonumber(original)~=tonumber(wanted)) then
                m.play_saved[key]=original
                vr.set_mod_value(key,wanted)
            end
        end
    end
    local function verified_flat_view()
        if not m.can_compensate or not m.can_compensate() then return false end
        for _,k in ipairs({'VR_RoomscaleMovement','VR_SnapTurn','VR_AimModifyPlayerControlRotation','VR_DecoupledPitch'}) do
            local v=tostring(pointer.setting(k,nil))
            if v~='false' and v~='0' then return false end
        end
        for _,k in ipairs({'VR_CameraForwardOffset','VR_CameraRightOffset','VR_CameraUpOffset'}) do
            if tonumber(pointer.setting(k,nil))~=0 then return false end
        end
        return true
    end
    -- Use the view-space orientation from 260 for loot. The anchor is the
    -- place the player looked on opening, including when looking at their feet.
    local function loot_panel()
        local pos,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
        vr.get_pose(vr.get_hmd_index(),pos,q)
        local distance=math.max(.35,tonumber(m.saved.UI_Distance) or 2)
        local center
        if m.anchor then
            center=pointer.rotate(inverse(q),{x=m.anchor.x-pos.x,y=m.anchor.y-pos.y,z=m.anchor.z-pos.z})
        end
        if not center or center.z>-.30 or center.x^2+center.y^2>2.04*center.z^2 then
            -- If the player straightens up after bending down, bring the lost
            -- panel back once. Small head and hand movements keep the same anchor.
            local f=pointer.rotate(q,{x=0,y=0,z=-distance})
            m.anchor={x=pos.x+f.x,y=pos.y+f.y,z=pos.z+f.z}
            center={x=0,y=0,z=-distance}
        end
        m.saved.UI_Size=m.saved.UI_Size or tostring(pointer.setting('UI_Size','2'))
        local width,height=vr.get_ui_width(),vr.get_ui_height()
        local aspect=width>0 and height>0 and width/height or 1
        local size=math.min(tonumber(m.saved.UI_Size) or 2,distance*.98,distance*1.48/aspect)
        local u,v=.5,.5
        if m.surface and m.surface.u then u,v=m.surface.u,m.surface.v end
        local x=center.x-(u-.5)*size*aspect
        local y=center.y+(v-.5)*size
        write('UI_FollowView','true')
        write('UI_X_Offset',string.format('%.4f',x));write('UI_Y_Offset',string.format('%.4f',y))
        write('UI_Distance',string.format('%.4f',-center.z));write('UI_Size',string.format('%.4f',size))
        m.frame={origin=pos,q=q,x=x,y=y,d=-center.z,size=size}
        return m.frame
    end
    function m.panel(kind,controller_only)
        if m.kind and kind and m.kind~=kind and (m.kind=='loot' or kind=='loot') then m.close() end
        if not m.saved then
            m.play_view(false)
            if m.before_open then m.before_open() end
            m.saved={};m.last={}
            for key,default in pairs(defaults) do m.saved[key]=tostring(pointer.setting(key,default)) end
            if tostring(pointer.setting('VR_DecoupledPitch','false'))=='true' then
                local adjust=pointer.setting('VR_DecoupledPitchUIAdjust',nil)
                if adjust=='true' or adjust=='1' then m.saved.VR_DecoupledPitchUIAdjust=adjust end
            end
        end
        m.kind=kind or m.kind
        if kind=='loot' then return loot_panel() end
        local origin,offset=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
        vr.get_standing_origin(origin);vr.get_rotation_offset(offset)
        if m.owned and not same_rotation(offset,m.owned) then
            m.owned=nil;m.previous=nil;m.camera_yaw=nil;m.anchor=nil
        end
        if not m.anchor then
            local pos,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
            vr.get_pose(vr.get_hmd_index(),pos,q)
            local forward=pointer.rotate(q,{x=0,y=0,z=-1})
            local distance=math.max(.35,tonumber(m.saved.UI_Distance) or 2)
            local stage_forward=pointer.rotate(offset,forward)
            local horizontal=math.sqrt(stage_forward.x^2+stage_forward.z^2)
            if kind=='quickslot' and math.abs(stage_forward.y)>.42 then
                local angle=horizontal>.001 and math.atan(stage_forward.x,-stage_forward.z) or 0
                local flat=math.sqrt(1-.42^2)
                stage_forward={x=flat*math.sin(angle),y=stage_forward.y<0 and -.42 or .42,z=-flat*math.cos(angle)}
                forward=pointer.rotate(inverse(offset),stage_forward)
            elseif horizontal<.4 then
                -- A vertical Slate quad cannot be aimed at from directly above/below.
                local angle=horizontal>.001 and math.atan(stage_forward.x,-stage_forward.z) or 0
                stage_forward={x=.4*math.sin(angle),y=math.sqrt(.84)*(stage_forward.y<0 and -1 or 1),z=-.4*math.cos(angle)}
                forward=pointer.rotate(inverse(offset),stage_forward)
            end
            if stage_forward.z>-.995 and not controller_only and verified_flat_view() then
                -- OpenXR Slate shares UEVR's stage heading with the stereo
                -- camera. R' = D * R and cameraBase' = cameraBase * inv(D):
                -- both eye poses, hand poses and room translations retain B*R.
                local delta=math.atan(stage_forward.x,-stage_forward.z)
                local sn,cs=math.sin(delta/2),math.cos(delta/2)
                local aligned=UEVR_Quaternionf.new()
                aligned.x=cs*offset.x+sn*offset.z;aligned.y=cs*offset.y+sn*offset.w
                aligned.z=cs*offset.z-sn*offset.x;aligned.w=cs*offset.w-sn*offset.y
                if math.abs(delta)>.001 then
                    m.previous=offset;m.owned=aligned
                    vr.set_rotation_offset(aligned)
                    local actual=UEVR_Quaternionf.new()
                    vr.get_rotation_offset(actual)
                    if same_rotation(actual,aligned) then offset=actual;m.camera_yaw=math.deg(delta)
                    else m.owned=nil;m.previous=nil end
                end
            end
            if not m.owned and stage_forward.z>-.30 then
                -- No compatible stereo camera (e.g. initial menu): keep the
                -- front of the fixed stage quad reachable without changing tracking.
                forward=pointer.rotate(inverse(offset),{x=0,y=0,z=-1})
            end
            m.anchor={x=pos.x+forward.x*distance,y=pos.y+forward.y*distance,z=pos.z+forward.z*distance}
            m.eye_depth=-distance*pointer.rotate(offset,forward).z
        end
        local stage=inverse(offset)
        local center=pointer.rotate(inverse(stage),{x=m.anchor.x-origin.x,y=m.anchor.y-origin.y,z=m.anchor.z-origin.z})
        -- Quantize well below one UI pixel at two metres to avoid redundant writes.
        local function millimetres(v) return string.format('%.4f',v) end
        local x,y,d=millimetres(center.x),millimetres(center.y),millimetres(-center.z)
        write('UI_FollowView','false')
        if m.saved.VR_DecoupledPitchUIAdjust then write('VR_DecoupledPitchUIAdjust','false') end
        write('UI_X_Offset',x);write('UI_Y_Offset',y);write('UI_Distance',d)
        -- Stock loot and slot widgets use opposite outer edges of the same
        -- desktop canvas. Fit its full width and use the same size for the ray.
        local size
        if kind=='quickslot' or kind=='inventory' then
            local ok,aspect=pcall(function() return vr.get_ui_width()/vr.get_ui_height() end)
            if ok and aspect>.25 and aspect<10 and m.eye_depth>.15 then
                m.saved.UI_Size=m.saved.UI_Size or tostring(pointer.setting('UI_Size','2'))
                local original=tonumber(m.saved.UI_Size)
                if original and original>0 then
                    local limit=math.min(.98,1.48/aspect)*m.eye_depth
                    size=math.min(original,limit)
                    if size<original or m.last.UI_Size then write('UI_Size',millimetres(size)) end
                end
            end
        elseif m.last.UI_Size then
            write('UI_Size',m.saved.UI_Size)
        end
        m.frame={origin=origin,q=stage,x=tonumber(x),y=tonumber(y),d=tonumber(d),size=size}
        return m.frame
    end
    function m.clear_surface(restore)
        local s=m.surface
        m.surface=nil
        if not s or not restore then return end
        for node,opacity in pairs(s.transparent) do
            if valid(node) then pcall(function()
                if node:GetRenderOpacity()==1 then node:SetRenderOpacity(opacity) end
            end) end
        end
        if s.offset and valid(s.holder) then pcall(function()
            local at=s.holder.RenderTransform.Translation
            if math.abs(at.X-s.offset.X)<.01 and math.abs(at.Y-s.offset.Y)<.01 then
                s.holder:SetRenderTranslation(s.original)
            end
        end) end
    end
    -- Inspect the actual stock list, after the authored entrance animation.
    -- CommonUI may report a visible, focused screen with opacity zero.
    function m.show_surface(kind,w,pc,trusted,now)
        if kind~='loot' and kind~='quickslot' then w=nil end
        local s=m.surface
        if s and (s.root~=w or s.pc~=pc) then m.clear_surface(s.pc==pc);s=nil end
        if not w then return end
        if not s then
            s={root=w,pc=pc,transparent={},due=now+.45,opened=now};m.surface=s
        end
        if now<s.due then return end
        s.due=now+.5
        local row={kind=kind,mounted=trusted,root=w:get_full_name()}
        local ok,err=pcall(function()
            if w:GetOwningPlayer()~=pc then return end
            if kind=='loot' and not trusted then row.phase='unconfirmed';return end
            local closing,value=pcall(function() return w.IsClosing end)
            if closing and value==true then return end
            local playing,anim=pcall(function()
                local clip=w.Anim_Show
                return valid(clip) and w:IsAnimationPlaying(clip)
            end)
            if playing and anim then
                -- A mounted corpse can keep Anim_Show playing while it already
                -- has focus and items. Give the entrance time to finish, then
                -- service that live list without stopping its animation.
                local ready,count=pcall(function()
                    if kind=='loot' and trusted and now-s.opened>=1.25 then
                        return w.TileView_Items:GetNumItems()
                    end
                end)
                if not ready or not count or count<1 then row.phase='opening';return end
                row.show_animation_active=true
            end
            local active,is_active=pcall(function() return w:IsActivated() end)
            row.activated=active and is_active or false
            local allowed=trusted or row.activated
            local holder,ink
            if kind=='loot' then holder=w.CanvasPanel_LootContainer;ink=w.TileView_Items
            else
                -- Gamepad and horizontal layouts can both exist in the same hotbar.
                -- A switcher's inactive branch still reports local IsVisible().
                for _,name in ipairs({'HorizontalBox_QuickSlots','CrossA_Equip','CrossB_Equip','CrossA_Show','CrossB_Show'}) do
                    local found,branch=pcall(function()return w[name]end)
                    if found and valid(branch) and pointer.visible(branch,pc) then
                        holder=branch;ink=branch;row.branch=name;break
                    end
                end
            end
            if not valid(holder) or not valid(ink) or not holder:IsVisible() or not ink:IsVisible() then
                row.phase='no_visible_row';return
            end
            if kind=='loot' then
                row.authority=pointer.loot_proof
                local count_ok,count=pcall(function() return ink:GetNumItems() end)
                if count_ok then row.source_items=count end
                if count_ok and count>0 then
                    pcall(function()
                        local first=ink:GetItemAt(0)
                        row.first_item=first:get_full_name()
                        row.first_amount=first.m_Amount
                    end)
                end
                if m.loot_captions then row.buttons=m.loot_captions(w) end
            end
            local node=kind=='loot' and ink or holder
            local function reveal(n)
                if allowed and n:GetRenderOpacity()<=.001 and s.transparent[n]==nil then
                    s.transparent[n]=n:GetRenderOpacity();n:SetRenderOpacity(1)
                end
            end
            for i=1,20 do
                if not valid(node) or not node:IsVisible() then break end
                reveal(node);node=node:GetParent()
            end
            if allowed and holder:IsVisible() then reveal(holder) end
            if allowed and w:IsVisible() then reveal(w) end
            row.opacity=holder:GetRenderOpacity()
            local slate=api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
            local layout=api:find_uobject('Class /Script/UMG.WidgetLayoutLibrary'):get_class_default_object()
            local view=layout:GetPlayerScreenWidgetGeometry(pc)
            local size=slate:GetLocalSize(view)
            local geo=ink:GetCachedGeometry()
            local ext=slate:GetLocalSize(geo)
            if size.X<16 or size.Y<16 or ext.X<1 or ext.Y<1 then row.phase='waiting_for_layout';return end
            local vector=api:find_uobject('ScriptStruct /Script/CoreUObject.Vector2D')
            local function vec(x,y) local v=StructObject.new(vector);v.X=x;v.Y=y;return v end
            local center=slate:AbsoluteToLocal(view,slate:LocalToAbsolute(geo,vec(ext.X*.5,ext.Y*.5)))
            local x,y=center.X/size.X,center.Y/size.Y
            row.x=math.floor(x*100+.5);row.y=math.floor(y*100+.5);row.phase='visible_row'
            if kind=='loot' and (x<0 or x>1 or y<0 or y>1) then s.u=nil;s.v=nil end
            if kind=='loot' and x>=0 and x<=1 and y>=0 and y<=1 then
                if not allowed then row.phase='unconfirmed';return end
                -- Move the whole projected canvas. The list, its border and
                -- buttons keep their native alignment, clipping and hit boxes.
                -- An auxiliary inventory/quantity picker can own focus on this
                -- same root; in that case expose the complete original canvas.
                local other=false
                for _,field in ipairs({'InventoryWidget','W_QuantitySelector'}) do
                    local owns,focused=pcall(function()
                        local child=w[field]
                        return valid(child) and child:IsVisible() and
                            (child:HasUserFocus(pc) or child:HasUserFocusedDescendants(pc))
                    end)
                    if owns and focused then other=true;break end
                end
                if s.layout_x and (math.abs(x-s.layout_x)>.02 or math.abs(y-s.layout_y)>.02) then
                    s.card_u=nil;s.card_v=nil
                end
                s.layout_x=x;s.layout_y=y
                s.u=other and .5 or (s.card_u or x);s.v=other and .5 or (s.card_v or y)
                row.phase='list_layout'
                if m.loot_entries then
                    local grid,entries,issue=m.loot_entries(ink)
                    row.grid_error=issue
                    if valid(grid) then pcall(function() row.grid=grid:get_full_name() end) end
                    if valid(grid) and type(entries)=='table' then
                        local counted,n=pcall(function() return grid:GetNumItems() end)
                        row.items=counted and n or row.source_items or 0
                        row.displayed=#entries
                        row.bound=0;row.icons=0
                        for _,entry in ipairs(entries) do
                            pcall(function()
                                local data=entry['Inventory Slot Data']
                                if not valid(data) or data.m_IsEmpty~=false or (data.m_Amount or 0)<1 then return end
                                row.bound=row.bound+1
                                local icon=entry.Image_Picture
                                if valid(icon) and icon:IsVisible() and valid(icon.Brush.ResourceObject) then
                                    row.icons=row.icons+1
                                end
                            end)
                        end
                        local lo=slate:AbsoluteToLocal(view,slate:LocalToAbsolute(geo,vec(0,0)))
                        local hi=slate:AbsoluteToLocal(view,slate:LocalToAbsolute(geo,vec(ext.X,ext.Y)))
                        for _,entry in ipairs(entries) do
                            local filled,data=pcall(function() return valid(entry) and entry['Inventory Slot Data'] end)
                            if filled and valid(data) and data.m_IsEmpty==false and (data.m_Amount or 0)>0 and
                                entry:IsVisible() and entry:GetRenderOpacity()>.001 then
                                local eg=entry:GetCachedGeometry();local es=slate:GetLocalSize(eg)
                                if es.X>0 and es.Y>0 then
                                    local a=slate:AbsoluteToLocal(view,slate:LocalToAbsolute(eg,vec(0,0)))
                                    local b=slate:AbsoluteToLocal(view,slate:LocalToAbsolute(eg,vec(es.X,es.Y)))
                                    local left,right=math.max(0,lo.X,a.X)/size.X,math.min(size.X,hi.X,b.X)/size.X
                                    local top,bottom=math.max(0,lo.Y,a.Y)/size.Y,math.min(size.Y,hi.Y,b.Y)/size.Y
                                    if right>left and bottom>top then
                                        row.card={left=left,top=top,right=right,bottom=bottom}
                                        row.phase='item_layout'
                                        if not other and not s.card_u then
                                            s.card_u=(left+right)*.5;s.card_v=(top+bottom)*.5
                                            s.u=s.card_u;s.v=s.card_v
                                        end
                                        break
                                    end
                                end
                            end
                        end
                        if not other and row.items>0 and (#entries==0 or row.bound==0) and grid:IsVisible() then
                            if s.missing and not s.refreshed then
                                s.refreshed=true;grid:RegenerateAllEntries();row.phase='requested_rows'
                            end
                            s.missing=true
                        else s.missing=false end
                    end
                end
                row.target_u=s.u;row.target_v=s.v
                return
            end
            -- Inventory entry already fits the full Slate canvas to the headset.
            -- Leave the native quickbar and its hit boxes fixed while it is open.
            if kind=='quickslot' then return end
            if not allowed or s.offset or (x>=.08 and x<=.92 and y>=.08 and y<=.90) then return end
            local parent=holder:GetParent()
            if not valid(parent) then return end
            local pg=parent:GetCachedGeometry()
            local function from_view(px,py)
                return slate:AbsoluteToLocal(pg,slate:LocalToAbsolute(view,vec(px*size.X,py*size.Y)))
            end
            local a=from_view(x,y)
            local b=from_view(math.max(.25,math.min(.75,x)),math.max(.22,math.min(.78,y)))
            local at=holder.RenderTransform.Translation
            s.original=vec(at.X,at.Y);local offset=vec(at.X+b.X-a.X,at.Y+b.Y-a.Y)
            holder:SetRenderTranslation(offset);s.holder=holder;s.offset=offset
            row.phase='moved_inside'
        end)
        if not ok then row.error=tostring(err) end
        local buttons=row.buttons or {}
        local signature=table.concat({tostring(row.phase),tostring(row.x),tostring(row.y),tostring(row.opacity),
            tostring(row.authority),tostring(row.source_items),tostring(row.first_item),tostring(row.items),
            tostring(row.displayed),tostring(row.bound),tostring(row.icons),tostring(row.grid_error),
            tostring(buttons.checked),tostring(buttons.restored),tostring(row.error)},'|')
        if signature~=s.last then
            s.last=signature;pcall(json.dump_file,'gothic_vr_surface_'..kind..'.json',row,0)
        end
    end
    -- Named slots in Gothic's cooked W_NotificationMain WidgetTree. Its
    -- separate speech and conversation HUDs are deliberately outside this tree.
    local areas={W_NotificationArea_Right={-.30,.035},W_NotificationArea_TopRight={-.30,.22},
        W_NotificationArea_TopLeft={.30,.22},W_NotificationArea_TopCenter={0,.19}}
    local function vector(x,y)
        local v=StructObject.new(m.vector);v.X=x;v.Y=y;return v
    end
    function m.clear_hud(restore)
        if m.areas then m.previous_hud={} end
        for _,entry in ipairs(m.areas or {}) do
            if restore and valid(entry.widget) then pcall(function()
                entry.widget:SetRenderTranslation(vector(entry.x,entry.y))
            end)
            elseif entry.applied_x then
                -- Gothic owns this HUD in the GameInstance. It may survive the
                -- old world. Keep only numbers/name across that boundary.
                m.previous_hud[entry.name]={x=entry.x,y=entry.y,applied_x=entry.applied_x,applied_y=entry.applied_y}
            end
        end
        m.areas=nil;m.root=nil;m.next_hud=nil;m.pc=nil;m.width=nil;m.height=nil
    end
    function m.hud(pc,enabled)
        if m.pc and m.pc~=pc then m.clear_hud(false) end
        if not enabled then if m.areas then m.clear_hud(true) end;return end
        local now=os.clock()
        if m.next_hud and now<m.next_hud then return end
        m.next_hud=now+1
        local function attached(widget)
            if not valid(widget) then return false end
            if pointer.visible(widget) then return true end
            -- Notification lists can be collapsed between awards. Their root
            -- still belongs to the viewport while waiting for the next message.
            local ok,on_screen=pcall(function() return widget:IsInViewport() end)
            return ok and on_screen
        end
        if not attached(m.root) then
            if m.root then m.clear_hud(true) end
            m.next_hud=now+3
            local path='/Game/UI/Notifications/W_NotificationMain.W_NotificationMain_C'
            local cls
            if pointer.assets and pointer.assets.resident_class then cls=pointer.assets.resident_class(path,true)
            else cls=api:find_uobject('WidgetBlueprintGeneratedClass '..path) end
            if not cls then return end
            for _,widget in ipairs(cls:get_objects_matching(false)) do
                if attached(widget) then
                    local owner=widget:GetOwningPlayer()
                    if owner==pc or not valid(owner) and widget:IsInViewport() then m.root=widget;break end
                end
            end
            if not m.root then return end
            m.pc=pc;m.areas={}
            m.slate=api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
            m.vector=api:find_uobject('ScriptStruct /Script/CoreUObject.Vector2D')
            local canvas=m.root.WidgetTree.RootWidget
            local pending={canvas}
            local at=1
            while pending[at] and at<=96 do
                local w=pending[at];at=at+1
                local name=w==canvas and '' or w:get_full_name()
                local short=(name:match('([^:%. ]+)$') or ''):gsub('_%d+$','')
                local delta=areas[short]
                if delta then
                    local t=w.RenderTransform.Translation
                    local x,y=t.X,t.Y
                    local old=m.previous_hud and m.previous_hud[name]
                    if old and math.abs(x-old.applied_x)<.01 and math.abs(y-old.applied_y)<.01 then x,y=old.x,old.y end
                    m.areas[#m.areas+1]={widget=w,name=name,x=x,y=y,delta=delta}
                else
                    local ok,count=pcall(function() return w:GetChildrenCount() end)
                    if ok then for i=0,math.min(count-1,95-#pending) do
                        local child=w:GetChildAt(i)
                        if valid(child) then pending[#pending+1]=child end
                    end end
                end
            end
            if #m.areas==0 then m.root=nil;m.next_hud=now+2;return end
        end
        local size=m.slate:GetLocalSize(m.root.WidgetTree.RootWidget:GetCachedGeometry())
        if size.X<=0 or size.Y<=0 or (size.X==m.width and size.Y==m.height) then return end
        for _,entry in ipairs(m.areas) do
            local x,y=entry.x+entry.delta[1]*size.X,entry.y+entry.delta[2]*size.Y
            entry.widget:SetRenderTranslation(vector(x,y))
            entry.applied_x=x;entry.applied_y=y
        end
        m.width=size.X;m.height=size.Y
    end
    return m
end
return P
