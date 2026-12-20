"""Replay held stick packets through the shipped XInput and locomotion callbacks."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

def replay(scripts):
    source = (scripts / 'gothic_vr.lua').read_text('utf-8')
    vm=LuaRuntime()
    vm.globals().Core=vm.execute(source)
    vm.globals().Core.actions=vm.execute((scripts/'gothic_action_controls.lua').read_text('utf8'))
    vm.execute('uevr={params={vr={}}};json={dump_file=function() end}')
    vm.globals().menu_pointer=vm.execute((scripts/'gothic_menu_pointer.lua').read_text('utf8'))
    vm.execute("""
    cb={on_xinput_get_state=function(fn) poll=fn end}
    vr={is_using_controllers=function()return true end}
    function live(o)return o~=nil end
    function engine_vec(x,y,z)return {x=x,y=y,z=z} end
    Core.profile_clock=function()return now end
    attack_trial={};trial_packet=function()end
    hero={CharacterMovement={bOrientRotationToMovement=true,bUseControllerDesiredRotation=false},bUseControllerRotationYaw=false,
          get_class=function() return {find_function=function()return true end} end,
          AddMovementInput=function(_,axis,amount,force)
              assert(not force and amount>0)
              moved=axis
          end}
    controller={GetControlRotation=function()return {Yaw=0} end,
                IsMoveInputIgnored=function()return state.ui_blocked==true end}
    function reset(scheme)
        now=0;rig={};stable_body={};wheel={};dialogue_input={}
        cfg={enabled=true,vr_walk=true,control_scheme=scheme,smooth_turn=true}
        state={hmd_active=true,crossbow_input={},ticks=1}
        walk_input={age=1,x=0,y=0};smooth_turn={}
        pickup.l={};pickup.r={};pickup.bow={}
        menu_pointer.hold_left=nil;menu_pointer.hold_right=nil
        menu_pointer.menu_kind=nil;menu_pointer.widget_menu=false;menu_pointer.blocking=false
        menu_pointer.close_grace=0;menu_pointer.back_down=false
        menu_pointer.loot_quantity=false;menu_pointer.last_route=nil;menu_pointer.input_serial=4294967295
        menu_pointer.save_buttons=nil;menu_pointer.save_rt=nil;menu_pointer.save_lt=nil
        update_walk(hero,controller,.01)
    end
    pickup={}
    function packet(lx,ly,rx,ry,buttons,trigger)
        local g={sThumbLX=lx,sThumbLY=ly,sThumbRX=rx or 0,sThumbRY=ry or 0,
                 wButtons=buttons or 0,bLeftTrigger=0,bRightTrigger=trigger or 0}
        local p={dwPacketNumber=1,Gamepad=g}
        poll(nil,0,p)
        moved=nil
        now=now+1/72;state.ticks=state.ticks+1
        update_walk(hero,controller,1/72)
        return g,p.dwPacketNumber
    end
    """)
    start=source.index('if cb.on_xinput_get_state then')
    vm.execute(source[start:source.index('local function sample_game_keys(',start)])
    start=source.index('local function restore_walk()')
    vm.execute(source[start:source.index('function Core.pose_swim_feet(',start)]+
               '\n_G.update_walk=update_walk;_G.camera=update_context_camera')
    return vm


if __name__ == '__main__':
    replay(Path(__file__).resolve().parents[1]/'scripts').execute("""
    local m=menu_pointer
    for scheme=1,2 do
        for _,kind in ipairs({'loot','quantity','back','pickup','chest','lock','quiver','drawing'}) do
            for _,axis in ipairs({{0,16000},{0,32000},{-25000,18000},{24000,-18000}}) do
                reset(scheme)
                local x,y=axis[1],axis[2]
                local item=kind=='loot' or kind=='quantity' or kind=='back'
                local action=kind=='pickup' or kind=='chest'
                local bow=kind=='quiver' or kind=='drawing'
                packet(x,y)
                state.bow_active=bow;state.bow_arrow_held=bow;state.bow_arrow_nocked=kind=='drawing'
                state.interacting=action;state.native_hands=action and kind or nil
                state.ui_blocked=not action and not item
                m.blocking=item;m.menu_kind=item and 'loot' or nil;m.widget_menu=item;m.loot_quantity=kind=='quantity'
                local blocked,id=packet(x,y,0,0,kind=='back' and 16384 or 0)
                assert(blocked.sThumbLX==0 and blocked.sThumbLY==0 and not moved,kind)
                if kind=='back' then assert(m.close_grace>0 and blocked.wButtons==8192) end
                if kind=='loot' then
                    local nav=packet(x,y,0,28000)
                    assert(nav.sThumbLX==0 and nav.sThumbLY==28000 and not moved)
                end
                if kind=='quantity' then
                    local nav=packet(x,y,28000,0)
                    assert(nav.sThumbLX==0 and nav.sThumbLY==0 and nav.wButtons==8)
                end
                blocked,id=packet(x,y,0,26000)
                m.blocking=false;m.menu_kind=nil;m.widget_menu=false;m.loot_quantity=false;m.close_grace=0
                state.ui_blocked=false;state.interacting=false;state.native_hands=nil
                -- Reacquire the movement component without replaying the old stick.
                moved=nil;update_walk(hero,controller,.01);assert(not moved,kind)
                local first
                for n=1,720 do
                    local g,serial=packet(x,y,0,26000,0,bow and 255 or 0)
                    assert(not m.hold_left and walk_input.x==x and walk_input.y==y,kind)
                    assert(not state.vertical_action and smooth_turn.axis==0,kind)
                    if n==1 then assert(serial~=id,kind);first=serial else assert(serial==first,kind) end
                    if scheme==1 then
                        assert(moved and moved.x*y+moved.y*x>0 and g.sThumbLX==0 and g.sThumbLY==0)
                    else
                        assert(not moved and g.sThumbLX*x+g.sThumbLY*y>0)
                    end
                    if bow then assert(state.bow_trigger and g.bRightTrigger==0) end
                end
                packet(0,0)
            end
        end
        reset(scheme)
        state.interacting=true;state.native_hands='pickup'
        local blocked=packet(0,32000,0,0,16384)
        assert(blocked.wButtons==0 and m.close_grace==0)
        state.interacting=false;state.native_hands=nil;update_walk(hero,controller,.01)
        local restored=packet(0,32000,0,0,16384)
        assert(not state.wheel_toggle and walk_input.y==32000 and restored.wButtons==0)
        packet(0,0)
        for _,kind in ipairs({'sleep','pause','lockpick','inventory','crafting','map'}) do
            reset(scheme)
            m.blocking=true;m.widget_menu=true;m.menu_kind=kind
            packet(0,32000)
            m.blocking=false;m.widget_menu=false;m.menu_kind=nil
            state.ui_blocked=true;packet(0,32000);state.ui_blocked=false
            local g=packet(0,32000)
            assert(g.sThumbLY==0 and not moved and m.hold_left,kind)
            packet(0,0);packet(0,32000);assert(walk_input.y==32000)
        end
        reset(scheme)
        state.interacting=true;state.crafting_menu=true
        camera(hero,controller,.01);assert(not state.interacting and not state.crafting_menu)
        state.furniture_pawn=hero;camera(hero,controller,.01);assert(state.interacting)
        state.furniture_pawn=nil;state.action_pawn=hero;state.hand_action='pickup'
        camera(hero,controller,.01);assert(state.interacting and not state.crafting_menu)
        state.hand_action=nil;camera(hero,controller,.01);assert(not state.interacting)
        state.ui_blocked=true;packet(0,32000);state.ui_blocked=false
        local centered=packet(0,0)
        assert(not moved and centered.sThumbLY==0 and walk_input.y==0)
        -- Changing direction while an action owns movement must not replay
        -- the pre-action direction or count as a second sprint flick.
        reset(scheme)
        packet(0,32767)
        state.ui_blocked=true
        packet(0,32767);packet(-32767,0)
        state.ui_blocked=false
        local side=packet(-32767,0)
        assert(walk_input.x==-32767 and walk_input.y==0)
        if scheme==1 then assert(moved and moved.y<0)
        else assert(side.sThumbLX<0 and side.sThumbLY==0 and not state.motion.sprint) end
        state.ui_blocked=true;packet(-32767,0);state.ui_blocked=false
        packet(-32767,0)
        if scheme==2 then assert(not state.motion.sprint) end
        -- A dialogue is different. Its navigation stick must be released.
        reset(scheme)
        dialogue_input.active=true;packet(0,30000)
        dialogue_input.active=false
        local after=packet(0,30000)
        assert(m.hold_left and not moved and after.sThumbLY==0)
        packet(0,0);packet(0,30000);assert(walk_input.y==30000)
    end
    """)
    print("PASS 398: 64 held-stick cases x 720 polls, both schemes, no stale axes or camera jumps")
