local M={version='0.3.501',enabled=true,active=false,trigger=0,sequence=0,elapsed=0,scroll_y=0,wheel_seq=0,wheel_delta=0}
local function inverse(q) return {x=-q.x,y=-q.y,z=-q.z,w=q.w} end
function M.rotate(q,v)
    local tx=2*(q.y*v.z-q.z*v.y);local ty=2*(q.z*v.x-q.x*v.z);local tz=2*(q.x*v.y-q.y*v.x)
    return {x=v.x+q.w*tx+q.y*tz-q.z*ty,y=v.y+q.w*ty+q.z*tx-q.x*tz,z=v.z+q.w*tz+q.x*ty-q.y*tx}
end
-- Keep controller aiming independent of the avatar's animation and finger curl.
local function sample_controller(get,index,p,q)
    if not get then return false end
    p.x,p.y,p.z=0,0,0
    q.x,q.y,q.z,q.w=0,0,0,0
    get(index,p,q)
    local norm=q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w
    -- Inactive actions can return an identity transform at the tracking origin.
    return norm>.98 and norm<1.02 and p.x*p.x+p.y*p.y+p.z*p.z<1e8 and
        (p.x~=0 or p.y~=0 or p.z~=0 or q.x~=0 or q.y~=0 or q.z~=0)
end
M.sample_controller=sample_controller
function M.controller_ray(vr)
    local index=vr.get_right_controller_index()
    if not index or index<0 or index==4294967295 then return end
    local p=M.controller_position or UEVR_Vector3f.new()
    local q=M.controller_rotation or UEVR_Quaternionf.new()
    M.controller_position,M.controller_rotation=p,q
    if sample_controller(vr.get_aim_pose,index,p,q) or sample_controller(vr.get_pose,index,p,q) then
        return p,M.rotate(q,{x=0,y=0,z=-1})
    end
end
function M.project(p,d,origin,q,distance,size,aspect,ox,oy)
    local a=M.rotate(inverse(q),{x=p.x-origin.x,y=p.y-origin.y,z=p.z-origin.z})
    local b=M.rotate(inverse(q),d)
    if b.z>=-.0001 or size<=0 or aspect<=0 then return end
    local t=(-distance-a.z)/b.z
    if t<=0 or t>20 then return end
    local u=.5+(a.x+b.x*t-ox)/(size*aspect)
    local v=.5-(a.y+b.y*t-oy)/size
    if u<0 or u>1 or v<0 or v>1 then return end
    return u,v,t
end
function M.scroll_step(y,dt)
    local direction=y>10000 and 1 or (y< -10000 and -1 or 0)
    if direction==0 then M.scroll_dir=0;M.scroll_timer=0;return 0 end
    if direction~=M.scroll_dir then M.scroll_dir=direction;M.scroll_timer=.22;return direction end
    M.scroll_timer=(M.scroll_timer or 0)-dt
    if M.scroll_timer<=0 then
        local deflection=math.min(1,(math.abs(y)-10000)/22767)
        M.scroll_timer=math.max(.065,.17-.105*deflection+M.scroll_timer)
        return direction
    end
    return 0
end
-- XInput polling transforms packets only. The game thread owns the widget state.
function M.gameover_input(g,dead)
    local a=math.floor(g.wButtons/4096)%2==1
    if not a then
        M.gameover_a=false;M.gameover_swallow=nil
        return
    end
    if dead and M.blocking and not M.overlay and M.gameover_page and M.gameover_page==M.widget then
        if not M.gameover_a then M.gameover_press=M.gameover_page end
        M.gameover_swallow=true
    end
    M.gameover_a=true
    if M.gameover_swallow then g.wButtons=g.wButtons-4096 end
end

local function pause_gamepad(kind)
    return kind=='pause' or kind=='main' or kind=='death' or kind=='saves' or kind=='settings' or kind=='difficulty' or
        kind=='modal' and (M.frontend or M.pause_stack or M.save_stack)
end
local management={inventory=true,quickslot=true,map=true,stats=true,glossary=true,journal=true}
local function hand_route(kind)
    return management[kind] or kind=='trade' and M.trade_owner~='pad'
end
local function pad_only(kind)
    return not not kind and not hand_route(kind)
end
local function inventory_mouse(kind)
    return M.enabled and (kind=='inventory' or kind=='quickslot')
end
-- Finish held menu inputs before giving them back to inventory or gameplay.
function M.release_save_input(g)
    if pause_gamepad(M.menu_kind) or M.menu_kind=='loot' then return end
    local mask=M.save_buttons or 0
    if mask~=0 then
        local still_down=0
        local bit=1
        while bit<=mask do
            if math.floor(mask/bit)%2==1 and math.floor(g.wButtons/bit)%2==1 then
                g.wButtons=g.wButtons-bit;still_down=still_down+bit
            end
            bit=bit*2
        end
        M.save_buttons=still_down~=0 and still_down or nil
    end
    if M.save_lt then M.save_lt=(g.bLeftTrigger or 0)>45;g.bLeftTrigger=0 end
    if M.save_rt then M.save_rt=(g.bRightTrigger or 0)>45;g.bRightTrigger=0 end
end
-- Run before inventory, world interaction and the station branch rewrite XInput.
-- Once an edge belongs to this panel, keep its release out of the next context.
function M.recipe_buttons(g,enabled)
    local a=math.floor(g.wButtons/4096)%2==1
    local x=math.floor(g.wButtons/8192)%2==1
    local cards=M.recipe_cards
    local owner=enabled and not M.overlay and M.menu_kind=='crafting' and cards and cards.input_ready
        and cards.root==M.widget and cards.root or nil
    if owner~=M.recipe_owner then
        if M.recipe_owner and cards then cards.buttons(false,false);cards.back_pending=false end
        M.recipe_block_a=a and M.recipe_prev_a;M.recipe_block_x=x and M.recipe_prev_x
    end
    if not a then M.recipe_block_a=false;M.recipe_consume_a=false end
    if not x then M.recipe_block_x=false;M.recipe_consume_x=false end
    if owner then
        if x and a then M.recipe_block_a=true end
        cards.buttons(a and not M.recipe_block_a,x and not M.recipe_block_x)
        M.recipe_consume_a=a;M.recipe_consume_x=x
    end
    if a and M.recipe_consume_a then g.wButtons=g.wButtons-4096 end
    if x and M.recipe_consume_x then g.wButtons=g.wButtons-8192 end
    M.recipe_prev_a=a;M.recipe_prev_x=x;M.recipe_owner=owner
