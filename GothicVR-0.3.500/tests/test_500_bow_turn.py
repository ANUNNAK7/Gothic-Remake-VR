"""Replay the torso, tracked elbow and final sleeve solve with a moving VR origin."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]


def fixture(folder):
    source = (folder / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
    vm = LuaRuntime(unpack_returned_tuples=True)
    vm.globals().Core = vm.execute(source)

    def block(start, end):
        i = source.index(start)
        return source[i:source.index(end, i)]

    vm.execute("""
        cfg={right_arm_preview=true,right_arm_model=true,body_turn_limit=30}
        pickup={};arm_preview={};dialogue_input={}
        function live(o)return type(o)=='table'end
        function diagnostic_vec(v)return {x=v.X,y=v.Y,z=v.Z}end
        function character_mesh(p)return p end
        function Core.clip_forearm()end
        function Core.arm_markers()end
        function clear_right_arm_preview()end
        function update_right_arm_model(_,_,shoulder,s) displayed=s end
        json={dump_file=function(_,row) failure=row.error end}
        pawn={}
        function point(x,y,z,deg,base)
            local c,s=math.cos(math.rad(deg)),math.sin(math.rad(deg))
            return {X=base.x+c*x-s*y,Y=base.y+s*x+c*y,Z=base.z+z}
        end
        function setup()
            state={ticks=0,bow_active=true,bow_arrow_held=true,bow_arrow_nocked=true,bow_trigger=true}
            rig={bow_pose=true,hand_driver={wrist='l'},right_driver={wrist='r',obj={}},clone={}}
            stable_body={ready=true,body_yaw=170,last_base_yaw=170,obj={}}
            right_arm_preview={upper=32,lower=27,bones={upperarm_r='shoulder'},source=pawn}
            reads=0;failure=nil
            function rig.clone:GetSocketLocation(k)assert(k=='l');reads=reads+1;return left end
            function rig.right_driver.obj:GetSocketLocation(k)assert(k=='r');reads=reads+1;return right end
            function stable_body.obj:GetSocketLocation(k)
                assert(k=='shoulder');return point(-9,18,-22,stable_body.body_yaw,snapshot)
            end
        end
    """)
    if "function Core.tracked_bow_yaw(" in source:
        vm.execute(block("function Core.tracked_bow_yaw(", "local function update_stable_body("))
    vm.execute("function torso(base_yaw,view,origin_delta,dt) local hmd_rotation={Yaw=view}\n" +
               block("        local base_delta=stable_body.last_base_yaw", "        rotation.Pitch=0;rotation.Roll=0;rotation.Yaw=stable_body.body_yaw") + "end")
    vm.execute(block("function Core.native_pick_visual(", "local function update_arm_preview("))
    vm.execute(block("local function update_right_arm_preview(", "\nlocal function ").removeprefix("local "))
    vm.execute(block("function pickup.finish_bow_sleeve(", "function pickup.bow_visual("))
    vm.execute("""
        function run(hz,turn,frames,mode)
            setup()
            local dt=1/hz
            local old_base=170
            local gap,step,offset,drift,prev,peak_rate=0,0,0,0,nil,0
            local ref,initial_body
            for i=-hz//2,frames do
                local phase=math.max(i,0)/frames
                local heading=Core.wrap_angle(170+turn*phase)
                local base=mode=='stick' and heading or 170
                local local_yaw=heading-Core.wrap_angle(base-old_base)
                sampled_base={x=116286+i*.25,y=-105431,z=-4198,yaw=old_base}
                snapshot={x=sampled_base.x+.25,y=sampled_base.y,z=sampled_base.z,yaw=base}
                local wx,wy,wz=4,9,-7
                if mode=='fold' then wx=-9+(phase-.5)*8;wy=6;wz=-13.6 end
                right=point(wx+2,wy,wz,local_yaw,sampled_base)
                left=point(wx+2+55*math.cos(math.rad(15)),wy-55*math.sin(math.rad(15)),wz,local_yaw,sampled_base)
                state.ticks=state.ticks+1;state.grip_dt=dt
                local before=stable_body.body_yaw
                local delta=Core.wrap_angle(base-old_base)
                torso(base,mode=='hands' and 170 or heading,delta,dt)
                old_base=base
                local body=stable_body.body_yaw
                if i>0 then peak_rate=math.max(peak_rate,math.abs(Core.wrap_angle(body-before-delta))*hz) end
                if i==0 then initial_body=body end
                if i>=0 then gap=math.abs(Core.wrap_angle(turn*phase-(body-initial_body))) end
                displayed=nil;update_right_arm_preview(pawn)
                assert(not failure,failure)
                local contact=right_arm_preview.contact_pose.points[3]
                local raw=Core.rebase_point(diagnostic_vec(right),sampled_base,snapshot)
                assert(Core.distance(contact,raw)<1e-5)
                -- Late nock correction moves the rendered wrist but never changes contact input.
                right=point(wx,wy,wz,local_yaw,sampled_base)
                rig.grip_display={bow=true}
                pickup.finish_bow_sleeve(pawn)
                rig.grip_display=nil
                assert(displayed and not right_arm_preview.bow_frame)
                assert(Core.distance(contact,raw)<1e-5)
                offset=math.max(offset,Core.distance(displayed.wrist,diagnostic_vec(point(wx,wy,wz,heading,snapshot))))
                local sh=diagnostic_vec(stable_body.obj:GetSocketLocation('shoulder'))
                assert(math.abs(Core.distance(sh,displayed.elbow)-32*displayed.stretch)<1e-5)
                assert(math.abs(Core.distance(displayed.wrist,displayed.elbow)-27*displayed.stretch)<1e-5)
                local p=Core.rebase_point(displayed.elbow,{x=snapshot.x,y=snapshot.y,z=snapshot.z,yaw=heading},{x=0,y=0,z=0,yaw=0})
                if i==0 then ref=p end
                if i>0 then
                    step=math.max(step,Core.distance(prev,p))
                    drift=math.max(drift,Core.distance(ref,p))
                end
                prev=p
            end
            return gap,step,offset,drift,peak_rate,ref.x,ref.y,ref.z
        end
    """)
    return vm


if __name__ == "__main__":
    vm = fixture(root)
    for hz in (30, 45, 60, 72, 90, 120):
        for side in (-1, 1):
            for mode in ("tracked", "stick", "hands", "fold"):
                turn = side * (45 if mode == "hands" else 0 if mode == "fold" else 90)
                n = 31 if mode == "fold" else round(hz*.25)
                gap, step, error, drift, rate, x, y, z = vm.globals().run(hz, turn, n, mode)
                assert gap <= 2.001 and error < 1e-5 and rate <= 540.001, (mode, hz, gap, error, rate)
                if mode != "fold":
                    assert x < 4 and y > 18 and abs(z+7)<5, (x,y,z)
                if mode == "stick":
                    assert drift < 1e-5
                if mode == "fold":
                    assert step < 3, (hz, step)
        vm.globals().run(hz,0,10,'tracked')
        vm.globals().hz=hz
        vm.execute("""
            state.bow_arrow_held=false;state.bow_arrow_nocked=false;state.bow_trigger=false
            for t=1,math.ceil(hz*.15) do
                state.ticks=state.ticks+1;state.grip_dt=1/hz
                torso(170,170,0,1/hz)
                local prev=displayed.elbow
                update_right_arm_preview(pawn)
                assert(Core.distance(displayed.elbow,prev)<160/hz and not failure)
            end
            assert(not right_arm_preview.last_bend)
            -- One invalid sample while carrying an arrow cannot disable the next frame.
            state.bow_arrow_held=true
            local saved=right
            right=point(-9,18,-22,stable_body.body_yaw,sampled_base)
            state.ticks=state.ticks+1;update_right_arm_preview(pawn)
            assert(not state.right_arm_preview_retry and not right_arm_preview.contact_pose)
            right=saved;state.ticks=state.ticks+1;update_right_arm_preview(pawn)
            assert(right_arm_preview.contact_pose and not failure)
        """)
    vm.execute("""
        setup()
        left=point(45,0,1,0,{x=0,y=0,z=0});right=point(0,0,1,0,{x=0,y=0,z=0})
        assert(Core.tracked_bow_yaw(5,10)==55)
        assert(Core.bow_body_target(83,0,0,5)==83)
        assert(not Core.bow_body_target(0,200,0,0))
        assert(not Core.bow_body_target(0,0/0,0,0))
        for _,k in ipairs({'bow_active','bow_arrow_nocked','bow_trigger','menu_active','ui_blocked','native_hands','interacting','crossbow_active'})do
            local before=state[k];state[k]=not before
            assert(not Core.tracked_bow_yaw(0,0));state[k]=before
        end
        rig.grip_display={bow=true};assert(not Core.tracked_bow_yaw(0,0))
        rig.grip_display=nil;rig.right_driver.obj=nil;assert(not Core.tracked_bow_yaw(0,0))
        assert(reads==2)
        assert(Core.follow_body_yaw(0,30,0,.02,30)==0)
        assert(math.abs(Core.follow_body_yaw(0,90,0,.02,30)-2.4)<.001)
        assert(math.abs(Core.follow_body_yaw(0,90,0,.5,30,90)-27)<.001)
    """)
    print("PASS: bow torso and mounted sleeve, turn across +/-180, stick, hands only, folded elbow, release, recovery, gating, 30-120 Hz")
