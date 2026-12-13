"""Exercise the normal held-item sampling path with a delayed hardware release."""
from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text('utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute('pickup={spin_sample=function()end}')
vm.execute(src[src.index('function pickup.track_throw('):src.index('function pickup.drop_item(')])
vm.execute("""
function live(v) return v~=nil end
function diagnostic_vec(v) return v end
for _,hz in ipairs({30,45,60,90,120}) do
    for _,world in ipairs({true,false}) do
        for _,dir in ipairs({{1,0},{-1,0},{0,1}}) do
            local dt=1/hz
            local pos={x=0,y=0,z=0}
            local root={x=0,y=0,z=0}
            local function pose(p) return {Translation=p,Rotation={}} end
            local item={RootComponent={K2_GetComponentToWorld=function()return pose(root)end}}
            local hand={GetSocketTransform=function()return pose(pos)end}
            local h=world and {actor=item,swept_grip={hit={bBlockingHit=false}}} or {menu_visual=item}
            local function tick(speed,z)
                pos={x=pos.x+dir[1]*speed*dt,y=pos.y+dir[2]*speed*dt,z=pos.z+z*dt}
                pickup.track_throw(h,{wrist='hand'},hand,dt)
                return h.throw_motion.reading
            end
            tick(0,0)
            for i=1,math.ceil(.13*hz) do tick(300,50) end
            local r
            for i=1,math.max(1,math.floor(.034*hz+.5)) do r=tick(25,-100) end
            local along=r.selected.x*dir[1]+r.selected.y*dir[2]
            assert(r.source=='wrist' and r.phase=='recent_stroke' and along>195 and r.selected.z>=0)
            assert(r.age_ms>0 and r.age_ms<=65 and along>r.measured.x*dir[1]+r.measured.y*dir[2])
            if world then
                h.swept_grip.hit.bBlockingHit=true
                r=tick(400,0);assert(r.source=='item_body' and r.selected.x==0 and r.selected.y==0)
                r=tick(400,0);assert(r.selected.x==0 and r.selected.y==0)
                h.swept_grip.hit.bBlockingHit=false
                r=tick(400,0);assert(r.selected.x==0 and r.selected.y==0)
            end
            for i=1,math.ceil(.1*hz) do tick(300,0) end
            r=tick(-280,0);assert(r.phase~='recent_stroke')
            for i=1,math.ceil(.1*hz) do tick(300,0) end
            r=tick(15,-240);assert(r.phase~='recent_stroke' and r.selected.z<0)
            for i=1,math.ceil(.1*hz) do tick(300,0) end
            r=tick(0,0);assert(r.selected.x==0 and r.selected.y==0 and r.selected.z==0)
            for i=1,math.ceil(.1*hz) do r=tick(0,300) end
            assert(r.phase=='current' and r.selected.z==r.measured.z)
        end
    end
end
""")
print('PASS: late horizontal release, directions, deliberate stop/down/vertical, wall and wheel at 30–120 Hz')
