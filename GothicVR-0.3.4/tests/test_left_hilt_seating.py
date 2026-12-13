"""Verify the first, authored grip and the support-hand offset on an occupied hilt."""
from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core = lua.execute(source)
start = source.index("function pickup.seat_hilt")
lua.execute("pickup={}\n" + source[start:source.index("function pickup.present_grip", start)])
lua.execute("""
local function v(x,y,z) return {X=x,Y=y,Z=z} end
engine_vec=v
local grip=Core.melee_finger_pose({},'l','r',{side='l'})
assert(grip==Core.left_hilt_grip)
local count=0
for name,q in pairs(grip.fingers) do
    assert(name:match('_l$') and math.abs(q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w-1)<.00001)
    count=count+1
end
assert(count==15)
assert(Core.melee_finger_pose({},'l','r',nil)==nil)
local native={side='l',palm_in_weapon={x=1,y=-2,z=-14}}
assert(Core.melee_finger_pose({support=native},'l','r',{side='l'})==native)
local d={fingers={{finger='index',segment=1,bone='i'},{finger='pinky',segment=3,bone='p'}}}
local hand={GetSocketLocation=function(_,b)return v(10,8,b=='i' and 14 or 7)end}
local mathlib={TransformLocation=function(_,_,p)return p end}
pickup.raw_palm=function()return v(12,9,10)end
local pivot=v(0,0,0)
for _,row in ipairs({{-17,-14},{-4,-8},{-10,-10}}) do
    local delta=pickup.seat_hilt(hand,d,mathlib,{},v(0,0,row[1]),{-17,3},pivot,native)
    assert(delta.X+12==1 and delta.Y+9==-2 and delta.Z+10==row[2])
end
local delta=pickup.seat_hilt(hand,d,mathlib,{},v(-.8,1,-27),{-28,24,-.8,1},pivot,grip)
assert(math.abs(12+delta.X-(grip.palm_in_weapon.x-.8))<1e-9)
assert(math.abs(9+delta.Y-(grip.palm_in_weapon.y+1))<1e-9)
assert(Core.hilt_enclosed({-17,3},v(2,-2,0),v(1,2,0)))
assert(not Core.hilt_enclosed({-17,3},v(2,-2,0),v(3,-4,0)))
""")
print("PASS: initial authored 15-joint wrap, native capture, handle ends and primary clearance")
