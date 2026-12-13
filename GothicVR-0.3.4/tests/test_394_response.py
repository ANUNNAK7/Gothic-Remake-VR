"""Game-space reaction, bounded depth and contact feedback replay."""
from pathlib import Path
import runpy
fixture=runpy.run_path(str(Path(__file__).with_name("test_weapon_world_reload.py")))
vm,src=fixture["lua"],fixture["source"]
vm.execute(src[src.index("function pickup.prepare_blade_lodge"):src.index("local function update_contact")])
vm.execute("""
local function vec(x,y,z)return {x=x,y=y,z=z} end
local zero=vec(0,0,0)
for _,fps in ipairs({30,60,72,90,120,144}) do
    local dt=1/fps
    for _,z in ipairs({-51,25})do
        local a,b=vec(0,-55,z),vec(0,45,z)
        local old={a=vec(-400*dt,-55,z),b=vec(-400*dt,45,z),player=zero}
        local p=vec(71,0,0)
        local eta,height=Core.guard_prediction(p,a,b,old,zero,dt)
        assert(math.abs(eta-.12)<1e-6 and height==z)
        assert(not Core.guard_prediction(p,a,b,old,zero,dt,.09))
        assert(not Core.guard_prediction(p,a,b,old,vec(400*dt,0,0),dt))
        assert(not Core.guard_prediction(p,a,b,old,zero,.18))
        assert(not Core.guard_prediction(vec(-71,0,0),a,b,old,zero,dt))
        assert(not Core.guard_prediction(vec(71,120,0),a,b,old,zero,dt))
    end
    local l={impact=.8}
    local step=0
    for i=1,fps do
        local blend,drag=pickup.contact_depth(l,13,70,dt)
        assert(blend>=0 and blend<=1 and drag>=0 and l.depth>=step and l.depth<=13)
        step=l.depth
        if i==1 then assert(drag>9)end
    end
    assert(l.depth==13)
    local start=l.depth
    local n=0
    repeat
        local blend,drag=pickup.contact_depth(l,0,70,dt)
        n=n+1
        assert(l.depth<start and drag==0)
    until l.depth==0 or n>fps
    assert(l.depth==0 and n*dt<.10)
    local weak,strong={impact=0},{impact=1}
    for i=1,fps do
        pickup.contact_depth(weak,28,80,dt)
        pickup.contact_depth(strong,28,80,dt)
    end
    assert(weak.depth==10 and strong.depth==17)
end
rig.bow_pose=false
pickup.suspend_blade()
equip()
local actor=opponent()
local sounds=0
pickup.runtime.QueueVRClashSound=function()sounds=sounds+1;return false end
contact.hand_motion={speed=2.7}
step()
assert(sounds==1 and rig.clash_touch.kick>6)
local touch=rig.clash_touch
step();assert(rig.clash_touch==touch and sounds==1)
bodies={}
for i=1,20 do step() end
assert(not rig.wall_active and rig.weapon.visible)
pickup.suspend_blade()
""")
print('PASS: six update rates, overlapping events, guard lead, locomotion rejection, drag and release')

