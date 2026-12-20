"""Exercise the same Lua height, wrist and persistence functions as the game."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

src = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text("utf8")
lua = LuaRuntime()
lua.globals().C = lua.execute(src)
lua.execute("""
local s={x=0,y=0,z=0}
for _,sign in ipairs({1,-1}) do
    local target={x=20,y=sign*30,z=10}
    local pole={x=-10,y=sign*10,z=-1}
    for _,length in ipairs({0,45,56.5,68,85,96}) do
        local ik=assert(C.reachable_arm(s,target,pole,34,32,length))
        assert(C.distance(target,ik.wrist)<.001)
        local expected=(length>=45 and length<=85) and length or 66
        assert(math.abs(ik.stretch*66-expected)<.001)
        assert(math.abs(C.distance(s,ik.elbow)+C.distance(ik.elbow,target)-expected)<.001)
    end
    target.y=sign*110
    assert(C.reachable_arm(s,target,pole,34,32,55).stretch==1.5)
end
assert(not C.context_pose('Sneak_Crouch',0,0,0,true,false,false,false,true))
for _,hz in ipairs({30,45,60,72,90,120}) do
    local delta=0
    for i=1,hz do
        local n=C.seated_drop(delta,125,66,1/hz)
        assert(n>=delta and n-delta<=150/hz+.0001)
        delta=n
    end
    assert(125-delta==66)
    for i=1,hz do delta=C.seated_drop(delta,125,nil,1/hz) end
    assert(delta==0)
end
assert(C.seated_drop(0,59,66,.016)==0 and C.seated_drop(0,200,50,5)==7.5)
wheel={perf={enabled=false}};pickup={};direct_trial={}
cfg={seated=false,height=5,other_height=-8,seat_eye=66,arm_cm_l=0,arm_cm_r=0,public_show_fps=true}
saved={version=1,height=3,public_show_fps=false}
json={dump_file=function(_,data)saved=data end,load_file=function()return saved end}
""")
lua.execute(src[src.index("pickup.settings_file="):src.index("cb.on_script_reset(function()")])
lua.execute("""
assert(not cfg.seated and cfg.height==3 and cfg.other_height==-8 and not wheel.perf.enabled)
cfg.seated=true;cfg.height=-6;cfg.other_height=3;cfg.arm_cm_l=56.7;cfg.arm_cm_r=58.8;cfg.seat_eye=65
pickup.player_settings(true)
cfg.seated=false;cfg.height=0;cfg.other_height=0;cfg.seat_eye=70;cfg.arm_cm_l=0;cfg.arm_cm_r=0
pickup.player_settings(false)
assert(cfg.seated and cfg.height==-6 and cfg.other_height==3 and cfg.arm_cm_l==56.7 and cfg.arm_cm_r==58.8 and cfg.seat_eye==65)
saved.arm_cm_l=-20;saved.arm_cm_r=90;saved.seat_eye=0;saved.other_height=400
pickup.player_settings(false)
assert(cfg.arm_cm_l==0 and cfg.arm_cm_r==0 and cfg.seat_eye==45 and cfg.other_height==200)
""")
print("PASS: IK both sides, floor reach, 30–120 Hz, migration, settings round trip and limits")
