from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().pointer = vm.execute((root / 'scripts/gothic_menu_pointer.lua').read_text('utf8'))
vm.execute("""
local allocations=0
local function vector() allocations=allocations+1;return {} end
UEVR_Vector3f={new=vector};UEVR_Quaternionf={new=vector}
local index=2
local pose=function(id,p,q) assert(id==index);p.x=.24;q.w=1 end
local vr={get_right_controller_index=function()return index end,get_pose=pose}
local grip=pointer.controller_ray(vr)
assert(grip.x==.24)
local aim_x=.31
vr.get_aim_pose=function(id,p,q)
    assert(id==index);p.x=aim_x;p.y=.04
    q.x=math.sin(math.pi/8);q.w=math.cos(math.pi/8)
end
vr.get_pose=function()error('grip unexpectedly used')end
for n=1,120 do
    aim_x=.31+n/1000
    local p,d=pointer.controller_ray(vr)
    assert(p.x==aim_x and p.y==.04 and d.y>.707 and d.z<-.707)
end
assert(allocations==2)
vr.get_aim_pose=function(_,p,q) p.x=0/0;q.w=1 end
vr.get_pose=pose
assert(pointer.controller_ray(vr).x==.24)
vr.get_aim_pose=function()end;vr.get_pose=function(_,p,q) q.w=1 end
assert(pointer.controller_ray(vr)==nil)
index=4294967295
assert(pointer.controller_ray(vr)==nil)
""")
print('PASS: controller aim, fallback, pose loss and two reused tracking buffers')
