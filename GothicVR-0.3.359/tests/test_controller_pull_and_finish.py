from pathlib import Path

from lupa.lua54 import LuaRuntime


base = Path(__file__).resolve().parents[1]
source = (base / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute("pickup={}")
vm.execute(source[source.index('function pickup.tracked_body_rotation('):source.index('function pickup.pull(')])
vm.execute("""
local function p(x,y,z) return {x=x,y=y,z=z} end
engine_vec=p
diagnostic_vec=function(x) return x end
local z=0
local a={K2_GetComponentToWorld=function() return p(1,2,z) end}
local km={TransformLocation=function(_,t,v) return p(t.x+v.x,t.y+v.y,t.z+v.z) end}
local hold={controller_point=p(2,0,3)}
sampled_base={x=0,y=0,z=0,yaw=0}; snapshot={x=10,y=0,z=0,yaw=90}
local pinned=p(4,5,6)
local pose={K2_GetComponentRotation=function() return {Yaw=170,Pitch=24,Roll=-15} end}
local r=pickup.tracked_body_rotation(pose)
assert(r.Yaw==-100 and r.Pitch==24 and r.Roll==-15)
for i=0,60 do
    z=i
    local g=pickup.tracked_body_goal(hold,a,km,pinned)
    assert(math.abs(g.x-8)<1e-6 and math.abs(g.y-3)<1e-6 and g.z==3+i)
end
assert(pickup.tracked_body_goal({},a,km,pinned)==pinned)

local c={};local n=p(1,0,0);local t={}
assert(not Core.hand_strike_rearmed(c,t,nil,n))
for i=1,30 do
    assert(not Core.hand_strike_rearmed(c,t,p(.4,0,0),n))
    assert(not Core.hand_strike_rearmed(c,t,p(-.4,0,0),n))
end
assert(not Core.hand_strike_rearmed(c,t,p(3,0,0),n))
assert(Core.hand_strike_rearmed(c,t,p(2,0,0),n))
assert(Core.hand_strike_rearmed(c,t,p(-6,0,0),n))
assert(not Core.hand_strike_rearmed(c,{},nil,n))

local down=p(0,-1,0)
for _,delta in ipairs({.04,.05,.06}) do
    local s={}
    Core.swing_step(s,3.5,delta,true,down,1.2)
    Core.swing_step(s,3.5,delta,true,down,1.2)
    Core.swing_step(s,.25,delta,true,down,1.2)
    assert(Core.finisher_ready(s,.25,'сверху вниз'))
    Core.swing_step(s,.25,delta,true,down,1.2)
    assert(not Core.finisher_ready(s,.25,'сверху вниз'))
    Core.swing_step(s,3.5,delta,true,p(0,1,0),1.2)
    assert(not Core.finisher_ready(s,3.5,'сверху вниз'))
end
""")
print("Tracked target, pawn rotation, grip motion and finisher contact grace passed")
