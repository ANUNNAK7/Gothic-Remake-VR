from pathlib import Path
from lupa import LuaRuntime

vm = LuaRuntime()
script = Path(__file__).resolve().parents[1] / 'scripts' / 'gothic_vr.lua'
vm.globals().Core = vm.execute(script.read_text(encoding='utf-8'))
vm.execute("""
-- The right hand is mirrored; both axis permutations and either sign must work.
for _,mirror in ipairs({-1,1}) do
    local s=Core.wrist_seam_shape({x=0,y=8*mirror,z=3},{x=0,y=7*mirror,z=-4})
    assert(s.x==300 and s.y==160 and s.z==420)
end
local fallback=Core.wrist_seam_shape({x=0,y=0,z=0},{x=0,y=0,z=0})
assert(fallback.x==160 and fallback.y==160 and fallback.z==160)
for _,thumb in ipairs({false,true}) do
    for _,magnitude in ipairs({.5, .75, 1}) do
        local total=0
        for segment=1,3 do
            local a=Core.contact_finger_degrees(40,0,-32*magnitude,segment,thumb)
            total=total-a
            assert(Core.contact_finger_degrees(40,0,-320,segment,thumb)==Core.contact_finger_degrees(40,0,-32,segment,thumb))
            assert(Core.contact_finger_degrees(40,.5,0,segment,thumb)==20)
            assert(Core.contact_finger_degrees(40,.5,10,segment,thumb)==20+(segment==1 and 6.5 or 10))
        end
        assert(math.abs(total-24*2.65*magnitude*4/3)<1e-8)
    end
end
""")
print('Wrist geometry and contact extension: symmetric, joint-limited, +1/3 total')
