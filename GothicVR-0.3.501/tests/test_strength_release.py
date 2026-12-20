from pathlib import Path

from lupa.lua54 import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_bytes().decode("utf8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.globals().Air = vm.execute((Path(__file__).resolve().parents[1] / 'scripts/gothic_air_catch.lua').read_bytes())
vm.execute(source[source.index("function pickup.drop_item("):source.index("function pickup.release(")].replace(
    "function pickup.drop_item(", "function drop_item(", 1))
start = source.index("        local grab=h.npc")
end = source.index("        if held then", start)
vm.execute("function npc_sample(h,side,pawn,anchor,dt)\nlocal contact={}\n" + source[start:end] + "\nend")
vm.execute("""
local f=Core.item_launch_scale
for _,yaw in ipairs({0,45,90,180,-90}) do
    local a=math.rad(yaw)
    local function project(speed,side,height)
        return {x=speed*math.cos(a)-side*math.sin(a),y=speed*math.sin(a)+side*math.cos(a),z=height,spin={}}
    end
    for _,speed in ipairs({-200,0,65,130,220,360}) do
        local v=project(speed,52,95)
        local boosted=Core.item_forward_release(v,yaw)
        local gain=.36*math.max(0,math.min(1,(speed-75)/145))
        local expected=project(speed*(1+gain),52,95)
        assert(math.abs(boosted.x-expected.x)<.001 and math.abs(boosted.y-expected.y)<.001)
        assert(boosted.z==95 and boosted.spin==v.spin)
    end
end
local weight=0.1
for _,kg in ipairs({.1,.2,.4,1,4,20,70}) do
    for s=0,250 do
        assert(f(kg,s)>0 and f(kg,s+1)>f(kg,s))
        if kg>weight then assert(f(kg,s)>f(weight,s)) end
    end
    weight=kg
end
assert(f(.1,10)<.65 and f(.1,100)<1 and f(.1,10)==f(.1,nil))
assert(f(-1,0/0)==f(.2,10))
engine_vec=function(x,y,z) return {x=x,y=y,z=z} end
local hero,actor={},{}
local applied
live=function(o) return o~=nil end
local feature={find_function=function()return true end}
actor.RootComponent={IsSimulatingPhysics=function()return true end,get_class=function()return feature end,
    SetPhysicsLinearVelocity=function(_,v,add)assert(not add);applied=v end}
function actor:SetDrop(angle,active,v) assert(active==(v.y~=0) and angle==0) end
local queries=0
pickup={runtime_pawn=hero,finishing_bridge={GetVRThrowAttributes=function(_,p,a)
    assert(p==hero and a==actor);queries=queries+1;return {X=.4,Y=101}
end}}
drop_item(actor,{x=-10,y=140,z=300})
assert(queries==1 and applied.y==140*f(.4,101) and applied.z==300*f(.4,101))
drop_item(actor,nil);assert(queries==1)
pickup.finishing_bridge.GetVRThrowAttributes=function()return {X=0,Y=101}end
actor.RootComponent.GetMass=function()return 2.5 end
drop_item(actor,{x=0,y=140,z=300})
assert(applied.z==300*f(2.5,101))
-- Replay equal hand motions with the new launch vector. At starting strength
-- both tested foods must still cross a 40 cm gap into an already closing hand.
for _,hz in ipairs({30,45,72,90,120}) do
    for _,kg in ipairs({.1,.2}) do
        local dt=1/hz
        pickup.finishing_bridge.GetVRThrowAttributes=function()return {X=kg,Y=10}end
        drop_item(actor,{x=160,y=140,z=400})
        local speed=applied
        local world={}
        actor.p={x=-20,y=0,z=0}
        local duration=2*speed.z/980
        local hand={x=20,y=speed.y*duration,z=0}
        local air=Air.new({world=function()return world end,position=function(a)return a.p end,
            eligible=function()return true end,clear=function()return true end,
            surface=function(a,p)return math.max(0,Core.distance(a.p,p)-2),a.p end})
        air.release(actor)
        local closed,caught=false,false
        for i=1,math.ceil(hz*(duration+.1)) do
            local t=i*dt
            actor.p={x=-20+t*speed.x,y=t*speed.y,z=t*(speed.z-490*t)}
            air.tick(world,dt)
            local down=t>=duration-.065
            if air.hand('r',hand,down and not closed,down,dt,i)==actor then caught=true;break end
            closed=down
        end
        assert(caught)
    end
end
state={hmd_active=true};menu_pointer={};vr={is_using_controllers=function()return true end}
diagnostic_vec=function(p)return p end
local events={}
function pickup.runtime_throw(_,s,a,v) assert(s==1 and a==actor);events[#events+1]=v end
pickup.runtime={ReleaseStrongBody=pickup.runtime_throw}
local pos=0
local anchor={K2_GetComponentLocation=function()return {x=pos,y=0,z=0} end}
local h={npc={actor=actor}}
local function frame(n,down,grip)
    state.ticks=n;state.grip_r=down;state.control_grip_r=grip
    npc_sample(h,'r',hero,anchor,1/90)
end
frame(1,true,true);pos=2;frame(2,true,true);pos=4;frame(3,false,false)
assert(#events==1 and math.abs(events[1].x-201.6)<.001)
h.npc={actor=actor};frame(4,true,true);frame(5,false,false);assert(#events==2 and events[2].x==0)
h.npc={actor=actor};frame(6,true,true);frame(8,false,false);assert(#events==2)
h.npc={actor=actor};frame(9,true,true);state.ui_blocked=true;frame(10,false,false);assert(#events==2)
state.ui_blocked=false;h.npc={actor=actor};frame(11,true,true);frame(12,false,true);assert(#events==2)
""")
print("PASS weight, strength per point, world launch vector, stationary drop and explicit NPC release")
