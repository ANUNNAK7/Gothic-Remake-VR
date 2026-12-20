local Icons = {}

local function widgets(screen,live,is_list)
    local ok,view=pcall(function() return screen.TileView_Items end)
    if not ok or not live(view) then
        local nested,panel=pcall(function() return screen.W_Inventory_Main end)
        if not nested or not live(panel) then return end
        screen=panel;view=screen.TileView_Items
    end
    if not live(view) or not view:IsVisible() then return end
    local grid=view.TileView_Grid
    if live(grid) and is_list(grid) then return screen,view,grid end
    return screen,view
end

function Icons.screen(menu,live,is_list)
    if menu.widget_menu and menu.widget_kind=='loot' and menu.widget_mounted then return menu.widget,true end
    if menu.menu_kind~='inventory' then return end
    local function grid_for(w)
        if not live(w) then return end
        local ok,_,_,grid=pcall(widgets,w,live,is_list)
        if ok and grid then return grid end
    end
    -- The pointer has already proved this mounted page. The timed row pass
    -- resolves its tile view, including when Gothic is still opening it.
    if menu.widget_kind=='inventory' and menu.widget_mounted and live(menu.widget) then return menu.widget,false end
    local winner,seen
    for _,candidate in ipairs(menu.candidates or {}) do
        if candidate.info[1]=='inventory' then
            local w=candidate.widget
            local grid=grid_for(w)
            if grid and w:GetOwningPlayer()==menu.scan_pc and menu.visible(grid,menu.scan_pc,true) then
                if seen and seen~=grid then return end
                winner,seen=w,grid
            end
        end
    end
    return winner,false
