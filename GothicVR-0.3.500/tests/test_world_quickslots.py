"""Replay Build106 flat quickslot bindings through GothicVR's full packet handler."""
from pathlib import Path

from lupa.lua54 import LuaRuntime


def replay(version):
    scripts = version / "scripts"
    source = (scripts / "gothic_vr.lua").read_text(encoding="utf-8")
    vm = LuaRuntime(unpack_returned_tuples=True)
    vm.globals().Core = vm.execute(source)
    vm.execute("uevr={params={vr={}}}; json={dump_file=function() end}")
    vm.globals().menu_pointer = vm.execute((scripts / "gothic_menu_pointer.lua").read_text(encoding="utf-8"))
    vm.execute("""
        cb={on_xinput_get_state=function(f) poll=f end}
        cfg={enabled=true}; state={hmd_active=true,melee_drawn=true,ticks=2}
        dialogue_input={}; wheel={}; walk_input={}; smooth_turn={}; pickup={l={},r={}}
        attack_trial={}; trial_packet=function() end
        function press(buttons)
            local g={wButtons=buttons,bLeftTrigger=0,bRightTrigger=0,sThumbLX=18000,sThumbLY=28000,sThumbRX=0,sThumbRY=0}
            poll(nil,0,{Gamepad=g,dwPacketNumber=12})
            return g.wButtons
        end
    """)
    a = source.index("if cb.on_xinput_get_state then")
    vm.execute(source[a:source.index("local function sample_game_keys(", a)])
    return vm


def scenario(vm):
    return vm.execute("""
        local counts={equip=0,wheel=0,holster=0}
        for _,flag in ipairs({'world','ui_blocked','interacting','native_hands','close_grace'}) do
            for _,direction in ipairs({1,2,4,8,5,10}) do
                state.ui_blocked=flag=='ui_blocked'
                state.interacting=flag=='interacting'
                state.native_hands=flag=='native_hands'
                menu_pointer.close_grace=flag=='close_grace' and .1 or 0
                press(0)
                local buttons=press(direction+256)
                if buttons%16~=0 then counts.equip=counts.equip+1 end
                if math.floor(buttons/256)%2==1 then counts.wheel=counts.wheel+1 end
                if state.weapon_toggle or state.wheel_toggle then counts.holster=counts.holster+1 end
            end
        end
        return counts.equip,counts.wheel,counts.holster
    """)


if __name__ == "__main__":
    version = Path(__file__).resolve().parents[1]
    vm = replay(version)
    assert scenario(vm) == (0, 0, 0)
    vm.execute("""
        state.interacting=false; state.ui_blocked=false; state.native_hands=nil; menu_pointer.close_grace=0
        press(0); press(256+512); assert(state.grip_l and state.grip_r)
        press(0); assert(press(128)==0 and state.weapon_toggle==3)
        state.weapon_toggle=nil; press(0); press(16384); assert(state.wheel_toggle)
        state.wheel_toggle=nil; press(0)
        menu_pointer.menu_kind='inventory'; menu_pointer.blocking=true; menu_pointer.widget_menu=true
        assert(press(256+4)==260)
        menu_pointer.blocking=false; menu_pointer.widget_menu=false; menu_pointer.menu_kind=nil
        dialogue_input.active=true; assert(press(4)%16==4); dialogue_input.active=false
        state.cinema=true; assert(press(256+8)==264); state.cinema=false
        cfg.enabled=false; assert(press(256+1)==257); cfg.enabled=true
        state.hmd_active=false; assert(press(256+2)==258)
    """)
    print("PASS: flat quickslot, holster, VR grips, B wheel, inventory, dialogue, cinematics and flat mode")
