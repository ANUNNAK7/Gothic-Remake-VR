from pathlib import Path

from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
source = (root / "scripts/gothic_vr.lua").read_bytes()
lua.globals().Core = lua.execute(source)
lua.execute("""
local function v(x,y,z) return {x=x,y=y,z=z or 0} end
local a,b,r=Core.weapon_axis(v(0,0,66),v(3,2,75))
assert(a.z==-9 and b.z==141 and r==2.5)
a,b=Core.weapon_axis(v(-25,1,3),v(42,5,2))
assert(a.x==17 and b.x==-67 and b.y==1)
assert(not Core.weapon_axis(v(0,0,0),v(2,2,2)))

-- Two perpendicular blades cross between samples and are disjoint at both ends.
local a0,b0,a1,b1=v(-20,0,8),v(20,0,8),v(-20,0,-8),v(20,0,-8)
local c0,d0,c1,d1=v(5,-25,-8),v(5,25,-8),v(5,-25,8),v(5,25,8)
local t,n,p,s=Core.blade_crossing(a0,b0,a1,b1,c0,d0,c1,d1,3)
assert(math.abs(t-13/32)<.003 and n.z>.99 and math.abs(s-.625)<.001)
assert(math.abs(p.x-5)<.001)
local reverse=Core.blade_crossing(c0,d0,c1,d1,a0,b0,a1,b1,3)
assert(math.abs(reverse-t)<.001)
-- The NPC blade slides 80 cm along its length while closing a 1 cm
-- lateral gap. Tangential travel must not consume the contact iterations.
for _,side in ipairs({-1,1}) do
    local edge=Core.blade_crossing(v(0,-12),v(0,12),v(0,-12),v(0,12),
        v(side*4,-90),v(side*4,5),v(side*2,-10),v(side*2,85),3)
    assert(edge and math.abs(edge-.5)<.004)
    assert(not Core.blade_crossing(v(0,-12),v(0,12),v(0,-12),v(0,12),
        v(side*4,-90),v(side*4,5),v(side*3.2,-10),v(side*3.2,85),3))
end
-- Neither global movement nor crossing the same place at different times is a hit.
assert(not Core.blade_crossing(v(0,0),v(0,20),v(30,0),v(30,20),
    v(10,0),v(10,20),v(40,0),v(40,20),3))
-- Small common gaps clear the end of a short blade.
assert(not Core.blade_crossing(a0,b0,a1,b1,v(24,-9,-8),v(24,9,-8),v(24,-9,8),v(24,9,8),3))
-- Separating from contact must let the player retract the hand.
assert(not Core.blade_crossing(a0,b0,v(-20,0,15),v(20,0,15),
    v(5,-15,6),v(5,15,6),v(5,-15,6),v(5,15,6),3))
-- The same motion at differing rates must report the same absolute instant.
for _,hz in ipairs({30,45,72,90,120}) do
    local seen
    for i=0,hz-1 do
        local z=20-40*i/hz
        local nextz=z-40/hz
        local at=Core.blade_crossing(v(-15,0,z),v(15,0,z),v(-15,0,nextz),v(15,0,nextz),
            v(0,-15,-z),v(0,15,-z),v(0,-15,-nextz),v(0,15,-nextz),3)
        if at then seen=(i+at)/hz;break end
    end
    assert(seen and math.abs(seen-37/80)<.001)
end
""")
print("PASS held weapon bounds, two moving blades, separation, near misses, crossed swings at 30-120 Hz")