end
function M.route_sticks(g,kind,packet,resume_walk)
    M.scroll_y=0
    if M.last_route~=kind then
        M.input_serial=((M.input_serial or 0)+1)%4294967296
        M.last_route=kind
        -- The previous serial was already applied before routing. Publish this edge
        -- on the current poll even if the physical stick hasn't moved.
        if packet and packet.dwPacketNumber then packet.dwPacketNumber=(packet.dwPacketNumber+1)%4294967296 end
    end
    local x,y=g.sThumbRX or 0,g.sThumbRY or 0
    local left=math.max(math.abs(g.sThumbLX or 0),math.abs(g.sThumbLY or 0))
    local right=math.max(math.abs(x),math.abs(y))
    if not kind then
        if M.hold_left then g.sThumbLX=0;g.sThumbLY=0;M.hold_left=left>8500 end
        if M.hold_right then g.sThumbRX=0;g.sThumbRY=0;M.hold_right=right>8500 end
        M.nav_direction=0
        return
    end
    -- Loot navigation uses the right stick. A pickup or a brief native movement
    -- lock masks this packet only, without requiring the walking stick to recenter.
    -- Keep any release gate already owned by a different screen.
    M.hold_left=left>8500 and (M.hold_left or not (resume_walk or kind=='loot'))
    M.hold_right=right>8500
    g.sThumbLX=0;g.sThumbLY=0;g.sThumbRX=0;g.sThumbRY=0
    local horizontal=math.abs(x)>math.abs(y)
    if kind=='blocked' then
        -- Back closes the panel before this poll has finished. A trigger in
        -- that same packet must not reach a different native action.
        if M.menu_kind=='loot' then
            M.save_lt=(g.bLeftTrigger or 0)>45;M.save_rt=(g.bRightTrigger or 0)>45
        end
        g.bRightTrigger=0;g.bLeftTrigger=0;M.nav_direction=0
        return
    end
    if pause_gamepad(kind) or kind=='loot' then
        -- UEVR maps physical Quest X to native FaceButtonRight (Back).
        local buttons=g.wButtons
        local accept=math.floor(buttons/4096)%2==1
        local back=math.floor(buttons/8192)%2==1
        -- A grabs one item in loot; the nested quantity picker confirms with
        -- the same A. Require a release when its owner changes.
        local page_kind=kind=='loot' and M.loot_quantity and 'loot_quantity' or kind
        if M.pad_input_page~=M.widget or M.pad_input_kind~=page_kind then
            local held=M.save_buttons or 0
            M.pad_hold_a=accept and math.floor(held/4096)%2==1
            M.pad_hold_x=back and math.floor(held/8192)%2==1
            M.pad_input_page=M.widget;M.pad_input_kind=page_kind
        end
        M.pad_hold_a=M.pad_hold_a and accept;M.pad_hold_x=M.pad_hold_x and back
        M.save_buttons=buttons~=0 and buttons or nil
        M.save_lt=(g.bLeftTrigger or 0)>45;M.save_rt=(g.bRightTrigger or 0)>45
        g.wButtons=(accept and not M.pad_hold_a and 4096 or 0)+(back and not M.pad_hold_x and 8192 or 0)
        g.bLeftTrigger=0;g.bRightTrigger=0
    elseif kind=='crafting' then
        -- Native Cook is a held FaceButtonBottom, Back is FaceButtonRight.
        -- The recipe list and quantity slider both use stock Generic D-pad actions.
        local buttons=g.wButtons
        local cook=math.floor(buttons/4096)%2==1 and 4096 or 0
        local back=math.floor(buttons/8192)%2==1 and 8192 or 0
        g.wButtons=buttons%16+cook+back
        g.bRightTrigger=0;g.bLeftTrigger=0
    end
    if kind=='trade' then
        -- Only a deliberate stick move or A transfers navigation to CommonUI.
        -- Keep the physical trigger out of the game's own trade bindings.
        g.bRightTrigger=0
        if M.trade_owner~='pad' then
            if math.floor(g.wButtons/4096)%2==1 then g.wButtons=g.wButtons-4096 end
            M.nav_direction=0;M.nav_pointer=nil;return
        end
    end
    if kind=='inventory' and M.player_inventory and M.player_inventory.quantity==M.widget then
        local buttons=g.wButtons or 0
        local accept=math.floor(buttons/4096)%2==1 and 4096 or 0
        local back=math.floor(buttons/8192)%2==1 and 8192 or 0
        local dir=right>17500 and (horizontal and (x>0 and 8 or 4) or (y>0 and 1 or 2)) or 0
        g.wButtons=accept+back+dir;g.bLeftTrigger=0;g.bRightTrigger=0;return
    end
    if inventory_mouse(kind) then
        M.nav_direction=0;M.nav_pointer=nil;M.nav_accept=false
        if M.active then
            -- Keep the native View/X/back binding. Gamepad accept, shoulders and
            -- D-pad switch the stock inventory's input type and replace the PC hotbar.
            local back=math.floor(g.wButtons/8192)%2==1 and 8192 or 0
            local view=math.floor(g.wButtons/32)%2==1 and 32 or 0
            g.wButtons=back+view
            if kind=='inventory' and M.over_panel and not horizontal and math.abs(y)>10000 then M.scroll_y=y end
        end
        return
    end
    local direction=horizontal and (x>0 and 8 or 4) or (y>0 and 1 or 2)
    local previous=M.nav_direction or 0
    if right<10000 then direction=0
    elseif right<17500 or (previous~=0 and previous~=direction and math.abs(math.abs(x)-math.abs(y))<3500) then
        direction=previous
    end
    local list=kind=='inventory' or kind=='loot' and not M.loot_quantity or kind=='trade'
    M.nav_direction=direction
    if kind=='crafting' and M.recipe_cards and M.recipe_cards.capture(direction,g.wButtons) then return end
    local lock=M.lockpick_input
    if kind=='lockpick' and lock and lock.handlers and lock.page==M.widget then
        if direction==0 then lock.armed=true end
        if direction~=0 and lock.armed and direction~=lock.last and g.wButtons%16==0 and #lock.pending<4 then
            lock.pending[#lock.pending+1]={direction=direction,at=os.clock(),x=x,y=y}
        end
        lock.last=direction
        return
    end
    local save=M.save_navigation
    if kind=='saves' and save and save.page==M.widget then
        local vertical=direction==1 and -1 or (direction==2 and 1 or 0)
        if vertical==0 then save.held=0;save.gate=false end
        if g.wButtons~=0 then save.step=nil;save.held=0;save.gate=vertical~=0 end
        if vertical~=0 then
            if not save.gate and save.held~=vertical then save.step=vertical;save.held=vertical end
            return -- one vertical move in TileView_Saves, never a simultaneous Slate D-pad move
        end
    end
    if direction==0 then return end
    M.nav_pointer=true;M.nav_u=M.last_u;M.nav_v=M.last_v
    -- DT_Input_Generic/GridView_Select_2D consumes Left2D. Other screens use
    -- Slate D-pad navigation, including Slider_Increase/Decrease and DT_Input_Locpicking.
    if list then
        local value=math.min(32767,right)
        if direction==4 or direction==8 then g.sThumbLX=direction==8 and value or -value
        else g.sThumbLY=direction==1 and value or -value end
    elseif math.floor(g.wButtons/direction)%2==0 then g.wButtons=g.wButtons+direction end
end
function M.pointer_wanted(u,v)
    if not M.enabled or not hand_route(M.menu_kind) then return false end
    M.nav_pointer=nil;M.nav_accept=false
    M.last_u=u;M.last_v=v
    return true
end
-- A pooled UserWidget can still be activated and owned by this controller.
-- Only cross the widget tree boundary from the actual root of its wrapper.
function M.mounted(widget,pc)
    local current=widget
    for depth=1,40 do
        if not current or (UEVR_UObjectHook and not UEVR_UObjectHook.exists(current)) or not current:IsVisible() then return false end
        local ok,owner=pcall(function() return current:GetOwningPlayer() end)
        if ok and owner and pc and owner~=pc then return false end
        ok,owner=pcall(function() return current:IsInViewport() end)
        if ok and owner then return true end
        local parent=current:GetParent()
        if parent then
            ok,owner=pcall(function() return parent:GetActiveWidget() end)
            if ok and owner~=current then return false end
        else
            ok,parent=pcall(function()
                local wrapper=current:get_outer():get_outer()
                if wrapper.WidgetTree.RootWidget==current then return wrapper end
            end)
            if not ok then return false end
        end
        current=parent
    end
    return false
end
-- A trigger edge can open W_Hotbar before the next general widget census.
function M.refresh_slots()
    M.slot_probe=true;M.scan_time=1
end
function M.click_input(g)
    if M.menu_kind=='trade' then
        local trigger=g.bRightTrigger or 0
        if (math.max(math.abs(g.sThumbRX or 0),math.abs(g.sThumbRY or 0))>17500 or
            math.floor((g.wButtons or 0)/4096)%2==1) and trigger<45 then
            M.trade_owner='pad'
        elseif trigger>90 and (M.trade_trigger or 255)<45 and M.trade_owner=='pad' then
            M.trade_owner='hand';M.trade_press=true
        end
        M.trade_trigger=trigger
    end
    if not hand_route(M.menu_kind) then M.trigger=0;M.nav_accept=false;return end
    if M.menu_kind=='inventory' and M.armed and (M.trigger or 0)<=90 and (g.bRightTrigger or 0)>90 then
        -- The editor may have just replaced the inventory under a resting ray.
        -- Identify the live page before routing this click on the next UI tick.
        M.refresh_slots()
    end
    M.trigger=g.bRightTrigger or 0
end
if not uevr then return M end
local vr=uevr.params.vr
function M.setting(key,default)
    M.setting_fail=M.setting_fail or {}
    local ok,value=false,nil
    if not M.setting_fail[key] then ok,value=pcall(function() return vr:get_mod_value(key) end) end
    if ok and value~=nil and value~='' then return value end
    M.setting_fail[key]=true
    if not M.saved_settings then
        local saved_ok,saved=pcall(function() return json and json.load_file('gothic_vr_panel.json') end)
        M.saved_settings=saved_ok and type(saved)=='table' and saved or {}
    end
    if M.saved_settings[key]~=nil then return M.saved_settings[key] end
    return default
end
local function number(key,default) return tonumber(M.setting(key,default)) or default end
function M.visible(widget,pc,strict_owner)
    if UEVR_UObjectHook and not UEVR_UObjectHook.exists(widget) then return false end
    local current=widget;local attached=false;local owned=false
    for depth=1,24 do
        if not current or not current:IsVisible() then return false end
        if pc and not owned then
            local ok,owner=pcall(function() return current:GetOwningPlayer() end)
            if ok and owner then
                if owner~=pc then return false end
                owned=true
            end
        end
        local viewport_ok,viewport=pcall(function() return current:IsInViewport() end)
        if viewport_ok and viewport then return owned or not strict_owner end
        local parent=current:GetParent()
        if parent then
            -- A WidgetSwitcher can retain visible children on inactive tabs.
            local ok,selected=pcall(function() return parent:GetActiveWidget() end)
            if ok and selected~=current then return false end
            attached=true;current=parent
        else
            -- A nested UserWidget's root has no panel parent; continue at its owner.
            local owner_ok,owner=pcall(function() return current:get_outer():get_outer() end)
            local visible_ok=owner_ok and owner and pcall(function() return owner:IsVisible() end)
            if visible_ok then current=owner
            else
                local ok,value=pcall(function() return current:IsActivated() end)
                if strict_owner then return false end
                if ok then return value==true end
                return attached
            end
        end
    end
    return false
end
-- The sleep HUD shell also owns the clock shortcut. Only the inner sleep panel
-- is a modal screen. These are exact stock roots, not arbitrary widget descendants.
local menu_roots={
    w_sleepui_c={'sleep',5},w_lockpickui_c={'lockpick',5},
    w_genericmodalokcancel_c={'modal',9},w_modal_yesno_c={'modal',9},w_popup_textinput_c={'modal',9},
    w_frontendstack_c={'shell',0},
    w_gameovermenu_c={'death',3},w_pausemenu_c={'pause',3},w_mainmenu_c={'main',2},
    w_settingsmain_c={'settings',6},w_savedgamespage_c={'saves',6},w_difficultyselectionmenu_c={'difficulty',6},
    w_lootcontainer_chest_c={'loot',5},w_lootcontainer_corpse_c={'loot',5},
    w_animatedbookui_c={'book',7},w_writingui_c={'writing',7},w_armorcustomization_main_c={'armor',5},
    w_trading_main_c={'trade',6},w_managementui_main_c={'inventory',1},w_inventory_main_c={'inventory',3},
    w_hotbar_c={'quickslot',5},w_hotbar_controlled_c={'quickslot',5},w_crossbar_c={'quickslot',5},
    w_map_main_c={'map',4},w_quests_main_c={'journal',4},w_glossary_main_c={'glossary',4},w_stats_main_c={'stats',4},
    w_crafting_main_c={'crafting',5},w_photomode_main_c={'photo',5}
}
local function stock_type(widget)
    local ok,name=pcall(function() return widget:get_full_name():lower() end)
    if not ok then return end
    local class=name:match('^(%S+)') or name
    return menu_roots[class:match('([^%./]+)$') or class],name
end
local function stack_top(widget,field)
    return widget[field]:GetActiveWidget()
end
-- CommonUI stacks display their current child through Slate. The child can
-- have no UPanelWidget parent, while older pages are still alive in the pool.
local function top_screen(widget,info,pc,mounted)
    local from_save=false
    local from_pause=false
    local child_of_stack=false
    for depth=1,5 do
        local kind=info[1]
        from_save=from_save or kind=='saves'
        from_pause=from_pause or kind=='pause'
        local next_widget,next_info
        local has_modal=kind=='pause' or kind=='main' or kind=='death' or kind=='saves'
        local ok,modal
        if has_modal then ok,modal=pcall(stack_top,widget,'Stack_Modal') end
        if ok and modal and modal~=widget then
            next_widget=modal
            next_info=stock_type(modal) or {'modal',9}
        else
            local field=kind=='inventory' and 'WidgetSwitcher_Content' or
                (kind=='pause' and 'Stack_Menus') or (kind=='shell' and 'Stack_FrontEnd') or
                (kind=='main' and 'Stack_Parent') or (kind=='death' and 'Stack_Menus')
            if field then
                ok,next_widget=pcall(stack_top,widget,field)
                if ok and next_widget and next_widget~=widget then next_info=stock_type(next_widget) end
            end
        end
        if not next_info then break end
        local shown,visible=pcall(function()
            if UEVR_UObjectHook and not UEVR_UObjectHook.exists(next_widget) then return false end
            if not next_widget:IsVisible() then return false end
            local checked,owner=pcall(function() return next_widget:GetOwningPlayer() end)
            return not checked or not owner or not pc or owner==pc
        end)
        if not shown or not visible then break end
        widget,info,child_of_stack=next_widget,next_info,true
    end
    if info[1]=='shell' then return end
    return widget,info,mounted,child_of_stack,from_save,from_pause
end
local function loot_root_from_focus(pc)
    local node=pc.MyHUD:GetFocusWidget()
    for i=1,24 do
        if not node then break end
        local info=stock_type(node)
        if info and info[1]=='loot' then return node end
        node=node:get_outer()
    end
end
local function proven_root(widget,pc,kind,focused_loot)
    if kind=='loot' then
        if widget:GetOwningPlayer()~=pc or not widget:IsActivated() or widget.IsClosing==true then return nil end
        if focused_loot==widget then return true,'hud_focus',4 end
        if widget:HasUserFocus(pc) or widget:HasUserFocusedDescendants(pc) then return true,'slate_focus',3 end
        if M.mounted(widget,pc) then return true,'viewport',2 end
        -- A newly opened CommonUI screen can spend a frame without Slate focus.
        -- Only accept its data-backed list during the local pawn's stock loot ability.
        if not focused_loot and M.loot_context and M.loot_context() then
            local view=widget.TileView_Items
            if view and view:IsVisible() then
                if M.prior_loot==widget then return true,'same_open_loot',1 end
                for i=0,math.min(3,view:GetNumItems()-1) do
                    local item=view:GetItemAt(i)
                    if item and item.m_IsEmpty==false and (item.m_Amount or 0)>0 then return true,'native_loot_items',1 end
                end
            end
        end
        return nil
    end
    if kind=='quickslot' then
        -- Build 106 EHUDQuickSlotOpenedFromPriorityState::Inventory == 4.
        -- These same widgets also display permanently in the gameplay HUD.
        local ok,source=pcall(function() return widget:GetOpenedFromState() end)
        local requested_binding=source==1 and (M.slot_held or M.native_assign_requested) and M.inventory_transition
        if not ok or (source~=4 and not requested_binding) then return nil end
        -- The editor created for this client is mounted before its animated
        -- child row is visible. Hiding that row for a refresh doesn't close it.
        if source==4 and widget:GetOwningPlayer()==pc and widget:IsInViewport() then
            if M.lute_picker_owned and M.lute_picker_owned(widget) then return true end
            local focused,has_focus=pcall(function()
                return widget:HasUserFocus(pc) or widget:HasUserFocusedDescendants(pc)
            end)
            if focused and has_focus or (M.slot_held or M.native_assign_requested) and M.inventory_transition then
                return true
            end
        end
        local has_row,row=pcall(function() return widget.HorizontalBox_QuickSlots end)
        if has_row and row and not M.visible(row,pc) then return nil end
        if not M.mounted(widget,pc) then
            local focused,owns=pcall(function() return widget:GetOwningPlayer()==pc and
                (widget:HasUserFocus(pc) or widget:HasUserFocusedDescendants(pc)) end)
            if not focused or not owns then return nil end
        end
        return true
    end
    if kind=='saves' or kind=='modal' then
        local ok,active=pcall(stack_top,widget,'Stack_Parent')
        if ok and active~=widget then return nil end
    end
    local mounted=M.mounted(widget,pc)
    if mounted then return true end
    if kind=='lockpick' then return nil end
    if kind=='trade' or kind=='saves' or kind=='modal' or kind=='pause' or kind=='settings' or kind=='inventory' or kind=='shell' or kind=='map' then
        -- For a directly activated Slate screen, verify membership in its actual
        -- parent stack. IsActivated alone survives on some detached widgets.
        local ok,active=pcall(stack_top,widget,'Stack_Parent')
        if ok and active~=widget then return nil end
        if ok and M.mounted(widget.Stack_Parent,pc) then return true end
        local focused,owns=pcall(function() return pc and (widget:HasUserFocus(pc) or widget:HasUserFocusedDescendants(pc)) end)
        if focused and owns then return true end
        return nil
    end
    return false
end
-- During pawn loss/travel, only these stock screens may receive pointer input.
-- Probe a single concrete widget class per interval, never the outgoing world's HUD.
local restricted_paths={
    death={'MainMenu/W_GameOverMenu','LoadSave/W_SavedGamesPage','MainMenu/W_Modal_YesNo'},
    frontend={'MainMenu/W_MainMenu','LoadSave/W_SavedGamesPage','Settings/W_SettingsMain',
        'MainMenu/W_Modal_YesNo','SelectDifficulty/W_DifficultySelectionMenu','MainMenu/W_GameOverMenu','MainMenu/W_PauseMenu'}
}
local function shown_screen(widget,pc)
    if UEVR_UObjectHook and not UEVR_UObjectHook.exists(widget) then return false end
    local owner=widget:GetOwningPlayer()
    return (not owner or owner==pc) and M.visible(widget,pc,true)
end
local gameover_buttons={'LoadLastSave','LoadGame','m_ReviveButton','MainMenu','Quit'}
local confirmation_buttons={'Button_No','Button_Yes'}
function M.note_death(pc,trace,world)
    -- Read this map's configured delay once at the live-to-dead transition.
    -- Without a known delay retain the previous discovery schedule.
    local now=os.clock()
    local ok,delay=pcall(function() return world.GameState:GetWorldDefinition(world).m_ShowGameOverTimer end)
    if not ok or type(delay)~='number' or not (delay>=0 and delay<=5) then delay=4 end
    M.death_discovery={pc=pc,scan_at=now+delay,root_only_until=now+delay+2,delay=delay,trace=trace}
end
-- ComponentDelegateBinding and string-table overrides in Build 106's W_GameOverMenu.
-- The custom LoadLastSave / Yes / No bindings have no parameter; CommonButtonBaseClicked takes Button.
local death_actions={
    LoadLastSave={'BndEvt__W_GameOverMenu_LoadLastSave_K2Node_ComponentBoundEvent_2_Clicked__DelegateSignature',false,'ui_loadsave_loadlastgame'},
    LoadGame={'BndEvt__W_GameOverMenu_LoadGame_K2Node_ComponentBoundEvent_5_CommonButtonBaseClicked__DelegateSignature',true,'ui_loadsave_loadgame'},
    m_ReviveButton={'BndEvt__W_GameOverMenu_Resume_K2Node_ComponentBoundEvent_1_CommonButtonBaseClicked__DelegateSignature',true,'ui_death_revive'},
    MainMenu={'BndEvt__W_PauseMenu_MainMenu_K2Node_ComponentBoundEvent_3_CommonButtonBaseClicked__DelegateSignature',true,'ui_death_mainmenu'},
    Quit={'BndEvt__W_GameOverMenu_Quit_K2Node_ComponentBoundEvent_0_CommonButtonBaseClicked__DelegateSignature',true,'ui_main_quit'},
    Button_No={'BndEvt__W_Modal_YesNo_Button_No_K2Node_ComponentBoundEvent_1_ClickedEventBP__DelegateSignature'},
    Button_Yes={'BndEvt__W_Modal_YesNo_Button_Yes_K2Node_ComponentBoundEvent_3_ClickedEventBP__DelegateSignature'},
}
-- ComponentDelegateBinding on Build106 W_LockPickUI maps the four
-- W_GenericButton clicks to these parameterless stock graph entry points.
local lock_actions={
    [1]={'MoveUp','Button_MoveUp_K2Node_ComponentBoundEvent_3'},
    [2]={'MoveDown','Button_MoveDown_K2Node_ComponentBoundEvent_4'},
    [4]={'MoveLeft','Button_XAxis_1_K2Node_ComponentBoundEvent_1'},
    [8]={'MoveRight','Button_MoveRight_K2Node_ComponentBoundEvent_2'},
}
function M.lockpick_tick(pc,now,place)
    local page=place and M.menu_kind=='lockpick' and M.widget_mounted and M.widget
    if not page then M.lockpick_input=nil;return end
    local lock=M.lockpick_input
    if not lock or lock.page~=page or lock.pc~=pc then
        M.lockpick_input=nil
        local ok,handlers=pcall(function()
            if page:GetOwningPlayer()~=pc or not M.mounted(page,pc) then return end
            local handlers={}
            for dir,a in pairs(lock_actions) do
                local name='BndEvt__W_LockPickUI_'..a[2]..'_ClickedEventBP__DelegateSignature'
                if not page:get_class():find_function(name) then return end
                handlers[dir]=name
            end
            return handlers
        end)
        M.lockpick_input={page=page,pc=pc,handlers=ok and handlers,pending={}}
        pcall(json.dump_file,'gothic_vr_lockpick_input.json',{
            result=ok and handlers and 'awaiting_neutral' or 'stock_dpad_fallback'},0)
        return
    end
    local press=table.remove(lock.pending,1)
    if not press then return end
    local action=lock_actions[press.direction]
    local ok,status=pcall(function()
        if now-press.at>.20 then return 'expired' end
        if not M.mounted(page,pc) or page:GetOwningPlayer()~=pc or page['Is Fading Out']==true then return 'closed' end
        local button=page['Button_'..action[1]]
        if not button or not button:IsVisible() or not button:GetIsEnabled() then return 'button_unavailable' end
        page[lock.handlers[press.direction]](page)
        return 'handler_returned'
    end)
    pcall(json.dump_file,'gothic_vr_lockpick_input.json',{action=action[1],x=press.x,y=press.y,
        age_ms=math.floor((now-press.at)*1000+.5),result=ok and status or 'handler_error',
        error=not ok and tostring(status) or nil},0)
end
local function restore_gameover_labels(page,now)
    local labels=M.gameover_labels
    if not labels or labels.page~=page then
        labels={page=page,due=0};M.gameover_labels=labels
    end
    if now<labels.due then return end
    labels.due=now+.7
    if not labels.bridge then
        pcall(function()
            local cls=uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRDeathUI')
            if cls then labels.bridge=cls:get_class_default_object() end
        end)
    end
    local checked,repaired=0,0
    for _,name in ipairs(gameover_buttons) do
        local ok,result=pcall(function()
            local b=page[name]
            local text=b and b.Text_Main
            if not text then return end
            if labels.bridge then
                local status=labels.bridge:RestoreGameOverLabel(text,death_actions[name][3])
                if status>=0 then return status end
            end
            if labels[name]~=text then
                b:PreConstruct(false)
                labels[name]=text
            end
        end)
        if ok and result~=nil then checked=checked+1;repaired=repaired+result end
    end
    if labels.checked~=checked or repaired>0 then
        labels.checked=checked
        pcall(json.dump_file,'gothic_vr_death_labels.json',{version=M.version,
            localized=checked,repaired=repaired,bridge=labels.bridge~=nil},0)
    end
end
local function death_button(page,key,pc)
    local button=page[key]
    if not button or not button:IsVisible() or not button:GetIsEnabled() then return end
    -- The Yes/No popup has W_GenericButton children, not W_MainMenuButton.
    if death_actions[key][3] and not button:IsInteractionEnabled() then return end
    local focused=button:HasUserFocus(pc) or button:HasUserFocusedDescendants(pc)
    return button,focused
end
local function death_result(status,kind)
    local r=M.death_result
    if r then
        pcall(json.dump_file,'gothic_vr_death_confirm.json',{version=M.version,button=r.key,
            handler=death_actions[r.key][1],result=status,next_menu=kind,error=r.error},0)
        if status~='awaiting_transition' then M.death_result=nil end
    end
end

-- Only inspect local, mounted post-death UI. The owning pawn can already have
-- been destroyed. Dispatch through CommonUI so the game's own load and exit
-- actions and any confirmation dialogs remain in charge.
local function death_controls(pc,now,place)
    local screen=M.screen
    local death_flow=M.mode=='death' or (screen and screen.class=='w_gameovermenu_c')
    local page=place and death_flow and M.widget_mounted and M.widget
    local keys=page and (M.menu_kind=='death' and gameover_buttons or M.menu_kind=='modal' and confirmation_buttons)
    local press=M.gameover_press
    M.gameover_press=nil
    -- Observe an actual change of the active stack. A return from ProcessEvent
    -- alone does not establish that Gothic opened a page or finished loading.
    if M.death_result and M.runtime and M.hmd and not M.overlay then
        if page and page~=M.death_result.page then death_result('page_changed',M.menu_kind)
        elseif not M.widget_menu then death_result('screen_closed')
        elseif now>=M.death_result.due then death_result('no_transition',M.menu_kind) end
    end
    if not keys then M.gameover_page=nil;M.death_check=nil;M.gameover_labels=nil;return end
    if M.death_check and M.death_check.page==page and now<M.death_check.due and not press then return end
    M.death_check={page=page,due=now+.25}
    M.gameover_page=nil
    if not screen or not shown_screen(screen.widget,pc) then return end
    local top=top_screen(screen.widget,menu_roots[screen.class],pc,true)
    if top~=page then M.scan_time=1;return end
    if M.menu_kind=='death' then restore_gameover_labels(page,now) end
    local first,selected,key
    for _,name in ipairs(keys) do
        local ok,button,focused=pcall(death_button,page,name,pc)
        if ok and button then
            first=first or button
            if focused then selected,key=button,name;break end
        end
    end
    if not selected then
        if first and not page:HasUserFocusedDescendants(pc) then first:SetUserFocus(pc) end
        return
    end
    local action=death_actions[key]
    if not page:get_class():find_function(action[1]) then return end
    M.gameover_page=page
    if press~=page then return end
    -- Loading can leave the source page focused while native travel starts.
    -- Consume repeat confirms until the page changes or the observation expires.
    if M.death_result and M.death_result.page==page and M.death_result.key=='LoadLastSave' then return end
    local ok,err=pcall(function()
        if action[2] then page[action[1]](page,selected) else page[action[1]](page) end
    end)
    M.death_result={page=page,key=key,due=now+(key=='LoadLastSave' and 12 or 1.25),
        error=not ok and tostring(err) or nil}
    death_result(ok and 'awaiting_transition' or 'handler_error')
    M.gameover_page=nil;M.death_check=nil;M.scan_time=1
    return true
end
local function scan_screen(pc,scope)
    M.widget_kind=nil;M.widget=nil;M.widgets=nil;M.trading=false;M.widget_mounted=false
    if M.screen_pc~=pc or M.screen_scope~=scope then
        M.screen=nil;M.screen_slot=0;M.screen_pc=pc;M.screen_scope=scope
    end
    local function use(screen)
        local root,info,_,_,save,pause=top_screen(screen.widget,menu_roots[screen.class],pc,true)
        if not root then return false end
        M.widget_kind=info[1];M.widget=root;M.widget_mounted=true;M.widgets={screen.path}
        M.stack_pause=pause
        if info[1]=='modal' and save then M.save_stack=true end
        return true
    end
    if M.screen then
        local ok,shown=pcall(shown_screen,M.screen.widget,pc)
        if ok and shown then
            return use(M.screen)
        end
        M.screen=nil
    end
    local paths=restricted_paths[scope]
    M.screen_slot=(M.screen_slot or 0)%#paths+1
    local path=paths[M.screen_slot]
    if scope=='death' and M.death_discovery and os.clock()<M.death_discovery.root_only_until then
        path=paths[1] -- before the initial page appears it cannot yet have opened a save or a modal
    end
    local name=path:match('([^/]+)$')
    local key='/Game/UI/CoreMenus/'..path..'.'..name..'_C'
    local cls
    if M.assets and M.assets.resident_class then cls=M.assets.resident_class(key,true)
    else cls=uevr.api:find_uobject('WidgetBlueprintGeneratedClass '..key) end
    if cls then
        for _,widget in ipairs(cls:get_objects_matching(false)) do
            local ok,shown=pcall(shown_screen,widget,pc)
            if ok and shown then
                local screen={widget=widget,class=name:lower()..'_c',path=path}
                if use(screen) then M.screen=screen;M.death_discovery=nil;return true end
            end
        end
    end
    return false
end
local function matches_world(widget,world)
    local current=widget
    for i=1,24 do
        if not current or current==world then return true end
        if current:get_class()==world:get_class() then return false end
        current=current:get_outer()
    end
    return true
end
local station_tags={
    ['action.crafting.cook.cauldron']='pot',['space.cauldron']='pot',
    ['action.crafting.cook.pan']='pan',['space.pan']='pan',
    ['action.crafting.alchemy']='alchemy',['space.alchemylab']='alchemy'
}
local station_codes={pot=1,alchemy=2,pan=3}

function M.bind_station(session,pc)
    if M.station_session==session and M.station_pc==pc then return end
    local previous=M.station_session
    if previous and M.station_pc==pc then
        M.last_station_kind=previous.kind
        M.last_station_recipe=previous.recipe_key
    elseif M.station_pc~=pc then
        M.last_station_kind=nil;M.last_station_recipe=nil
    end
    M.station_session=session;M.station_pc=pc;M.station_wrong=false
    if not previous and not session then return end
    M.candidates=nil;M.scan_time=1
    if M.widget_kind=='crafting' then
        M.widget=nil;M.widget_kind=nil;M.widget_mounted=false;M.widget_menu=false
    end
    if M.placement and M.placement.kind=='crafting' then M.placement.close() end
end

local function inspect_recipe_widget(root,s)
    local tag=root.m_TagStationType.TagName:to_string():lower()
    local actual=station_tags[tag]
    local key
    pcall(function()
        local recipe=root.W_CraftingMenu:GetCurrentRecipeUIData()
        if recipe then
            local title=recipe:GetName()
            key=recipe:get_full_name()..'/'..(type(title)=='string' and title or title:to_string())
        end
    end)
    local reused=key and M.last_station_kind~=s.kind and M.last_station_recipe==key
    return actual,tag,key,reused
end

local function repair_recipe_selection(root,s)
    local menu=root.W_CraftingMenu
    local selected=menu:GetCurrentRecipeUIData()
    local rows=menu.m_RecipeUIData
    if not rows then return end
    local function contains(current)
        for _,recipe in ipairs(rows) do if recipe==current then return true end end
        return false
    end
    if selected and contains(selected) or not selected and #rows==0 then return end
    if s.refreshed_selection==menu then return end
    s.refreshed_selection=menu
    menu:OnRecipesUpdated()
    rows=menu.m_RecipeUIData
    if rows and #rows>0 and not contains(menu:GetCurrentRecipeUIData()) then
        menu:SetCurrentRecipeIndex(0)
    end
end

local function station_report(s,status)
    if s.report_status==status then return end
    s.report_status=status
    pcall(json.dump_file,'gothic_vr_recipes_'..s.kind..'.json',{version='0.3.297',station=s.kind,
        observed=s.observed,tag=s.observed_tag,recipe=s.recipe_key,previous=M.last_station_kind,
        mismatch=s.wrong,requested=s.refresh_sent==true,status=status},2)
end

function M.recover_station(s,dt,pawn,clip,anim,runtime)
    if not s or s~=M.station_session or s.screen_exiting or M.overlay or not s.screen_scans then return end
    if M.widget_kind and M.widget_kind~='crafting' then return end
    if s.refresh_sent and runtime then
        local result=runtime.StationScreenResult
        if result==2 and not s.native_seen then
            s.native_seen=true;M.candidates=nil;M.scan_time=1
        end
        if result==-1 then station_report(s,'request_expired');return end
    end
    if s.observed=='ready' then
        station_report(s,'ready')
        if not s.screen_placed and (s.kind=='pot' or s.refresh_sent) and clip and anim and
            M.placement and M.placement.kind=='crafting' and anim:Montage_GetCurrentSection(clip):to_string():lower()=='idle' then
            M.placement.close()
            s.screen_placed=true
        end
        return
    end
    if s.kind~='pot' and not s.wrong and M.last_station_kind~='pot' then return end
    if s.refresh_sent then
        if s.native_seen then station_report(s,'awaiting_new_screen') end
        return
    end
    if not clip or not anim or not runtime or not M.hmd or not M.runtime then return end
    s.screen_wait=(s.screen_wait or 0)+math.min(dt,.12)
    if s.screen_wait<.85 or s.screen_scans<2 or (s.screen_attempts or 0)>=2 then return end
    if not s.refresh_scan then
        -- A newly added stock screen can appear between two pooled-widget scans.
        s.refresh_scan=s.screen_scans;M.candidates=nil;M.scan_time=1
        return
    end
    if s.screen_scans<=s.refresh_scan then return end
    s.screen_wait=0
    if anim:Montage_GetCurrentSection(clip):to_string():lower()~='idle' then return end
    s.screen_attempts=(s.screen_attempts or 0)+1
    s.refresh_sent=runtime:QueueVRStationScreen(pawn,clip,station_codes[s.kind])==true
    station_report(s,s.refresh_sent and 'requested' or 'unavailable')
end

function M.scan(pc,frontend)
    local previous_widget=M.widget
    M.management_owner=nil;M.lute_picker_page=nil
    if frontend then return scan_screen(pc,frontend==true and 'frontend' or frontend) end
    local result=false;local names={};local priority=0;M.trading=false;M.widget_kind=nil;M.widget=nil;M.widget_mounted=false
    M.cache_scans=(M.cache_scans or 0)+1
    if not M.candidates or M.cache_pc~=pc or M.cache_scans>=10 then
        M.candidates={};M.cache_pc=pc;M.cache_scans=0
        local cls=uevr.api:find_uobject('Class /Script/UMG.UserWidget')
        if not cls then return false end
        local world_ok,world=pcall(function() return pc:get_outer():get_outer() end)
        for _,widget in ipairs(cls:get_objects_matching(false)) do
            pcall(function()
                local name=widget:get_full_name():lower()
                if name:find('default__',1,true) then return end
                -- Match the widget's own type, never the long ownership path of every item slot.
                local kind=name:match('^(%S+)') or name
                local info=menu_roots[kind:match('([^%./]+)$') or kind]
                if info and (not world_ok or not world or matches_world(widget,world)) then
                    M.candidates[#M.candidates+1]={widget=widget,name=name,info=info}
                end
            end)
        end
    end
    if M.slot_probe then
        M.slot_probe=nil
        local ok,bars=pcall(function()
            local cls=uevr.api:find_uobject('Class /Script/G1R.QuickSlotBase')
            return cls:get_objects_matching(false)
        end)
        if ok and bars then
            local known={};for _,candidate in ipairs(M.candidates) do known[candidate.widget]=true end
            for _,bar in ipairs(bars) do
                if not known[bar] then pcall(function()
                    if bar:GetOwningPlayer()~=pc then return end
                    local name=bar:get_full_name():lower()
                    local info=menu_roots[name:match('^(%S+)')]
                    if info and info[1]=='quickslot' then
                        M.candidates[#M.candidates+1]={widget=bar,name=name,info=info}
                    end
                end) end
            end
        end
    end
    local station=M.station_session
    local matching,wrong,wrong_tag=false,false,nil
    local focus_ok,focused_loot=pcall(loot_root_from_focus,pc)
    if not focus_ok then focused_loot=nil end
    local candidates=M.candidates
    local owners={}
    if focused_loot then
        -- The focus stack sees the new screen immediately, even when the global
        -- widget cache still contains only a previous corpse or a closed paper map.
        local shown,new=pcall(function()return focused_loot:get_full_name():lower()end)
        if shown then
            candidates={{widget=focused_loot,name=new,info={'loot',5}}}
            for _,row in ipairs(M.candidates) do
                if row.widget~=focused_loot then candidates[#candidates+1]=row end
            end
        end
    end
    M.loot_proof=nil
    local rejected_loot
    for _,candidate in ipairs(candidates) do
        local ok,shown=pcall(function()
            if not M.visible(candidate.widget,pc,frontend) then return false end
            local proven,source,loot_rank=proven_root(candidate.widget,pc,candidate.info[1],focused_loot)
            if proven==nil then
                if candidate.info[1]=='loot' and not rejected_loot then rejected_loot=candidate.widget end
                return false
            end
            if candidate.info[1]=='crafting' then
                local root=candidate.widget
                if not proven then
                    local focused,has_focus=pcall(function() return root:GetOwningPlayer()==pc and
                        (root:HasUserFocus(pc) or root:HasUserFocusedDescendants(pc)) end)
                    proven=focused and has_focus
                end
                if station then
                    local read,actual,tag,key,reused=pcall(inspect_recipe_widget,root,station)
                    if read and actual and actual~=station.kind then
                        wrong=true;wrong_tag=tag
                        return false
                    end
                    -- Nested CommonUI pages can own the current station without
                    -- exposing a UPanelWidget parent. Require live Slate geometry
                    -- as well as the correct station and local player in that case.
                    if not proven and read and actual==station.kind then
                        local ok,laid_out=pcall(function()
                            if root:GetOwningPlayer()~=pc or not root:IsActivated() then return false end
                            local slate=uevr.api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
                            local size=slate:GetLocalSize(root.W_CraftingMenu:GetCachedGeometry())
                            return size.X>1 and size.Y>1
                        end)
                        proven=ok and laid_out
                    end
                    if proven and read and actual==station.kind then
                        -- A reused widget can still show its previous selection
                        -- after the game's recipe array has already changed.
                        if not station.selection_checked or reused then
                            local checked=pcall(repair_recipe_selection,root,station)
                            station.selection_checked=checked
                            if checked then
                                read,actual,tag,key,reused=pcall(inspect_recipe_widget,root,station)
                            end
                        end
                        if reused then wrong=true;wrong_tag=tag;return false end
                        matching=read;station.observed_tag=tag;station.recipe_key=key
                    end
                end
                if not proven then return false end
            end
            local widget,info,mounted,child,save,pause=top_screen(candidate.widget,candidate.info,pc,proven)
            if not widget then return false end
            if mounted and (candidate.name or ''):match('^w_managementui_main_c%s') then
                local previous=owners[widget]
                owners[widget]=(previous==nil or previous==candidate.widget) and candidate.widget or false
            end
            local rank=info[2]+(mounted and 16 or 0)+(child and 0.5 or 0)+(loot_rank or 0)*.05
            local lute_editor=mounted and info[1]=='quickslot' and M.lute_picker_owned and M.lute_picker_owned(widget)
            if lute_editor then rank=rank+1 end
            if mounted and management[info[1]] then
                local read,focused=pcall(function()return widget:HasUserFocus(pc) or widget:HasUserFocusedDescendants(pc)end)
                if read and focused then rank=rank+.25 end
            end
            if rank>priority or rank==priority and widget==previous_widget then
                priority=rank;M.widget_kind=info[1];M.widget=widget;M.widget_mounted=mounted
                M.lute_picker_page=lute_editor and widget or nil
                M.stack_save=save;M.stack_pause=pause
                M.loot_proof=source
            end
            names[#names+1]=candidate.name;return true
        end)
        if ok and shown then result=true end
    end
    M.prior_loot=M.widget_kind=='loot' and M.widget or nil
    M.management_owner=owners[M.widget] or nil
    if M.management_owner and M.widget_kind=='inventory' then
        local ok,shown=pcall(function()
            local popup=M.widget.Stack_GeneralPopup:GetActiveWidget()
            return popup and popup:IsVisible()
        end)
        if ok and shown then M.management_owner=nil end
    end
    if M.prior_loot or not rejected_loot then M.loot_fast_probe=nil
    elseif not M.loot_fast_probe and M.loot_context then
        local ok,opening=pcall(M.loot_context)
        if ok and opening then
            -- One immediate retry while the native list is initialising. The
            -- regular 0.2-second scan handles longer asset or layout delays.
            M.loot_fast_probe=true;M.scan_time=.21
        end
    elseif M.loot_fast_probe then
        local ok,opening=pcall(M.loot_context)
        if not ok or not opening then M.loot_fast_probe=nil end
    end
    if M.widget_kind=='loot' or rejected_loot then
        local accepted=M.widget_kind=='loot'
        local page=accepted and M.widget or rejected_loot
        local signature=tostring(page)..'|'..tostring(M.loot_proof)
        if signature~=M.loot_discovery_signature then
            M.loot_discovery_signature=signature
            pcall(function()
                local row={accepted=accepted,proof=M.loot_proof or 'no_live_owner',page=page:get_full_name()}
                pcall(function() row.source_items=page.TileView_Items:GetNumItems() end)
                pcall(function() row.hud_focus=pc.MyHUD:GetFocusWidget():get_full_name() end)
                json.dump_file('gothic_vr_loot_discovery.json',row,0)
            end)
        end
    else M.loot_discovery_signature=nil end
    if station then
        station.screen_scans=(station.screen_scans or 0)+1
        station.wrong=wrong and not matching
        station.observed=matching and 'ready' or (wrong and 'stale' or 'missing')
        if station.wrong then station.observed_tag=wrong_tag end
        M.station_wrong=station.wrong
        if station.refresh_sent and matching then station_report(station,'ready') end
    end
    -- One scan during a widget transition must not cancel an explicit X-open.
    M.missing_scans=result and 0 or (M.missing_scans or 0)+1
    if M.widget_seen and not result and M.missing_scans>=3 then M.requested=false;M.widget_seen=false end
    if result then M.widget_seen=true end
    if result and (M.widget_kind=='pause' or M.widget_kind=='saves' or M.widget_kind=='modal') then
        M.requested=false
        if M.widget_kind=='modal' and M.stack_save then M.save_stack=true end
    end
    M.trading=M.widget_kind=='trade'
    M.widgets=names;return result
end
function M.input(g,enabled,dialogue,station)
    local a=math.floor(g.wButtons/4096)%2==1
    local x=math.floor(g.wButtons/8192)%2==1
    local craft=not not (enabled and not dialogue and not M.overlay and
        (station or M.blocking and M.menu_kind=='crafting'))
    if craft~=(M.craft_input or false) then
        -- Finish the physical press with its original owner. Gothic receives a
        -- continuous A only when it was freshly pressed in this screen.
        M.craft_hold_a=a and M.raw_a~=false
        M.craft_hold_x=x and M.x_down~=false
        M.craft_input=craft;M.inventory_press=nil
    end
    M.raw_a=a
    if craft and x and not M.craft_hold_x then
        M.craft_hold_a=a
        if M.station_session then M.station_session.screen_exiting=true end
    end
    if craft and a and M.station_wrong then M.craft_hold_a=true end
    if not a then M.craft_hold_a=false
    elseif enabled and M.craft_hold_a then g.wButtons=g.wButtons-4096 end
    if not x then M.craft_hold_x=false
    elseif enabled and M.craft_hold_x then g.wButtons=g.wButtons-8192 end
    if math.floor(g.wButtons/16384)%2==0 then M.back_down=false;M.back_native_owner=nil end
    local stack=pause_gamepad(M.menu_kind)
    local accept=a or x
    if enabled and stack and accept and not M.accept_down then M.next_stack_scans=2;M.scan_time=1 end
    M.accept_down=accept
    if not x then M.inventory_press=nil end
    local kind=M.menu_kind or (M.widget_menu and M.widget_mounted and M.widget_kind)
    local close_management=management[kind] and kind~='quickslot' and not (M.player_inventory and M.player_inventory.quantity==M.widget and M.widget)
    if x and not M.x_down and enabled and not M.overlay and kind=='quickslot' and
        M.lute_picker_page and M.lute_picker_page==M.widget then
        M.inventory_press='consumed';M.assign_cancel=true
    end
    if enabled and not dialogue and not craft and x and not M.craft_hold_x and not M.x_down and (not kind or close_management) then
        M.assign_cancel=true
        M.requested=not (M.requested or close_management)
        M.inventory_press=M.requested and 'open' or 'back'
        if not M.requested then
            M.close_grace=M.widget_mounted and 0 or .5
            M.inventory_transition=nil;M.inventory_gap=0;M.open_wait=nil
            if close_management and M.management_owner and M.widget_mounted then
                M.management_close=M.management_close or {owner=M.management_owner,page=M.widget,pc=M.scan_pc}
                M.inventory_press='consumed'
            end
            M.scan_time=1;M.next_stack_scans=2
        else
            M.close_grace=0;M.open_wait=1.5;M.candidates=nil;M.scan_time=1
            M.menu_kind='inventory';M.blocking=true;M.active=M.enabled
        end
    end
    M.x_down=x
    if x and enabled and not dialogue and M.inventory_press then
        -- View is bound to *both* ManagementMenuOpen and ManagementMenuClose.
        -- A close uses the native menu Back action, which cannot reopen inventory.
        -- Stop emitting View once the new panel has taken ownership of this press.
        if M.inventory_press=='open' and M.widget_menu and M.widget_kind=='inventory' then
            M.inventory_press='consumed'
        elseif M.inventory_press=='back' and not M.widget_menu and not close_management then
            M.inventory_press='consumed'
        end
        if M.inventory_press~='back' then
            g.wButtons=g.wButtons-8192
            if M.inventory_press=='open' and math.floor(g.wButtons/32)%2==0 then g.wButtons=g.wButtons+32 end
        end
    end
end
-- The cooked management screen's Close button dispatches CloseWidget on the
-- parent. Calling it on the game tick keeps teardown with Gothic's HUD.
function M.close_management_tick(pc,now)
    local request=M.management_close
    if not request then return end
    local function report(result,err)
        pcall(json.dump_file,'gothic_vr_inventory_close.json',{result=result,error=err,
            elapsed=request.at and now-request.at or 0,widget=M.widget_kind,mounted=M.widget_mounted},0)
    end
    if pc~=request.pc or not M.hmd or not M.runtime or M.overlay then
        M.management_close=nil;report('context_changed');return
    end
    if not M.widget_menu or M.management_owner~=request.owner or M.widget~=request.page then
        M.management_close=nil;M.inventory_transition=nil;M.inventory_gap=0
        local ok,attached=pcall(proven_root,request.owner,pc,'inventory')
        report(request.at and ok and not attached and 'page_left' or 'page_changed');return
    end
    if request.at then
        if now-request.at>1.5 then M.management_close=nil;report('page_still_mounted') end
        return
    end
    local ok,sent=pcall(function()
        local owner=request.owner
        if owner:GetOwningPlayer()~=pc or not proven_root(owner,pc,'inventory') then return false end
        local page=top_screen(owner,{'inventory',1},pc,true)
        if page~=request.page then return false end
        owner:CloseWidget()
        return true
    end)
    if ok and sent then
        request.at=now;M.scan_time=1;M.next_stack_scans=2;report('close_dispatched')
    else
        M.management_close=nil;report('close_unavailable',not ok and tostring(sent) or nil)
    end
end
function M.back(g)
    local b=math.floor(g.wButtons/16384)%2==1
    if M.player_inventory and M.player_inventory.quantity_back and M.player_inventory.quantity~=M.widget then
        if b then g.wButtons=g.wButtons-16384;return true end
        M.player_inventory.quantity_back=nil
    end
    if M.player_inventory then
        local own=M.menu_kind=='inventory' and M.widget_mounted and not M.overlay and (M.close_grace or 0)<=0 and M.widget
        if M.player_inventory.buttons(g,own) then return true end
    end
    if M.menu_kind=='inventory' and M.widget and M.player_inventory and M.player_inventory.quantity==M.widget then
        if b then
            g.wButtons=g.wButtons-16384
            if math.floor(g.wButtons/8192)%2==0 then g.wButtons=g.wButtons+8192 end
            M.player_inventory.quantity_back=true
        else M.player_inventory.quantity_back=nil end
        return b
    end
    if M.player_inventory and M.player_inventory.quantity_back then
        if b then g.wButtons=g.wButtons-16384;return true end
        M.player_inventory.quantity_back=nil
    end
    if not b then M.lute_back_held=nil end
    if b and not M.back_down and not M.overlay and M.menu_kind=='quickslot' and
        M.lute_picker_page and M.lute_picker_page==M.widget then
        M.assign_cancel=true;M.lute_back_held=true
    end
    if b and M.lute_back_held then M.back_down=true;g.wButtons=g.wButtons-16384;return true end
    if M.menu_kind=='crafting' then return b end -- VR wheel reads B; physical X is already native Back
    -- FaceButton_Left is PlaceMarker on the stock map. X keeps native Back.
    if M.menu_kind=='map' then
        if b and M.back_down then g.wButtons=g.wButtons-16384 end
        M.map_b=b and not M.back_down
        return b
    end
    if M.map_b then
        if b then g.wButtons=g.wButtons-16384;return true end
        M.map_b=nil
    end
    if pause_gamepad(M.menu_kind) then return b end
    if b then
        g.wButtons=g.wButtons-16384
        -- A pickup also masks B. With no menu to close, never send Back or start a close timeout.
        if not M.menu_kind and not M.widget_menu and not M.requested then return true end
        if not M.back_down then
            M.back_down=true;M.back_owner=M.widget;M.back_kind=M.menu_kind
            M.assign_cancel=true
            M.requested=false;M.next_stack_scans=2;M.inventory_transition=nil;M.inventory_gap=0;M.open_wait=nil
            if management[M.menu_kind] and M.menu_kind~='quickslot' and M.management_owner and M.widget_mounted then
                M.management_close=M.management_close or {owner=M.management_owner,page=M.widget,pc=M.scan_pc}
                M.back_native_owner=true;M.scan_time=1
            elseif not M.loot_quantity and M.menu_kind~='modal' and M.menu_kind~='saves' and M.menu_kind~='settings' and M.menu_kind~='quickslot' then M.close_grace=.6 end
        end
        if not M.back_native_owner and M.back_owner==M.widget and (M.back_kind==M.menu_kind or (M.close_grace or 0)>0) and
            math.floor(g.wButtons/8192)%2==0 then g.wButtons=g.wButtons+8192 end
    else M.back_down=false;M.back_native_owner=nil end
    return b
end
function M.slot_input(g)
    if not (M.enabled and M.active and (inventory_mouse(M.menu_kind) or M.widget_menu and inventory_mouse(M.widget_kind))) or M.overlay or
        (M.close_grace or 0)>0 then
        M.slot_armed=false;M.slot_held=false;M.slot_clicked=false;return
    end
    local trigger=g.bLeftTrigger or 0
    if trigger<45 then M.slot_armed=true;M.slot_held=false
    elseif trigger>90 and M.slot_armed then
        M.slot_armed=false
        if M.over_panel and (M.menu_kind=='inventory' or M.widget_kind=='inventory') then
            -- Restore the physical OpenQuickSlot press/release used by 282–284.
            -- The game owns the item selection, bar and destination slot.
            M.slot_held=true;M.candidates=nil;M.scan_time=1;M.next_stack_scans=2
        end
    end
end
function M.fail(reason)
    local why=tostring(reason)
    if M.last_error==why and not M.active and not M.blocking then return end
    M.blocking=false;M.menu_kind=nil
    if M.cursor_pc and UEVR_UObjectHook and not UEVR_UObjectHook.exists(M.cursor_pc) then M.cursor_pc=nil end
    M.stop()
    if M.last_error~=why then
        M.last_error=why
        json.dump_file('gothic_vr_mouse_error.json',{version=M.version,error=why,stage=M.stage,ui_context=M.mode,requested=M.requested},0)
    end
end
function M.stop(keep_panel,inventory_handoff)
    if M.player_inventory then M.player_inventory.close() end
    if M.inventory_assignment then pcall(M.inventory_assignment,nil,inventory_handoff) end
    M.inventory_input_pc=nil;M.inventory_input_kind=nil;M.inventory_input_page=nil
    M.input_mode_retry=nil;M.native_assign_requested=nil
    if M.inventory_overlay_cursor then
        pcall(function() vr.set_mod_value('FrameworkConfig_AlwaysShowCursor',M.inventory_overlay_cursor) end)
        M.inventory_overlay_cursor=nil
    end
    M.nav_pointer=nil;M.last_u=nil;M.last_v=nil;M.over_panel=false
    M.nav_accept=false;M.cursor_u=nil;M.cursor_v=nil
    M.slot_armed=false;M.slot_held=false;M.slot_clicked=false;M.slot_was_open=false
    M.inventory_transition=nil;M.inventory_gap=0
    M.mouse_status_at=nil;M.bridge_foreground=nil
    if M.placement and not keep_panel then M.placement.close() end
    M.active=false;M.trigger=0;M.armed=false;M.sequence=M.sequence+1
    M.scroll_y=0;M.scroll_dir=0;M.scroll_timer=0
    if M.hide and not M.frontend then pcall(M.hide) end
    if M.cursor_pc then pcall(function() M.cursor_pc.bShowMouseCursor=false end);M.cursor_pc=nil end
    json.dump_file('gothic_vr_mouse.json',{active=false,seq=M.sequence},0)
end
function M.check_mouse_helper(now)
    if not M.mouse_status_at or now>=M.mouse_status_at then
        M.mouse_status_at=now+1
        local ok,status=pcall(function() return json.load_file('gothic_vr_mouse_bridge_status.json') end)
        local wall=os.time and os.time()
        M.desktop_mouse=ok and type(status)=='table' and type(status.time)=='number' and wall and
            wall-status.time>=-1 and wall-status.time<5
        M.bridge_foreground=nil
        if M.desktop_mouse and type(status.foreground_game)=='boolean' then
            M.bridge_foreground=status.foreground_game
            if not M.bridge_foreground and M.active then M.mouse_status_at=now+.25 end
        end
        if M.desktop_mouse then
            M.mouse_started=true;M.mouse_missing_since=nil;M.mouse_retry_at=nil;M.mouse_attempts=0
        elseif wall then
            -- The standard launcher may already be starting the worker. Its
            -- heartbeat is written immediately on startup, then every two seconds.
            M.mouse_missing_since=M.mouse_missing_since or now
            if now-M.mouse_missing_since>=2 and now>=(M.mouse_retry_at or 0) then
                M.mouse_attempts=(M.mouse_attempts or 0)+1
                M.mouse_retry_at=now+math.min(120,30*M.mouse_attempts)
                M.mouse_started=true
                local token=string.format('%d-%d-%d',wall,math.floor(now*1000),M.mouse_attempts)
                pcall(function() uevr.api:dispatch_custom_event('GothicVR.RestartMenuCursor',token) end)
            end
        end
    end
    return M.desktop_mouse
end
function M.report(enabled,dialogue,reason,packet)
    local kind=M.blocking and M.menu_kind
    local source=pad_only(kind) and 'gamepad' or kind and 'hand'
    if (kind or M.last_menu) and (kind~=M.last_menu or source~=M.last_source) then
        M.menu_history=M.menu_history or {}
        if #M.menu_history>=16 then table.remove(M.menu_history,1) end
        table.insert(M.menu_history,{menu=kind or 'closed',input=source or 'none',seq=M.sequence,
            widget=M.widget_kind,mounted=M.widget_mounted,context=M.mode,runtime=M.runtime,
            hmd=M.hmd,close_grace=M.close_grace})
        M.last_menu,M.last_source=kind,source
        pcall(json.dump_file,'gothic_vr_menu_transitions.json',{version=M.version,events=M.menu_history},0)
    end
    M.report_elapsed=(M.report_elapsed or 0)+(M.frame_dt or .02)
    if M.report_elapsed<1 and M.report_reason==reason and M.report_mode==M.mode then return end
    M.report_elapsed=0;M.report_reason=reason;M.report_mode=M.mode
    pcall(json.dump_file,'gothic_vr_mouse_state.json',{version=M.version,reason=reason,stage=M.stage,
        enabled=enabled,dialogue=dialogue,requested=M.requested,active=M.active,widgets=M.widgets,
        menu_kind=M.menu_kind,ui_context=M.mode,stick=M.nav_direction,blocking=M.blocking,
        scan_error=M.scan_error,close_grace=M.close_grace,seq=M.sequence,trigger=M.trigger,
        death_stage=M.mode=='death' and (M.widget_menu and 'page_visible' or
            M.death_discovery and os.clock()<M.death_discovery.scan_at and 'before_native_menu' or 'waiting_for_page') or nil,
        input_age=M.input_age,dt=M.frame_dt,projection=packet,runtime=M.runtime,hmd=M.hmd,overlay=M.overlay},0)
end
-- W_SavedGamesPage returns W_NewSaveSlot as its desired focus even in Load
-- mode, where that button is collapsed. Its real rows use the game's
-- DiscreteItemViewWidget; changing its index runs the stock selection delegate.
function M.update_save_list(page,pc,now)
    if not page then M.save_navigation=nil;return end
    local nav=M.save_navigation
    if not nav or nav.page~=page or nav.pc~=pc then
        M.save_navigation=nil
        if not page.TileView_Saves or not page.TileView_Saves:IsVisible() then return end
        M.save_navigation={page=page,pc=pc,held=0,gate=M.hold_right}
        return
    end
    if (M.input_age or 0)>.30 then nav.held=0;nav.step=nil;nav.gate=true end
    local delta=nav.step
    if delta then nav.due=now+.34;nav.step=nil
    elseif nav.held~=0 and nav.due and now>=nav.due then delta=nav.held;nav.due=now+.13
    else return end
    if UEVR_UObjectHook and not UEVR_UObjectHook.exists(page) then return end
    if page:GetOwningPlayer()~=pc or not page:IsVisible() then return end
    local modal=page.Stack_Modal
    if modal and modal:GetActiveWidget() then return end
    local stack=page.Stack_Parent
    if stack and stack:GetActiveWidget()~=page then return end
    local view=page.TileView_Saves
    if not view or not view:IsVisible() then M.save_navigation=nil;return end
    local count=view:GetNumItems()
    if count<=0 then return end
    local current=view:GetCurrentIndex()
    local new_slot=page.W_NewSaveSlot
    if new_slot and new_slot:IsVisible() then
        if new_slot:HasUserFocus(pc) or new_slot:HasUserFocusedDescendants(pc) then
            if delta<0 then return end
            current=-1
        elseif current==0 and delta<0 then
            new_slot:SetUserFocus(pc)
            return
        end
    end
    local index=math.max(0,math.min(count-1,current+delta))
    if current~=index then view:SetCurrentIndex(index) end
    -- Preserve A/Back routing through CommonUI, including overwrite prompts.
    local focus=view.TileView_Grid or view
    if not focus:HasUserFocus(pc) and not focus:HasUserFocusedDescendants(pc) then focus:SetUserFocus(pc) end
    local columns=math.max(1,view:GetNumColumns())
    local row=math.floor(index/columns)
    local offset=view:GetCurrentScrollOffset()
    local height=math.max(1,view:GetViewHeight())
    if row<offset then view:SetScrollOffset(row)
    elseif row>=offset+height then view:SetScrollOffset(row-height+1) end
end
function M.update(dt,enabled,dialogue,controller_only,frontend_pc,restricted_mode)
    -- Inventory can pause world time. UI timing must still advance then.
    if M.placement and M.placement.owned and (not enabled or controller_only or dialogue) then M.placement.release_heading() end
    local frontend=frontend_pc~=nil
    local mode=frontend and (restricted_mode or 'frontend') or 'game'
    local pc=frontend_pc or uevr.api:get_player_controller(0)
    if M.death_discovery and (mode~='death' or M.death_discovery.pc~=pc) then M.death_discovery=nil end
    if M.scan_pc~=pc or M.mode~=mode then
        if M.death_result then death_result('context_changed',mode) end
        if M.placement and M.placement.clear_surface then M.placement.clear_surface(false) end
        if M.scan_pc then
            -- The old controller/rig may already belong to an unloading world.
            M.cursor_pc=nil;M.requested=false;M.widget_seen=false;M.context_menu=false
            if M.active then M.frontend=true;M.stop() end
        end
        M.scan_pc=pc;M.frontend=frontend;M.mode=mode;M.candidates=nil;M.screen=nil;M.screen_pc=nil
        M.widget_menu=false;M.widget=nil;M.blocking=false;M.menu_kind=nil;M.scan_time=.51
        M.save_stack=false;M.pause_stack=false;M.stack_pause=false;M.pad_page=nil;M.pad_input_page=nil;M.pad_input_kind=nil
        M.click_kind=nil;M.inventory_root=nil;M.loot_quantity=false;M.trade_owner=nil;M.trade_trigger=nil;M.trade_press=nil
        M.gameover_page=nil;M.gameover_press=nil;M.death_check=nil;M.gameover_labels=nil
        M.inventory_transition=nil;M.inventory_gap=0
    end
    local now=os.clock();local real_dt=M.clock and now-M.clock or 1/90;M.clock=now
    dt=math.min(.1,math.max(1/240,real_dt,dt or 0))
    M.close_grace=math.max(0,(M.close_grace or 0)-dt)
    M.elapsed=M.elapsed+dt
    -- Move the visible line and the system cursor from one UI sample.
    if M.elapsed<1/45 then return end
    local elapsed=M.elapsed
    M.frame_dt=elapsed;M.input_age=(M.input_age or 0)+elapsed
    M.elapsed=0
    M.stage='player_controller'
    local was_inventory=M.active and M.menu_kind=='inventory'
    M.scan_time=(M.scan_time or 0)+(elapsed or .03)
    M.runtime=vr.is_runtime_ready();M.hmd=vr.is_hmd_active();M.overlay=uevr.params.functions.is_drawing_ui()
    if M.scan_time>(frontend and .4 or .2) and (not M.death_discovery or now>=M.death_discovery.scan_at) and
        (not frontend or enabled and M.runtime and M.hmd and not M.overlay) then
        -- X may be sampled before Gothic constructs the inventory. The normal
        -- two-second widget cache outlives the 1.5-second open request.
        if not frontend and M.requested and M.open_wait and now>=(M.open_rescan_at or 0) then
            M.candidates=nil;M.open_rescan_at=now+.45
        elseif not M.open_wait then M.open_rescan_at=nil end
        if not frontend and (M.next_stack_scans or 0)>0 then
            M.candidates=nil;M.next_stack_scans=M.next_stack_scans-1
        end
        local death_trace=mode=='death' and M.death_discovery and M.death_discovery.trace
        if death_trace then death_trace('first_widget_scan_started') end
        local closing_loot=M.close_grace>0 and M.back_kind=='loot' and M.widget_kind=='loot'
        M.scan_time=0;local ok,result=pcall(M.scan,pc,frontend and mode)
        -- Back's timeout is only a fallback once the loot panel has actually gone.
        if closing_loot and ok and not result then M.close_grace=0 end
        if death_trace then death_trace(ok and 'widget_scan_returned' or 'widget_scan_error') end
        M.scan_error=not ok and tostring(result) or nil
        M.widget_menu=ok and result
        if not ok then
            M.widget=nil;M.widget_kind=nil;M.widget_mounted=false;M.management_owner=nil
        end
    end
    M.stage='menu_detection'
    M.close_management_tick(pc,now)
    if M.widget_menu then
        M.open_wait=nil;M.requested=false
        if management[M.widget_kind] and M.close_grace==0 and not M.management_close then
            M.inventory_transition=M.widget_kind;M.inventory_gap=.55
        else M.inventory_transition=nil;M.inventory_gap=0 end
    elseif M.open_wait then
        M.open_wait=M.open_wait-elapsed
        if M.open_wait<=0 then M.open_wait=nil;M.requested=false end
    elseif M.inventory_transition then
        M.inventory_gap=M.inventory_gap-elapsed
        if M.inventory_gap<=0 then M.inventory_transition=nil end
    end
    M.menu_kind=M.widget_menu and M.widget_kind or (not frontend and (M.inventory_transition or
        (M.requested and M.open_wait and 'inventory') or (M.context_menu and 'crafting'))) or nil
    M.blocking=not not (enabled and (not dialogue or M.trading or M.widget_menu and M.widget_mounted) and
        M.runtime and M.hmd and pc and M.menu_kind and M.close_grace==0)
    if not M.blocking then M.menu_kind=nil;M.nav_pointer=nil;M.nav_accept=false end
    if M.menu_kind=='saves' then M.save_stack=true
    elseif M.menu_kind~='modal' then M.save_stack=false end
    if M.menu_kind=='pause' or M.widget_menu and M.stack_pause then M.pause_stack=true
    elseif M.menu_kind~='saves' and M.menu_kind~='settings' and M.menu_kind~='difficulty' and M.menu_kind~='modal' then M.pause_stack=false end
    if M.menu_kind~='trade' then M.trade_owner=nil;M.trade_trigger=nil;M.trade_press=nil end
    local pad=pad_only(M.menu_kind)
    local click_kind=pad and 'gamepad' or M.menu_kind and 'right'
    local changed=click_kind~=M.click_kind
    if changed then
        M.click_kind=click_kind;M.trigger=255;M.armed=false
        M.cursor_u=nil;M.cursor_v=nil
    end
    local place=M.blocking and not M.overlay
    M.lockpick_tick(pc,now,place)
    local active=M.enabled and place and hand_route(M.menu_kind)
    local was_active=M.active
    M.active=not not active
    if not active and (was_active or changed and pad) then
        -- CommonUI can detach the source inventory one scan before attaching
        -- its quickslot editor. Release all inputs even in that gap.
        local inventory_handoff=was_inventory and not M.menu_kind and enabled and M.enabled and not frontend and
            not dialogue and M.runtime and M.hmd and not M.overlay and M.close_grace==0 and
            not M.assign_cancel and M.bridge_foreground~=false
        M.stop(place,inventory_handoff and {controller=pc,at=now,stale=M.input_age>.30} or nil)
    end
    M.loot_quantity=false
    if place and M.menu_kind=='loot' and M.widget then
        local ok,shown=pcall(function()
            local w=M.widget.W_QuantitySelector
            if not w or not M.visible(w,pc) then return false end
            return w:HasUserFocus(pc) or w:HasUserFocusedDescendants(pc) or
                (M.widget.SizeBox_ToDisable and not M.widget.SizeBox_ToDisable:GetIsEnabled())
        end)
        M.loot_quantity=ok and shown==true
    end
    if pad and place then
        pcall(function() if pc.bShowMouseCursor then pc.bShowMouseCursor=false end end)
        if M.pad_page~=M.widget then
            M.pad_page=M.widget
            pcall(function()
                if M.widget:HasUserFocusedDescendants(pc) or (M.menu_kind~='loot' and M.widget:HasUserFocus(pc)) then return end
                local target=M.widget:GetDesiredFocusTarget()
                if not target and M.menu_kind=='loot' then target=M.widget.TileView_Items.TileView_Grid end
                if target and target:IsVisible() then target:SetUserFocus(pc) end
            end)
        end
    else
        M.pad_page=nil;M.pad_input_page=nil;M.pad_input_kind=nil
    end
    if place and M.menu_kind=='saves' or M.save_navigation then
        pcall(M.update_save_list,place and M.menu_kind=='saves' and M.widget or nil,pc,now)
    end
    if frontend and (mode=='death' or M.death_check or (M.screen and M.screen.class=='w_gameovermenu_c')) then
        local ok,clicked=pcall(death_controls,pc,now,place)
        if ok and clicked then return end
    end
    local frame
    if place then
        if M.placement then frame=M.placement.panel(M.menu_kind,controller_only)
        else vr.set_mod_value('UI_FollowView','false') end
    elseif M.placement then M.placement.close() end
    if M.player_inventory then
        local ok,err=pcall(M.player_inventory.tick,M,pc,now)
        if not ok and err~=M.inventory_hint_error then
            M.inventory_hint_error=err
            pcall(json.dump_file,'gothic_vr_inventory_hint_error.json',{error=tostring(err)},0)
        end
    end
    if place and M.placement and M.placement.show_surface then
        M.placement.show_surface(M.widget_kind,M.widget,pc,M.widget_mounted,now)
    end
    local inventory=place and M.widget_kind=='inventory' and M.widget_mounted and M.widget or nil
    if inventory~=M.inventory_root then
        M.inventory_root=inventory
        if inventory then pcall(function() inventory:InvalidateLayoutAndVolatility();inventory:ForceLayoutPrepass() end) end
    end
    if enabled and M.enabled and pc and M.runtime and M.hmd and not M.overlay and not frontend and
        (active or not M.mouse_started) then M.check_mouse_helper(now) end
    if not active then M.report(enabled,dialogue,'inactive');return end
    M.nav_pointer=nil;M.nav_accept=false
    if M.trade_press and M.menu_kind=='trade' then
        M.trade_press=nil;M.armed=true;M.trigger=M.trade_trigger
    elseif not was_active then M.armed=false;M.trigger=255 end
    if M.input_age>.30 then M.armed=false
    elseif M.trigger<45 then M.armed=true end
    M.sequence=M.sequence+1
    local out={active=false,seq=M.sequence,version=M.version,menu=M.active}
    if hand_route(M.menu_kind) and not frontend then
        -- Inventory and its child editor use the same Slate input mode. Reapplying
        -- GameAndUI with a nil focus target on each click drops native row focus.
        if M.widget_menu and M.inventory_input_pc~=pc and now>=(M.input_mode_retry or 0) then
            local ok=pcall(function()
                local lib=uevr.api:find_uobject('Class /Script/UMG.WidgetBlueprintLibrary'):get_class_default_object()
                lib:SetInputMode_GameAndUIEx(pc,nil,0,false,false)
            end)
            if ok then
                M.inventory_input_pc=pc;M.inventory_input_kind=M.widget_kind;M.inventory_input_page=M.widget
                M.input_mode_retry=nil
            else M.input_mode_retry=now+.4 end
            M.inventory_mode_set=ok
            M.inventory_overlay_cursor=M.inventory_overlay_cursor or tostring(M.setting('FrameworkConfig_AlwaysShowCursor','false'))
            pcall(function() vr.set_mod_value('FrameworkConfig_AlwaysShowCursor','true') end)
        end
    elseif M.inventory_input_pc then
        M.inventory_input_pc=nil;M.inventory_input_kind=nil
        if M.inventory_overlay_cursor then
            pcall(function() vr.set_mod_value('FrameworkConfig_AlwaysShowCursor',M.inventory_overlay_cursor) end)
            M.inventory_overlay_cursor=nil
        end
    end
    if not inventory_mouse(M.menu_kind) or M.input_age>.30 then M.slot_held=false end
    if M.slot_held then out.assign=true end
    if active then
        M.stage='controller_pose'
        local p,d,line
        if M.scene_ray and not controller_only and not frontend then
            -- X-open and the inventory/editor handoff can precede Slate.
            -- There is no clickable surface in that interval.
            if M.widget_menu and M.widget_mounted then p,d,line=M.scene_ray(pc) end
        else p,d=M.controller_ray(vr) end
        M.stage='panel_follow_setting'
        local origin,rotation
        if frame then origin=frame.origin;rotation=frame.q
        else
            origin,rotation=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
            M.stage='panel_standing_origin';vr.get_standing_origin(origin)
            M.stage='panel_rotation_offset';vr.get_rotation_offset(rotation)
            M.stage='panel_rotation_inverse';rotation=inverse(rotation)
        end
        M.stage='panel_projection'
        assert(number('UI_OverlayType',0)==0,'Для луча меню нужен UI Overlay Type: Quad')
        local distance=frame and frame.d or number('UI_Distance',2)
        local x=frame and frame.x or number('UI_X_Offset',0)
        local y=frame and frame.y or number('UI_Y_Offset',0)
        local width,height=vr.get_ui_width(),math.max(1,vr.get_ui_height())
        local size=frame and frame.size or number('UI_Size',2)
        local u,v,t
        if p then
            u,v,t=M.project(p,d,origin,rotation,distance,size,width/height,x,y)
        else
            M.armed=false
            -- The stock editor can detach the source page while LT is held.
            -- Preserve that binding edge, but never send a click into the gap.
            if not (M.inventory_transition and not M.widget_menu and M.input_age<=.30) then
                M.slot_held=false;out.assign=nil
            end
        end
        M.over_panel=u~=nil
        if u and M.pointer_wanted(u,v) then
            M.cursor_pc=pc
            pcall(function() if not pc.bShowMouseCursor then pc.bShowMouseCursor=true end end)
            local tolerance=M.armed and M.trigger>90 and 4 or 2
            if M.cursor_u and math.abs(u-M.cursor_u)*width<=tolerance and math.abs(v-M.cursor_v)*height<=tolerance then
                if line then
                    line.snap=M.rotate(rotation,{x=(M.cursor_u-u)*size*width/height,y=(v-M.cursor_v)*size,z=0})
                end
                u,v=M.cursor_u,M.cursor_v
            else
                M.cursor_u,M.cursor_v=u,v
            end
            out.active=true;out.u=u;out.v=v;out.down=M.armed and M.trigger>90 or false
            local scrolling=M.input_age<.2 and (M.menu_kind=='inventory' or M.menu_kind=='trade')
            local delta=M.scroll_step(scrolling and M.scroll_y or 0,elapsed)
            if delta~=0 then M.wheel_seq=M.wheel_seq+1;M.wheel_delta=delta end
            out.wheel_seq=M.wheel_seq;out.wheel_delta=M.wheel_delta
            -- The Windows helper already moves the OS cursor in client pixels.
            -- A second warp in VR render-target pixels breaks drags when sizes differ.
            if not M.desktop_mouse then
                local ok,viewport=pcall(function()
                    M.layout_lib=M.layout_lib or uevr.api:find_uobject('Class /Script/UMG.WidgetLayoutLibrary'):get_class_default_object()
                    return M.layout_lib:GetViewportSize(pc)
                end)
                local w,h=width,height
                if ok and viewport and viewport.X>0 and viewport.Y>0 then w,h=viewport.X,viewport.Y end
                pcall(function() pc:SetMouseLocation(math.floor(u*(w-1)+.5),math.floor(v*(h-1)+.5)) end)
            end
        else
            M.scroll_dir=0;M.scroll_timer=0;M.cursor_u=nil;M.cursor_v=nil
            if (not p or M.nav_pointer) and M.cursor_pc then
                pcall(function() pc.bShowMouseCursor=false end)
                M.cursor_pc=nil
            end
        end
        if not controller_only and not frontend and M.draw_ray then
            if line then
                local ok=pcall(M.draw_ray,line,t or 1.5)
                if not ok and M.hide then pcall(M.hide) end
            elseif M.hide then pcall(M.hide) end
        end
    end
    M.stage='write_packet'
    if M.player_inventory then M.player_inventory.pointer=M.player_inventory.owner==M.widget and out.active and out or nil end
    if M.inventory_assignment then
        local ok,err=pcall(M.inventory_assignment,M,out,elapsed)
        if not ok and M.assign_error~=tostring(err) then
            M.assign_error=tostring(err)
            pcall(json.dump_file,'gothic_vr_inventory_assignment.json',{stage='error',error=M.assign_error},0)
        end
    end
    M.native_assign_requested=out.assign==true
    json.dump_file('gothic_vr_mouse.json',out,0)
    M.report(enabled,dialogue,out.active and 'pointing' or 'ray_outside_panel',out)
end
return M
