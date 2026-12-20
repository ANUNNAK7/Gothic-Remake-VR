"""Release, catch and rethrow one world actor through the gameplay grip handler."""
from pathlib import Path

from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
source = (scripts / "gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.globals().Air = vm.execute((scripts / "gothic_air_catch.lua").read_bytes())
vm.execute("""
pickup={l={},r={}};state={ticks=0,grip_dt=1/90};cfg={enabled=true}
wheel={};dialogue_input={};stable_body={};world={}
live=function(a) return type(a)=='table' end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(p) return {x=p.X,y=p.Y,z=p.Z} end
local v=engine_vec
local level={get_outer=function() return world end}
pawn={get_outer=function() return level end}
local q={X=0,Y=0,Z=0,W=1}
local feature={find_function=function() return true end}
root={Mobility=2,sim=true,get_class=function() return feature end}
function root:IsSimulatingPhysics() return self.sim end
function root:SetSimulatePhysics(value) self.sim=value end
function root:K2_GetComponentToWorld() return {Translation=ball.p,Rotation=q} end
function root:SetPhysicsLinearVelocity(velocity,add) assert(self.sim and not add);self.launch=velocity end
ball={RootComponent=root,p=v(0,0,45),drops=0,get_class=function() return feature end}
function ball:get_full_name() return 'Apple01' end
function ball:K2_GetActorLocation() return self.p end
function ball:K2_SetActorLocation(p) self.p=p end
function ball:K2_AttachToComponent(anchor) root.AttachParent=anchor;return true end
function ball:K2_DetachFromActor() root.AttachParent=nil end
function ball:SetDrop() assert(not root.AttachParent);root.sim=true;self.drops=self.drops+1 end
local function hand() return {p=v(0,0,0),GetSocketLocation=function(s)return s.p end} end
left,right=hand(),hand();driver={wrist='w',palm_index='i'}
rig={actors={},anchors={[left]={},[right]={}}}
StructObject={new=function() return {} end}
local strings={Conv_StringToName=function(_,s) return s end}
uevr={api={find_uobject=function() return {get_class_default_object=function()return strings end} end}}
json={dump_file=function()end}
bone_named=function(_,name)return name end
pickup.can_stow=function()return false end;pickup.at_shoulder=function()return false end
pickup.clear_menu=function()end;pickup.near_items=function()return {} end
pickup.pouch_step=function()return false end
pickup.apply_item_grip=function()end;pickup.start_swept_grip=function()end
pickup.air=Air.new({
    world=function() return world end,position=function(a) return diagnostic_vec(a.p) end,
    eligible=function(a) return not root.AttachParent end,
    surface=function(a,p) return Core.distance(diagnostic_vec(a.p),p),diagnostic_vec(a.p) end,
    clear=function() return true end,
})
""")
for start, end in (("function pickup.spin_sample(", "function pickup.reset("),
                   ("function pickup.step(", "-- Identify the input")):
    vm.execute(source[source.index(start):source.index(end, source.index(start))])
vm.execute("""
local function advance(down)
    state.grip_r=down;state.ticks=state.ticks+1;pickup.air.tick(world,state.grip_dt)
    pickup.step(pawn,'r',driver,right)
end
pickup.l={actor=ball,root=root,physics=true}
local scale=Core.item_launch_scale(.2,10)
pickup.release(pickup.l,true,{x=0,y=140,z=300})
assert(ball.drops==1 and math.abs(root.launch.Y-140*scale)<.001 and pickup.air.active())
advance(false);advance(true);assert(not pickup.r.actor)
ball.p=engine_vec(0,0,2);advance(true)
assert(pickup.r.actor==ball and not root.sim and not pickup.air.active())
for i=1,4 do right.p=engine_vec(0,0,i*2);ball.p=right.p;advance(true) end
right.p=engine_vec(0,0,10);ball.p=right.p;advance(false)
assert(not pickup.r.actor and ball.drops==2 and root.sim and math.abs(root.launch.Z-180*1.12*scale)<.001 and pickup.air.active())
-- A lodged shaft can transfer to the controller on a deliberate grip. If the
-- stock actor refuses that transfer it must stay on the original support.
pickup.air.remove(ball);pickup.near_items=function()return {ball} end
ball.get_outer=pawn.get_outer
local tree={};root.AttachParent=tree;root.sim=false
ball.p=right.p
local moves=0
ball.K2_SetActorLocation=function()moves=moves+1 end
local accept=ball.K2_AttachToComponent
ball.K2_AttachToComponent=function()return false end
advance(true)
assert(pickup.r.actor==nil and root.AttachParent==tree and moves==0 and ball.drops==2)
advance(false);ball.K2_AttachToComponent=accept;advance(true)
assert(pickup.r.actor==ball and root.AttachParent==rig.anchors[right])
advance(false)
assert(not pickup.r.actor and ball.drops==3)
""")
print("PASS: normal grip tick caught the same world actor after an early press and rethrew it")
