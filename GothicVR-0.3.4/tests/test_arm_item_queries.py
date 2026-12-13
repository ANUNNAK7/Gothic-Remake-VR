from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime(unpack_returned_tuples=True)
vm.globals().Core = vm.execute(source)
vm.execute("""
state={ticks=0}; cfg={enabled=true}; dialogue_input={}; wheel={}; rig={actors={}}
pickup={l={},r={},is_pouch=function() return false end}
lookups=0; queries=0; impulses=0
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
function live(o) return o~=nil end
local world={}
local level={get_outer=function() return world end}
pawn={get_outer=function() return level end,K2_GetActorLocation=function() return engine_vec(0,0,0) end}
local comp={Mobility=2,GetClosestPointOnCollision=function() queries=queries+1;return 0 end,
 IsSimulatingPhysics=function() return true end,
 AddImpulse=function(_,v) impulses=impulses+1;assert(v.X>0 and v.Y==0 and v.Z==0) end}
local prop={RootComponent=comp,get_outer=pawn.get_outer,GetCollisionComponent=function() return comp end,
 K2_GetActorLocation=function() return engine_vec(6,1,0) end}
comp.GetOwner=function()return prop end; comp.GetCollisionEnabled=function()return 3 end
local statics={GetAllActorsOfClass=function(_,owner,cls,out) assert(owner==pawn); lookups=lookups+1;out[1]=prop end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return statics end} end}}
function advance(x)
 state.ticks=state.ticks+1
 local pose={tick=state.ticks,source=pawn,points={{x=x,y=0,z=0},{x=x,y=1,z=0},{x=x,y=2,z=0}}}
 for _,side in ipairs({'l','r'}) do pickup.push_arm(pawn,side,{contact_pose=pose},1/90) end
end
""")
vm.execute(source[source.index('function pickup.world_actors('):source.index('function pickup.near_bodies(')])
vm.execute(source[source.index('function pickup.near_items('):source.index('function pickup.finger_contacts(')])
vm.execute(source[source.index('function pickup.settle('):source.index('-- Short capsules')])
vm.execute("""
advance(0);advance(0)
assert(lookups==0 and queries==0)
advance(1)
assert(lookups==1 and queries==1 and impulses==1)
advance(2)
assert(lookups==1 and queries==2 and impulses==2)
for i=1,22 do advance(2) end
assert(lookups==1 and queries==2)
advance(3)
assert(lookups==2 and queries==3 and impulses==3)
local arrow=pickup.near_items(pawn)[1]
local root=arrow.RootComponent
pickup.settling={}
local moves,drops=0,0
arrow.K2_SetActorLocation=function() moves=moves+1 end
arrow.SetDrop=function() drops=drops+1 end
StructObject={new=function() return {} end}
root.IsSimulatingPhysics=function() return false end
root.AttachParent={name='tree'}
advance(4)
pickup.push_near(pawn,{x=5,y=1,z=0},{x=6,y=1,z=0},1/90,arrow,false,'r')
assert(moves==0 and not pickup.settling[arrow], 'contact pushed a projectile still attached to the tree')
root.AttachParent=nil
advance(5)
assert(moves==1 and pickup.settling[arrow], 'a loose item should still move')
root.AttachParent={name='hand'}
pickup.settle(true)
assert(drops==0, 'delayed settling dropped an item that acquired a new parent')
root.AttachParent=nil;pickup.settling[arrow]=state.ticks
pickup.settle(true)
assert(drops==1)
""")
print('PASS: stationary arms skip enumeration, moving arms issue one item contact query and impulse per tick, actor list expires')
