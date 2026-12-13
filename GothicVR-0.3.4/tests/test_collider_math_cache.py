from pathlib import Path

from lupa import LuaRuntime


def replay(script):
    source = script.read_text(encoding="utf-8")
    vm = LuaRuntime(unpack_returned_tuples=True)
    vm.globals().Core = vm.execute(source)
    vm.execute("""
        cfg={enabled=true}; state={ticks=0}; wheel={}; dialogue_input={}
        rig={owned={}}; pickup={l={},r={}}
        function live(obj) return obj and not obj.dead end
        function engine_vec(x,y,z) return {x=x,y=y,z=z} end
        function diagnostic_vec(p) return p end
        finds, defaults, samples, transforms=0,0,0,{}
        local km={}
        function km:MakeRotFromXY(x,y) return x end
        function km:MakeRotFromZ(z) return z end
        function km:MakeTransform(pos,rot,scale) return {pos,rot} end
        local cls={get_class_default_object=function()
            defaults=defaults+1
            if unavailable then return nil end
            return km
        end}
        local noop=function() end
        function new_part()
            return setmetatable({
                SetCollisionEnabled=function(self,value) self.enabled=value end,
                K2_SetWorldTransform=function(self,t,_,__,jump)
                    transforms[#transforms+1]=string.format('%.3f %.3f %.3f %s',
                        t[1].x,t[1].y,t[2].x,tostring(jump))
                end
            },{__index=function(_,k) if k~='dead' then return noop end end})
        end
        uevr={api={find_uobject=function(_,name)
            if name:find('KismetMathLibrary',1,true) then finds=finds+1 end
            return cls
        end,add_component_by_class=function() return new_part() end}}
        StructObject={new=function() return {} end}
        driver={wrist='w',palm_index='i',palm_pinky='p'}
        function hand()
            local o={GetSocketLocation=function(_,b)
                samples=samples+1
                return engine_vec(state.ticks*.4+(b=='w' and 0 or 8),b=='i' and 3 or b=='p' and -3 or 0,0)
            end}
            rig.owned[o]={SetActorEnableCollision=noop}
            return o
        end
    """)
    vm.execute(source[source.index("function pickup.update_palm_box("):source.index("function pickup.forearm_guard(")])
    vm.execute(source[source.index("function pickup.segment_collider("):source.index("function pickup.other_palm(")])
    return vm.execute("""
        local hands={l=hand(),r=hand()}
        for tick=1,120 do
            state.ticks=tick
            for _,side in ipairs({'l','r'}) do
                local obj=hands[side]
                pickup.update_palm_box(side,driver,obj)
                pickup.segment_collider(pickup[side],'forearm',obj,engine_vec(tick,0,0),engine_vec(tick+4,10,0),3.8,true)
            end
        end
        local steady_finds,steady_defaults=finds,defaults
        local h=pickup.l
        local old_box,old_arm=h.palm_box,h.forearm.comp
        cfg.enabled=false
        pickup.update_palm_box('l',driver,hands.l)
        pickup.segment_collider(h,'forearm',hands.l,nil,nil,3.8,true)
        assert(old_box.enabled==0 and old_arm.enabled==0)
        cfg.enabled=true;hands.l=hand()
        unavailable=true
        assert(not pcall(pickup.update_palm_box,'l',driver,hands.l))
        assert(not pcall(pickup.segment_collider,h,'forearm',hands.l,engine_vec(1,1,1),engine_vec(8,5,4),3.8,true))
        unavailable=false
        pickup.update_palm_box('l',driver,hands.l)
        pickup.segment_collider(h,'forearm',hands.l,engine_vec(1,1,1),engine_vec(8,5,4),3.8,true)
        assert(h.palm_box~=old_box and h.forearm.comp~=old_arm)
        assert(h.palm_box.enabled==3 and h.forearm.comp.enabled==3)
        return steady_finds,steady_defaults,finds,defaults,samples,table.concat(transforms,'|')
    """)


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    after = replay(root / "scripts/gothic_vr.lua")
    assert after[:4] == (4, 4, 8, 8)
    assert after[4] == 726 and len(after[5].split("|")) == 482
    previous = root.parent / "GothicVR-0.3.347/scripts/gothic_vr.lua"
    if previous.is_file():
        before = replay(previous)
        assert before[:4] == (480, 480, 484, 484) and after[4:] == before[4:]
    print("PASS: four math lookups in 120 two-hand ticks; all transforms still submitted")