end
function Icons.new(live, get_bridge, report, is_list)
    local root, due, pass, observed, probe, signature, opening
    local function alpha(image)
        local value=1
        pcall(function() value=math.min(value,image:GetRenderOpacity()) end)
        pcall(function() value=math.min(value,image.ColorAndOpacity.A) end)
        pcall(function()
            local tint=image.Brush.TintColor
            if tint.ColorUseRule==0 then value=math.min(value,tint.SpecifiedColor.A) end
        end)
        return value
    end
    return function(screen, now, busy, loot, read_loot)
        if screen ~= root then
            root, due, pass, observed, probe, signature = screen, now + (loot and .25 or 0), 1, {}, now, nil
            opening=now
        end
        if not screen or busy or (now<probe and (not due or now<due)) then return end
        local _,view,list = widgets(screen,live,is_list)
        if now>=probe then
            probe=now+.4
            if view then
                local ok,key=pcall(function()
                    local count=view:GetNumItems()
                    return table.concat({tostring(view:GetCurrentScrollOffset()),tostring(count),
                        tostring(count>0 and view:GetItemAt(0))},'|')
                end)
                if ok then
                    if signature and key~=signature then pass,due,observed=1,now+.15,{} end
                    signature=key
                end
            end
        end
        if not due or now < due then return end
        -- Only inspect this opening's visible tile view. A shell, a different
        -- tab and the hidden entries of the recycled list are outside this pass.
        due = nil
        local entries
        if loot and read_loot and view then list,entries=read_loot(view) end
        if not list or (loot and read_loot and not entries) then
            report({pass=pass,stage=view and 'grid_unavailable' or 'view_unavailable'})
            pass,due=1,now+(not loot and now-opening<.6 and .08 or .45)
            return
        end
        local bridge = get_bridge()
        entries = entries or bridge:GetVRInventoryEntries(list)
        local result = {page=loot and 'loot' or 'inventory',pass=pass, occupied=0, blank=0, hidden=0, transparent=0, different=0,examples={},
            repaired=0,displayed=#(entries or {})}
        local pending = {}
        for _, entry in ipairs(entries or {}) do
            if live(entry) and entry:IsVisible() then
                local data, image = entry['Inventory Slot Data'], entry.Image_Picture
                if live(data) and live(image) and data.m_IsEmpty == false and (data.m_Amount or 0) > 0 then
                    result.occupied = result.occupied + 1
                    if not image:IsVisible() then
                        result.hidden = result.hidden + 1
                        pending[entry]=data
                        if pass==2 and observed[entry]==data then
                            pcall(function() entry:OnListItemObjectSet(data) end)
                            if entry['Inventory Slot Data']==data and not image:IsVisible() then
                                local texture=bridge:GetVRResidentInventoryIcon(data)
                                if live(texture) then
                                    image:SetBrushFromTexture(texture,false)
                                    pcall(function()entry:UpdateItemIcon(texture)end)
                                    pcall(function()if not image:IsVisible() then image:SetVisibility(4) end end)
                                    if image:IsVisible() then result.repaired=result.repaired+1 end
                                else pcall(function()bridge:RequestVRRowIcon(image,data)end) end
                            end
                        end
                    else
                        local resource=image.Brush.ResourceObject
                        local missing=not live(resource)
                        local placeholder=false
                        if not missing then pcall(function()
                            placeholder=resource:get_full_name():lower():find('itemicon_wip',1,true)~=nil
                        end) end
                        local transparent=alpha(image)<.005
                        if missing then result.blank=result.blank+1 end
                        if transparent then result.transparent=result.transparent+1 end
                        pending[entry] = data
                        if pass == 2 and observed[entry] == data then
                            local texture = bridge:GetVRResidentInventoryIcon(data)
                            if live(texture) then
                                local stale=false
                                if not missing and resource~=texture then
                                    result.different=result.different+1
                                    pcall(function()
                                        local actual,expected=resource:get_full_name(),texture:get_full_name()
                                        -- A material brush or a valid custom icon can legitimately differ
                                        -- from the row's base texture. Only replace an identifiable item mixup.
                                        local a=actual:lower():match('%.t_itemicon_(it[%w_]+)$')
                                        local b=expected:lower():match('%.t_itemicon_(it[%w_]+)$')
                                        stale=b and (a and a~=b or actual:find('T_ItemIcon_WIP',1,true)) or false
                                        if #result.examples<4 then
                                            result.examples[#result.examples+1]={shown=actual,base=expected,mismatch=not not stale}
                                        end
                                    end)
                                end
                                if missing or transparent or stale then
                                    if missing or stale then image:SetBrushFromTexture(texture,false) end
                                    -- W_Inventory_Slot applies the game's icon override table here.
                                    pcall(function() entry:UpdateItemIcon(texture) end)
                                    if transparent then
                                        pcall(function() entry:SetCanBeUsed(data.m_CanBeUsedByPlayer) end)
                                        pcall(function() if image:GetRenderOpacity()<.005 then image:SetRenderOpacity(1) end end)
                                        pcall(function() if image.ColorAndOpacity.A<.005 then image:SetOpacity(1) end end)
                                        pcall(function()
                                            local tint=image.Brush.TintColor
                                            if tint.ColorUseRule==0 and tint.SpecifiedColor.A<.005 then
                                                tint.SpecifiedColor.A=1;image:SetBrushTintColor(tint)
                                            end
                                        end)
                                    end
                                    if image.Brush.ResourceObject~=resource or (transparent and alpha(image)>=.005) then
                                        result.repaired=result.repaired+1
                                    end
                                end
                            elseif missing or placeholder then
                                -- This cooked event requests the data's soft icon and processes its
                                -- OnLoaded callback. Do not load textures synchronously in the game tick.
                                pcall(function() entry:OnListItemObjectSet(data) end)
                                pcall(function()bridge:RequestVRRowIcon(image,data)end)
                            end
                        end
                    end
                end
            end
        end
        if not loot and pass==1 and result.displayed==0 and now-opening<.6 then
            due=now+.08
            return
        end
        result.elapsed_ms=math.floor((now-opening)*1000+.5)
        report(result)
        if pass == 1 then
            pass, due, observed = 2, now + (loot and .50 or .05), pending
        else
            -- Pooled rows can be rebound without a change in count or scroll offset.
            pass,due,observed=1,now+(loot and 1.5 or 2.45),{}
        end
    end
end

-- The editor's ten fixed tiles are not entries of the scrolling inventory list.
-- Display the same slot contents as the B wheel, without changing slot data,
-- input focus or the hit-test path of an occupied or empty tile.
function Icons.quickbar(live,read_slot,texture_for,report)
    local marks,owner,due,editor={},nil,0,nil
    local missing_row,changed_row,original_visibility
    local function release_row()
        if live(changed_row) then pcall(function()
            if changed_row:GetVisibility()==4 then changed_row:SetVisibility(original_visibility) end
        end) end
        missing_row,changed_row,original_visibility=nil,nil,nil
    end
    local function remove(tile)
        local mark=marks[tile]
        if not mark then return end
        if mark.applied and live(mark.image) then
            pcall(function()
                if mark.image.Brush.ResourceObject==mark.applied then
                    mark.image:SetBrushResourceObject(live(mark.original) and mark.original or nil)
                    if mark.visibility and mark.image:GetVisibility()==4 then mark.image:SetVisibility(mark.visibility) end
                end
            end)
        end
        marks[tile]=nil
    end
    return function(menu,now,forget)
        if forget then marks={};owner=nil;due=0;editor=nil;missing_row,changed_row,original_visibility=nil,nil,nil;return end
        local kind=menu and menu.menu_kind
        if owner and menu and menu.scan_pc and owner~=menu.scan_pc then marks={};missing_row,changed_row,original_visibility=nil,nil,nil end
        local current=kind=='quickslot' and menu.widget or nil
        if current~=editor or not menu or not menu.blocking or menu.overlay then release_row();editor=current;due=0 end
        if (kind~='inventory' and kind~='quickslot') or not menu.blocking or menu.overlay or owner~=menu.scan_pc then
            for tile in pairs(marks) do remove(tile) end
            owner=menu and menu.scan_pc;due=0
            if (kind~='inventory' and kind~='quickslot') or not menu.blocking or menu.overlay then return end
        end
        if now<due then return end
        due=now+.45
        local seen,visited,items,branches={},{},{},{}
        local failure
        local function tile_at(panel,key,index)
            local tile=panel[key]
            if not live(tile) or not tile:IsVisible() then return end
            local entry=items[index]
            if entry==nil then
                local kind=index==1 and 3 or (index==2 and 4 or 5)
                local slot=index>2 and index-3 or 0
                local cls=read_slot(kind,slot)
                entry=live(cls) and cls or false
                items[index]=entry
            end
            local mark=marks[tile]
            if not entry then
                if mark then remove(tile) end
                return
            end
            -- These are the game's existing UImages inside its SizeBox/ScaleBox.
            -- IsVisible alone accepts inactive WidgetSwitcher children.
            local function stock(field)
                local ok,image=pcall(function() return tile[field] end)
                if ok and live(image) and menu.visible(image,owner) then return image end
            end
            local picture=stock('Image_Picture')
            local image=picture or stock('Image_EmptyIcon')
            local visibility
            if not image and menu.widget_mounted and menu.widget==editor and editor and editor:GetOpenedFromState()==4 then
                local ok,candidate=pcall(function()return tile.Image_Picture end)
                if ok and live(candidate) and not candidate:IsVisible() and menu.visible(candidate:GetParent(),owner) then
                    image=candidate;visibility=candidate:GetVisibility()
                end
            end
            if mark and (mark.cls~=entry or mark.image~=image) then
                remove(tile);mark=nil
            end
            if not image then return end
            seen[tile]=true
            if mark then
                if not live(image.Brush.ResourceObject) then
                    -- A stock refresh can clear the same brush without changing
                    -- the slot or widget. Repaint it from the current slot.
                    marks[tile]=nil
                elseif mark.applied and image.Brush.ResourceObject~=mark.applied then
                    -- Native slot refresh took ownership of the same UImage.
                    mark.applied=nil;mark.original=nil
                    return
                else
                    if visibility and mark.applied then
                        mark.visibility=mark.visibility or visibility
                        image:SetVisibility(4)
                    end
                    return
                end
            end
            local original=image.Brush.ResourceObject
            local placeholder=false
            if live(original) then
                local ok,name=pcall(function()return original:get_full_name()end)
                placeholder=ok and name and name:match('%.T_ItemIcon_WIP$')~=nil
            end
            -- A populated native picture may use a material, an atlas or a
            -- variant icon. Its authored art and animations take precedence.
            if picture and live(original) and not placeholder then return end
            local texture=visibility and live(original) and not placeholder and original or texture_for(entry)
            if not live(texture) or (texture==original and not visibility) then return end
            if texture~=original then image:SetBrushResourceObject(texture) end
            if visibility then image:SetVisibility(4) end
            marks[tile]={image=image,original=original,applied=texture,cls=entry,visibility=visibility}
        end
        local function paint(panel,key,index)
            local ok,err=pcall(tile_at,panel,key,index)
            if not ok then failure=failure or (key..' '..tostring(err)) end
        end
        local function bar(panel)
            if not live(panel) or visited[panel] then return end
            visited[panel]=true
            if not (menu.widget_mounted and panel==menu.widget) then
                local local_panel=panel:GetOwningPlayer()==owner
                if not local_panel or not menu.visible(panel,owner) then return end
            end
            local function shown(child)
                return live(child) and menu.visible(child,owner)
            end
            local ok,row=pcall(function() return panel.HorizontalBox_QuickSlots end)
            local has_row=ok and live(row)
            if has_row and panel==editor and menu.widget_mounted and not row:IsVisible() then
                local proven,active=pcall(function()
                    if panel:GetOpenedFromState()~=4 or not panel:IsInViewport() or
                        panel:GetOwningPlayer()~=owner or not menu.visible(panel,owner,true) then return false end
                    for _,key in ipairs({'CrossA_Equip','CrossB_Equip','CrossA_Show','CrossB_Show'}) do
                        local found,cross=pcall(function()return panel[key]end)
                        if found and shown(cross) then return false end
                    end
                    local playing,anim=pcall(function()return panel:IsAnimationPlaying(panel.Anim_Show)end)
                    return not (playing and anim)
                end)
                if proven and active then
                    if missing_row==row then
                        original_visibility=row:GetVisibility();changed_row=row
                        row:SetVisibility(4)
                    else missing_row=row end
                else missing_row=nil end
            elseif panel==editor then missing_row=nil end
            local named=false
            if not has_row then
                local found,slot=pcall(function() return panel.Slot_Equipable0 end)
                named=found and live(slot)
            end
            if named or (has_row and shown(row)) then
                branches[named and 'named_slots' or 'HorizontalBox_QuickSlots']=true
                for index=1,10 do
                    local key=index==1 and 'Slot_Melee' or (index==2 and 'Slot_Ranged' or 'Slot_Equipable'..(index-3))
                    paint(panel,key,index)
                end
            else
                for half,name in ipairs({'CrossA_Equip','CrossB_Equip','CrossA_Show','CrossB_Show'}) do
                    local found,cross=pcall(function() return panel[name] end)
                    if found and shown(cross) then
                        branches[name]=true
                        for i,key in ipairs({'SlotUp','SlotRight','SlotDown','SlotLeft'}) do
                            paint(cross,key,2+((half-1)%2)*4+i)
                        end
                    end
                end
            end
        end
        if kind=='quickslot' then bar(menu.widget) end
        for _,candidate in ipairs(menu.candidates or {}) do
            if candidate.info[1]=='quickslot' then pcall(bar,candidate.widget) end
        end
        for tile in pairs(marks) do if not seen[tile] then remove(tile) end end
        local ids={}
        for i=1,10 do
            local cls=items[i]
            ids[i]=cls and cls:get_full_name() or ''
        end
        local count=0
        for _,mark in pairs(marks) do if mark.applied then count=count+1 end end
        local queried=0
        for _ in pairs(items) do queried=queried+1 end
        local layouts={}
        for name in pairs(branches) do layouts[#layouts+1]=name end
        table.sort(layouts)
        report(ids,count,failure,queried,kind,table.concat(layouts,'+'))
    end
end

-- The hotbar's slot IDs differ from its screen order. The inventory bridge
-- already reads these same native addresses for the B wheel.
local function destination(bar,live,point,packet,pc)
    local function hovered(parent,key)
        local ok,value=pcall(function()
            local w=parent[key]
            if not live(w) or not w:IsVisible() then return end
            if point then
                local inside=point(w,packet,pc)
                if inside~=nil then return inside and w end
            end
            return w:IsHovered() and w
        end)
        return ok and value
    end
    local w=hovered(bar,'Slot_Melee')
    if w then return 3,0,w end
    w=hovered(bar,'Slot_Ranged')
    if w then return 4,0,w end
    for slot=0,7 do
        w=hovered(bar,'Slot_Equipable'..slot)
        if w then return 5,slot,w end
    end
    for index,key in ipairs({'CrossA_Equip','CrossB_Equip','CrossA_Show','CrossB_Show'}) do
        local ok,panel=pcall(function()return bar[key]end)
        local checked,shown=pcall(function() return panel:IsVisible() end)
        if ok and live(panel) and (not checked or shown) then
            for i,d in ipairs({'SlotUp','SlotRight','SlotDown','SlotLeft'}) do
                w=hovered(panel,d)
                if w then return 5,((index-1)%2)*4+i-1,w end
            end
        end
    end
end

local function inventory_editor(menu,bar,pos,source_type)
    local state=bar:GetOpenedFromState()
    -- EHUDQuickSlotOpenedFromPriorityState: Inventory=4, HotkeyBinding=1.
    -- The latter is also used in gameplay. Require the inventory's source row,
    -- its live binding key, and the mounted editor confirmed by the stack scan.
    local binding=state==1 and pos~=nil and source_type~=nil and menu.widget_menu and
        menu.widget_kind=='quickslot' and menu.widget==bar and menu.widget_mounted and
        menu.inventory_transition and (menu.slot_held or menu.native_assign_requested)
    return state==4 or not not binding,state
end

local function needs_owned_picker(id)
    return id and (id:match('ItMi_Lute$') or id:match('%.ItMi_VRWaterPipe$') or id:match('%.ItMi_VRBedroll$') or
        id:match('%.ItMi_VRPan$') or id:match('%.ItMi_VREasel$') or id:match('%.ItMi_VRBridgeEasel$') or
        id:match('%.ItMi_VRStool[1-4]$'))
end

function Icons.assignment(live,is_list,get_source,read_slot,report,point,entries,current_lute,queue_lute,cancel_lute,picker)
    local down,press,open,verify,owner=false,nil,nil,nil,nil
    local handoff,clicked,source_down
    local left=false
    local owned
    return function(menu,packet,dt)
        if owned and (not menu and not packet or menu and (menu.assign_cancel or menu.overlay or
            menu.bridge_foreground==false or menu.scan_pc~=owned.owner or
            menu.menu_kind and menu.menu_kind~='inventory' and menu.menu_kind~='quickslot')) then
            picker.close();owned=nil
        end
        if not menu or menu.assign_cancel or menu.overlay or (menu.input_age or 0)>.30 or menu.bridge_foreground==false or
            (menu.menu_kind~='inventory' and menu.menu_kind~='quickslot') or (owner and menu.scan_pc~=owner) then
            if verify and verify.move_queued and cancel_lute then cancel_lute() end
            local source=open or clicked or (press and press.index==nil and not press.lute_tile and press)
            local previous=handoff
            handoff=nil
            -- CommonUI briefly stops polling the pad as the inventory loses
            -- focus. Only a completed lute selection can cross that stale frame.
            local transition=not menu and packet or nil
            if previous and menu and not menu.menu_kind and not menu.assign_cancel and not menu.overlay and
                menu.bridge_foreground~=false and menu.scan_pc==previous.controller and
                os.clock()-previous.at<(previous.lute and 3 or .75) then
                handoff=previous
            end
            if menu and not menu.assign_cancel and not menu.overlay and menu.bridge_foreground~=false and
                (menu.scan_pc==owner or previous and previous.controller==menu.scan_pc) and (menu.input_age or 0)>.30 and
                (menu.menu_kind=='inventory' or menu.menu_kind=='quickslot') and
                (previous or source and source.pos~=nil and source.kind~=nil and (source.explicit or source.held or source.bound_ray)) then
                transition={controller=menu.scan_pc,at=os.clock(),stale=true}
            end
            if transition and owner==transition.controller and source and source.id and
                (not transition.stale or source.explicit or source.held or source.wait) and
                (source.explicit or source.pos~=nil and source.kind~=nil) then
                -- Copy only the data needed by QuickSlotBase. Never carry a
                -- row widget, a held B, or an uncompleted click to the editor.
                handoff={id=source.id,pos=source.pos,kind=source.kind,explicit=source.explicit,
                    controller=owner,at=transition.at}
            elseif transition and previous and previous.controller==transition.controller then
                handoff=previous
            end
            if handoff and needs_owned_picker(handoff.id) and handoff.pos~=nil and handoff.kind~=nil then handoff.lute=true end
            down,press,open,verify,owner=false,nil,nil,nil,nil
            left=false;clicked=nil;source_down=false
            if menu then menu.assign_cancel=nil end
            return
        end
        owner=menu.scan_pc
        local click=packet.down==true
        if verify and verify.move_queued and (menu.widget~=verify.bar or click and not down) then
            if cancel_lute then cancel_lute() end
            verify=nil
        end
        local bind=menu.slot_held and not left
        left=menu.slot_held==true
        if handoff then
            local expired=os.clock()-handoff.at>(handoff.lute and 3 or .75)
            if expired or owner~=handoff.controller or menu.menu_kind=='inventory' and (click or bind) then
                handoff=nil
            elseif menu.menu_kind=='quickslot' and live(menu.widget) then
                local ok,valid=pcall(inventory_editor,menu,menu.widget,handoff.pos,handoff.kind)
                if ok and valid then
                    open={id=handoff.id,pos=handoff.pos,kind=handoff.kind,seen=true,from_gap=true,explicit=handoff.explicit}
                    handoff=nil
                elseif not handoff.lute then handoff=nil end
            elseif menu.menu_kind~='inventory' and not handoff.lute then handoff=nil end
        end
        if owned and not owned.rescanned and picker.ready and picker.ready() then
            owned.rescanned=true;if menu.refresh_slots then menu.refresh_slots() else menu.candidates=nil;menu.scan_time=1;menu.next_stack_scans=2 end
        end
        if owned and menu.menu_kind=='quickslot' and picker.matches(menu.widget) then
            open=open or {id=owned.id,pos=owned.pos,kind=owned.kind,explicit=true}
            if not owned.shown then
                report({stage='lute_editor_visible',source=owned.id,source_type=owned.kind,source_pos=owned.pos})
                owned.shown=true
            end
        end
        if (click and not down or bind) and menu.menu_kind=='inventory' then
            local panel,view,grid
            if live(menu.widget) then panel,view,grid=widgets(menu.widget,live,is_list) end
            -- The X-open fallback can precede an owning widget in the stack.
            -- Use only one actual inventory grid beneath this client's ray.
            if not view and packet.active and point then
                for _,candidate in ipairs(menu.candidates or {}) do
                    if candidate.info[1]=='inventory' and live(candidate.widget) then
                        local ok,p,v,g=pcall(function()
                            local p,v,g=widgets(candidate.widget,live,is_list)
                            if live(g) and p:GetOwningPlayer()==owner and point(g,packet,owner) then return p,v,g end
                        end)
                        if ok and g then
                            if grid and g~=grid then panel,view,grid=nil,nil,nil;break end
                            panel,view,grid=p,v,g
                        end
                    end
                end
            end
            if click and not down then clicked=nil;open=nil end
            if view and packet.active then
                local data,positioned,tile
                if grid and point and entries then
                    for _,entry in ipairs(entries(grid) or {}) do
                        if live(entry) and entry:IsVisible() then
                            local inside=point(entry,packet,owner)
                            if inside~=nil then positioned=true end
                            if inside then data=entry['Inventory Slot Data'];tile=entry;break end
                        end
                    end
                end
                if not positioned and view:IsHovered() then data=view:GetHoveredOrSelectedItem() end
                if live(data) and not data.m_IsEmpty and data.m_Amount>0 then
                    local id,native_pos,inventory_type,auto=get_source(panel,view,grid,data)
                    if id and (data.m_CanBeClicked or id:match('ItMi_Lute$') and native_pos~=nil) then
                        press={id=id,pos=native_pos,kind=inventory_type,data=data,panel=panel,amount=data.m_Amount,
                            u=packet.u,v=packet.v,time=0,auto=auto~=false}
                        if not bind and tile and needs_owned_picker(id) and native_pos~=nil and inventory_type~=nil then
                            press.lute_tile=tile;press.tile=tile;source_down=true
                            report({stage='lute_tile_pressed',source=id,source_type=inventory_type,source_pos=native_pos})
                        end
                        if not bind and auto~=false and tile and not press.lute_tile then
                            local ok,index=pcall(function()
                                -- Preserve desktop drag/long-click when both cursors agree.
                                if view:GetHoveredOrSelectedItem()==data then return end
                                local i=view:GetIndexForItem(data)
                                if i>=0 and view:GetItemAt(i)==data then return i end
                            end)
                            if ok and index~=nil then press.index=index;press.tile=tile;source_down=true end
                        end
                        if bind then
                            open={id=id,pos=native_pos,kind=inventory_type,wait=1.4,
                                bound_ray=tile~=nil and native_pos~=nil and inventory_type~=nil};press=nil
                            report({stage='stock_open_held',source=id})
                        end
                    end
                end
            end
        elseif click and not down and menu.menu_kind=='quickslot' and live(menu.widget) then
            if not open and clicked and clicked.owner==owner then open=clicked end
            if open then open.slot_press=true end
            local kind,slot,visual=destination(menu.widget,live,point,packet,owner)
            if kind then
                if handoff and handoff.lute then
                    -- The screen is still switching. A desktop click here would bind
                    -- the previous stock selection, before our editor can own the lute.
                    source_down=true
                end
                local before,before_count=read_slot(kind,slot)
                verify={kind=kind,slot=slot,before=before,before_count=before_count,expected=open and open.id,delay=.18,
                    bar=menu.widget,visual=visual,pos=open and open.pos,inventory_type=open and open.kind,
                    source_route=open and (open.explicit and 'ray_tile' or open.from_gap and 'inventory_gap' or 'inventory') or 'native_editor'}
                -- Gothic can switch between its gamepad and mouse hotbars on LMB.
                -- Keep that same press in the native inventory editor when it has
                -- already exposed an actionable slot. A regular desktop click still
                -- handles the rest of the screen.
                local ok,pos=pcall(function()
                    local bar=menu.widget
                    local trusted,state=inventory_editor(menu,bar,verify.pos,verify.inventory_type)
                    verify.opened_from=state
                    if not trusted then verify.reason='not_inventory_editor';return end
                    local p=visual.ItemPos
                    verify.visual_pos=p
                    if type(p)~='number' or p%1~=0 or p<0 or p>9 then verify.reason='invalid_slot_position';return end
                    verify.active_on_press=bar:IsSlotActive(p)
                    if not verify.expected then verify.reason='no_verified_source';return end
                    if verify.active_on_press or verify.pos~=nil and verify.inventory_type~=nil then return p end
                    verify.reason='slot_inactive'
                end)
                if ok then verify.editor_pos=pos else verify.error=tostring(pos) end
            end
        end
        if source_down then
            packet.down=false
            if not click then source_down=false end
        end
        if press then
            press.time=press.time+dt
            if menu.menu_kind=='quickslot' then
                if (press.index==nil and not press.lute_tile) or press.explicit then
                    open={id=press.id,pos=press.pos,kind=press.kind,seen=true,explicit=press.explicit}
                end
                press=nil
            elseif not live(press.panel) or (not press.lute_tile and
                (not live(press.data) or press.data.m_Amount~=press.amount)) or
                (not press.delay and (not packet.active or press.index==nil and not press.lute_tile and
                    (math.abs(packet.u-press.u)>.018 or math.abs(packet.v-press.v)>.018))) or
                -- A ray-owned press suppressed the desktop button down. Keep
                -- it until release and validate the same visible tile there.
                (press.time>.65 and not press.tile) then
                clicked=nil;press=nil
            elseif down and not click then
                if press.index~=nil or press.lute_tile then
                    local view=press.panel.TileView_Items
                    local ok,delivered,reason=pcall(function()
                        if press.lute_tile then
                            local panel,current,grid=widgets(press.panel,live,is_list)
                            if not current or not grid then return false,'grid_unavailable' end
                            local function same_source(data,route)
                                if not live(data) or data.m_IsEmpty or data.m_Amount<1 then return false,'empty_row' end
                                local id,pos,kind=get_source(panel,current,grid,data)
                                if id~=press.id or pos~=press.pos or kind~=press.kind then return false,'source_changed' end
                                local indexed,index=pcall(function()return current:GetIndexForItem(data)end)
                                if not indexed then index=nil end
                                if type(index)~='number' or index<0 or current:GetItemAt(index)~=data then
                                    index=nil
                                    for i=0,current:GetNumItems()-1 do
                                        if current:GetItemAt(i)==data then index=i;break end
                                    end
                                end
                                if index==nil then return false,'current_row_not_in_list' end
                                current:SetCurrentIndex(index)
                                local selected=current:GetItemAt(index)
                                if selected~=data then
                                    if not live(selected) or selected.m_IsEmpty then return false,'row_changed_on_selection' end
                                    local selected_id,selected_pos,selected_kind=get_source(panel,current,grid,selected)
                                    if selected_id~=id or selected_pos~=pos or selected_kind~=kind then return false,'row_changed_on_selection' end
                                end
                                -- Build106 ComponentDelegateBinding routes a short left click
                                -- on TileView_Items to this three-argument inventory handler.
                                -- A desktop hover on a different row must not own this click.
                                local handler='BndEvt__W_Inventory_Main_TileView_Items_K2Node_ComponentBoundEvent_0_ItemClickedEventBP__DelegateSignature'
                                if panel:get_class():find_function(handler) then
                                    panel[handler](panel,1,index,selected)
                                elseif current:GetHoveredOrSelectedItem()~=selected or not current:ClickCurrentItem(1) then
                                    return false,'stock_click_unavailable'
                                end
                                press.stock_index=index
                                return true,route
                            end
                            local near
                            for _,entry in ipairs(entries(grid) or {}) do
                                if live(entry) and entry:IsVisible() then
                                    if point(entry,packet,owner) then
                                        return same_source(entry['Inventory Slot Data'],'release_row')
                                    end
                                    if entry==press.tile and point(entry,packet,owner,4) then near=entry end
                                end
                            end
                            if near then
                                return same_source(near['Inventory Slot Data'],'release_edge')
                            end
                            -- Slate can recycle all displayed widgets between
                            -- press and release. A stationary ray still owns the
                            -- item if the bridge confirms its original address.
                            if math.abs(packet.u-press.u)<=.008 and math.abs(packet.v-press.v)<=.008 and
                                live(press.data) and not press.data.m_IsEmpty and press.data.m_Amount==press.amount then
                                return same_source(press.data,'captured_row')
                            end
                            return false,'left_source'
                        end
                        if not live(press.tile) or not point(press.tile,packet,owner) or
                            press.tile['Inventory Slot Data']~=press.data then return false end
                        if press.index~=nil then
                            if view:GetItemAt(press.index)~=press.data then return false end
                            view:SetCurrentIndex(press.index)
                        end
                        -- The stock item click can equip the instrument immediately
                        -- and change its inventory address before the slot is selected.
                        if not press.id:match('ItMi_Lute$') then view:OnItemClicked(1,press.index,press.data) end
                        return true
                    end)
                    if ok and delivered then
                        clicked={id=press.id,pos=press.pos,kind=press.kind,owner=owner,seen=true,explicit=true}
                        if press.lute_tile then
                            local requested=picker and picker.request(press.panel,press.kind,press.pos,press.id)
                            if requested then owned={id=press.id,pos=press.pos,kind=press.kind,owner=owner} end
                            open={id=press.id,pos=press.pos,kind=press.kind,held=not requested,wait=3,explicit=true}
                            report({stage='lute_tile_selected',source=press.id,source_type=press.kind,source_pos=press.pos,
                                route=reason,stock_click_returned=true,stock_index=press.stock_index,picker_requested=requested})
                            if menu.refresh_slots then menu.refresh_slots() else menu.candidates=nil;menu.scan_time=1;menu.next_stack_scans=2 end
                            press=nil
                        else press.delay=.08;press.explicit=true end
                    else
                        report({stage='ray_tile_cancelled',source=press.id,grid_index=press.index,reason=reason,
                            source_type=press.kind,source_pos=press.pos,error=not ok and tostring(delivered) or nil})
                        press=nil
                    end
                else press.delay=.08 end
            elseif press.delay then
                press.delay=press.delay-dt
                if press.delay<=0 then
                    local view=press.panel.TileView_Items
                    local selected=live(view) and press.panel.LastItemClicked
                    if press.auto and (press.explicit or type(selected)=='number' and selected>=0 and
                        (selected==press.data.m_Pos or selected==press.pos or selected==view:GetIndexForItem(press.data)))
                        and not press.panel:IsWearableEquipmentMode() then
                        open={id=press.id,pos=press.pos,kind=press.kind,held=true,wait=1.4,explicit=press.explicit}
                        if menu.refresh_slots then menu.refresh_slots() else menu.candidates=nil;menu.scan_time=1;menu.next_stack_scans=2 end
                        report({stage='stock_open_requested',source=press.id})
                    end
                    press=nil
                end
            end
        end
        if open then
            open.age=(open.age or 0)+dt
            if down and not click and open.slot_press then
                if not verify or (verify.pos==nil and verify.editor_pos==nil) then open.held=false end
                open.slot_press=false
            end
            if menu.menu_kind=='quickslot' then
                if not open.seen then report({stage='stock_bar_visible',source=open.id}) end
                open.seen=true
            elseif open.seen then open=nil
            elseif open.wait then
                open.wait=open.wait-dt
                if open.wait<=0 then
                    report({stage='stock_bar_not_seen',source=open.id})
                    if owned then picker.close();owned=nil end
                    open=nil
                end
            end
            if open and open.held then packet.assign=true end
        end
        if verify and (verify.editor_pos~=nil or verify.expected and needs_owned_picker(verify.expected)) and
            (click or down) then packet.down=false end
        if verify and not click then
            if down then
                local kind,slot,visual
                if packet.active and menu.menu_kind=='quickslot' and live(menu.widget) then
                    kind,slot,visual=destination(menu.widget,live,point,packet,owner)
                    -- Allow a small trigger-release wobble at the outer edge,
                    -- only when no other slot was hit and the same control is visible.
                    if not kind and point and verify.editor_pos~=nil and menu.widget==verify.bar and
                        live(verify.visual) and verify.visual:IsVisible() and point(verify.visual,packet,owner,3) then
                        kind,slot,visual=verify.kind,verify.slot,verify.visual
                    end
                end
                verify.released=kind==verify.kind and slot==verify.slot
                if verify.released then
                    verify.bar,verify.visual=menu.widget,visual
                    if current_lute and verify.expected and needs_owned_picker(verify.expected) then
                        local pos,source_type=current_lute(verify.inventory_type,verify.pos,verify.expected)
                        verify.pos,verify.inventory_type=pos,source_type
                        if pos==nil then
                            verify.reason='lute_no_longer_available';verify.editor_pos=nil
                            verify.source_lost=true
                        end
                    end
                    if verify.editor_pos~=nil then
                        local ok,applied=pcall(function()
                            local bar=verify.bar
                            if not inventory_editor(menu,bar,verify.pos,verify.inventory_type) or visual.ItemPos~=verify.editor_pos then
                                verify.reason='editor_changed';return false
                            end
                            local occupant,quantity=read_slot(verify.kind,verify.slot)
                            if occupant~=verify.before or quantity~=verify.before_count then verify.reason='slot_changed_since_press';return false end
                            if verify.expected and verify.before==verify.expected then verify.reason='already_assigned';return false end
                            if verify.expected and verify.pos~=nil and verify.inventory_type~=nil then
                                bar:ReceiveInventoryItemClicked(verify.pos,verify.inventory_type)
                            end
                            if not live(bar) or not bar:IsSlotActive(verify.editor_pos) then verify.reason='slot_inactive';return false end
                            bar:EquipInSlot(verify.editor_pos)
                            return true
                        end)
                        verify.applied=ok and applied==true
                        if not ok then verify.error=tostring(applied) end
                    end
                end
            end
            verify.delay=verify.delay-dt
            if verify.delay<=0 then
                local after,after_count=read_slot(verify.kind,verify.slot)
                local known=verify.expected and verify.expected~=after and verify.pos~=nil and verify.inventory_type~=nil
                if queue_lute and not verify.move_queued and known and needs_owned_picker(verify.expected) and
                    verify.applied and verify.released and verify.kind==5 and after==verify.before and after_count==verify.before_count and
                    (not after or owned and picker.matches(verify.bar)) and
                    menu.menu_kind=='quickslot' and menu.widget==verify.bar and live(verify.visual) and
                    verify.visual:IsVisible() and verify.visual.ItemPos==verify.editor_pos and
                    inventory_editor(menu,verify.bar,verify.pos,verify.inventory_type) then
                    verify.move_queued=queue_lute(verify.bar,verify.inventory_type,verify.pos,verify.slot,verify.editor_pos,verify.expected,verify.before,verify.before_count)
                    if verify.move_queued then verify.delay=.20;down=click;return end
                end
                if verify.expected and verify.editor_pos==nil and not verify.retry and not verify.source_lost and verify.released and after==verify.before and (known or not after)
                    and menu.menu_kind=='quickslot' and
                    menu.widget==verify.bar and live(verify.bar) and live(verify.visual) then
                    -- Give Slate first chance. If it left the slot untouched, deliver the
                    -- selected inventory row to this same editor and use Gothic's binding
                    -- routine, with the control's own ItemPos (not a keyboard digit).
                    local ok,applied=pcall(function()
                        local bar=verify.bar
                        if not inventory_editor(menu,bar,verify.pos,verify.inventory_type) or not verify.visual:IsVisible() then return false end
                        local pos=verify.visual.ItemPos
                        if type(pos)~='number' or pos%1~=0 or pos<0 or pos>9 then return false end
                        if known then bar:ReceiveInventoryItemClicked(verify.pos,verify.inventory_type)
                        else
                            local data=verify.visual['Inventory Slot Data']
                            if bar.m_IsBindingPressed~=true or not live(data) or data.m_IsEmpty~=true then return false end
                        end
                        if not bar:IsSlotActive(pos) then return false end
                        bar:EquipInSlot(pos)
                        return true
                    end)
                    verify.retry=ok and applied or false
                    if verify.retry then
                        verify.delay=.18;down=click;return
                    end
                end
                local stage='slot_unchanged'
                if after~=verify.before then
                    stage=not verify.expected and 'stock_changed_unverified' or after==verify.expected and 'slot_changed' or 'wrong_item'
                end
                local source_after
                if verify.inventory_type==5 and verify.pos~=nil then source_after=read_slot(5,verify.pos) end
                report({stage=stage,kind=verify.kind,slot=verify.slot,before=verify.before,after=after,
                    source_pos=verify.pos,expected=verify.expected,stock_retry=verify.retry,
                    source_type=verify.inventory_type,source_after=source_after,native_move_requested=verify.move_queued,
                    wheel_index=verify.kind==5 and verify.slot+3 or verify.kind-2,
                    editor_pos=verify.editor_pos,editor_applied=verify.applied,editor_error=verify.error,
                    source_route=verify.source_route,opened_from=verify.opened_from,visual_pos=verify.visual_pos,
                    active_on_press=verify.active_on_press,
                    reason=not verify.released and 'pointer_left_slot' or verify.reason or
                        (verify.applied and after==verify.before and 'unchanged_after_equip' or nil),
                    released_over_slot=verify.released,selected_matches=verify.expected~=nil and after==verify.expected})
                if open and open.held then packet.assign=menu.slot_held or nil;open.held=false end
                if owned and after==verify.expected and picker.matches(verify.bar) then
                    picker.close();owned=nil;open=nil
                end
                verify=nil;clicked=nil
            end
        end
        down=click
    end
end

return Icons
