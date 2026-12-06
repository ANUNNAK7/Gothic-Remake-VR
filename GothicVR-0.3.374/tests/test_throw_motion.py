from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute("""
for _,fps in ipairs({30,45,90,120}) do
    local m={steps={}}
    local dt=1/fps
    local origin={x=0,y=0,z=0,yaw=0}
    local p,v,base
    for i=0,fps do
        base={x=i*6,y=-i*2,z=i,yaw=i*3}
        p={x=i*220/fps,y=0,z=i*150/fps}
        local world=Core.rebase_point(p,origin,base)
        v=Core.throw_sample(m,world,base,dt)
    end
    local angle=math.rad(base.yaw)
    assert(math.abs(v.x-246.4*math.cos(angle))<.001 and math.abs(v.y-246.4*math.sin(angle))<.001)
    assert(math.abs(v.z-168)<.001 and #m.steps<12)
    for i=1,math.ceil(.09*fps) do
        base.x=base.x+5;base.yaw=base.yaw+10
        v=Core.throw_sample(m,Core.rebase_point(p,origin,base),base,dt)
    end
    assert(v==nil)
    assert(Core.throw_sample(m,{x=9999,y=0,z=0},base,dt)==nil and #m.steps==0)
end
pickup={};engine_vec=function(x,y,z) return {x=x,y=y,z=z} end
""")
vm.execute(source[source.index("function pickup.drop_item("):source.index("function pickup.release(")])
vm.execute("""
local n=0
local actor={SetDrop=function(self,angle,active,v)
    n=n+1;assert(angle==0 and active==(n==1) and v.z==(n==1 and 87*Core.item_launch_scale(.2,10) or 0))
end}
pickup.drop_item(actor,{x=-70,y=24,z=87})
pickup.drop_item(actor,nil)
assert(n==2)
""")
assert "pickup.drop_item(actor,velocity)" in source
assert "pickup.drop_item(actor,h.throw_motion and h.throw_motion.velocity)" in source
print("PASS: release direction, frame rate, locomotion, pause, discontinuity and both native drop paths")
