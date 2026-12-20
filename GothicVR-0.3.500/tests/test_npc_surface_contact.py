from pathlib import Path
from lupa import LuaRuntime

s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local n=Core.surface_normal({x=0,y=0,z=0},{x=3,y=0,z=0});assert(n.x==1)
assert(Core.surface_normal({x=0/0,y=0,z=0})==nil)
local p={x=1.5,y=0,z=10}
local c=Core.palm_clearance(p,{p},n)
local pressure=Core.palm_pressure_goal(p,n,c)
assert(math.abs(pressure.x+.7)<.00001) -- pressure before the palm centre enters the NPC
assert(Core.retain_body_surface(p,{x=0,y=0,z=10},n,c))
assert(not Core.retain_body_surface({x=5,y=0,z=10},{x=0,y=0,z=10},n,c))
assert(not Core.retain_body_surface({x=-1,y=9,z=10},{x=0,y=0,z=10},n,c))
assert(not Core.retain_body_surface({x=-40,y=0,z=10},{x=0,y=0,z=10},n,c))

pickup={l={},r={}};state={ticks=1};cfg={enabled=true};dialogue_input={};wheel={}
live=function(x)return type(x)=='table' and not x.dead end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(p)return {x=p.X,y=p.Y,z=p.Z}end
json={dump_file=function()end};StructObject={new=function()return {}end}
plane=0;miss=false;queries=0;angle=0
km={}
function km:TransformLocation(tr,p) return {X=tr.x+p.X*math.cos(angle)-p.Y*math.sin(angle),Y=p.X*math.sin(angle)+p.Y*math.cos(angle),Z=p.Z}end
function km:InverseTransformLocation(tr,p) return {X=(p.X-tr.x)*math.cos(angle)+p.Y*math.sin(angle),Y=-(p.X-tr.x)*math.sin(angle)+p.Y*math.cos(angle),Z=p.Z}end
function km:TransformDirection(tr,p)return self:TransformLocation({x=0},p)end
function km:InverseTransformDirection(tr,p)return self:InverseTransformLocation({x=0},p)end
km.Conv_StringToName=function(_,p)return p end
sys={SphereTraceSingle=function(_,pawn,a,b,r,channel,complex,ignored,debug,hit)return false end}
uevr={api={find_uobject=function(_,name)
 return {get_class_default_object=function()return name:find('KismetSystem') and sys or km end}
end}}
npc={get_full_name=function()return 'NPC'end,K2_GetActorLocation=function()return engine_vec(0,0,0)end}
function npc:GetActorBounds(_,center,extent) center.result=engine_vec(0,0,10);extent.result=engine_vec(20,20,20) end
npcmesh={get_class=function()return {find_function=function()return true end}end,
 GetSocketTransform=function()return {x=plane}end}
function npcmesh:K2_SphereTraceComponent(a,b,r,complex,show,persist,loc,n,bone,hit)
 queries=queries+1
 last_complex=complex
 if miss or (simple_only and complex) or b.X>plane+r then return false end
 hit.BoneName={to_string=function()return 'spine'end}
 if a.X<=plane+r then
  hit.Time=0;hit.bStartPenetrating=true;hit.Normal=engine_vec(0,0,0);hit.ImpactNormal=hit.Normal
  hit.ImpactPoint=engine_vec(a.X,a.Y,a.Z)
 else
  hit.Time=(a.X-plane-r)/(a.X-b.X);hit.Normal=engine_vec(1,0,0);hit.ImpactNormal=hit.Normal
  hit.bStartPenetrating=false;hit.ImpactPoint=engine_vec(plane,b.Y,b.Z)
 end
 return true
end
body={actor=npc,mesh=npcmesh,parts={{'a','b',12}}}
pickup.body_socket=function(_,bone)return {x=plane-10,y=0,z=bone=='a' and 0 or 20}end
pickup.near_bodies=function()return {body}end
pickup.push_near=function()end
calls={}
pickup.runtime={ClearBody=function()end,SubmitBody=function(_,side,target,bone,point,goal,velocity,grip,normal)
 calls[#calls+1]={point=point,goal=goal,normal=normal,grip=grip}
end}
''')
l.execute("pickup.trunk_hit=function(_,sys,a,b,r,ignore,hit,color,exact)return exact,hit end")
l.execute(s[s.index('function Core.world_sweep('):s.index('wheel.perf={enabled=')])
l.execute(s[s.index('function pickup.body_in_sweep('):s.index('function pickup.pull(')])
l.execute('''
local touch,t=pickup.body_hit({body},{x=-1,y=0,z=10},{x=-3,y=0,z=10},1,2)
assert(t==0 and touch.normal.x==1 and touch.point.x==0 and queries==2)
miss=true;assert(pickup.body_hit({body},{x=4,y=0,z=10},{x=1,y=0,z=10},1,2)==nil)
-- Frozen corpses with native query collision off remain contactable by their
-- tight bone proxy. Live NPC misses must still remain misses (assertion above).
miss=false; simple_only=true; body.loose=true
local start,finish={x=10,y=0,z=10},{x=-3,y=0,z=10}
local loose_hit=pickup.body_hit({body},start,finish,1,2,true)
assert(loose_hit and loose_hit.exact and not last_complex)
assert(not pickup.body_hit({body},start,finish,.1,2,true))
-- Offsets between animated bone sockets and the simulated shape can outlive a throw.
local socket=pickup.body_socket
pickup.body_socket=function() return {x=300,y=0,z=10} end
local displaced=pickup.body_hit({body},start,finish,1,2,true)
assert(displaced and displaced.exact and displaced.point.x==0)
body.loose=false
local live_grip=pickup.body_hit({body},start,finish,1,2,true,false,true)
assert(live_grip and live_grip.exact and not last_complex)
assert(not pickup.body_hit({body},start,finish,.1,2,true,false,true))
assert(not pickup.body_hit({body},start,finish,1,2,true,false,false))
pickup.body_socket=socket
body.loose=false
assert(not pickup.body_hit({body},start,finish,1,2,true))
simple_only=false;miss=true
body.corpse=true;assert(npcmesh.IsQueryCollisionEnabled==nil)
local before=queries
local frozen=pickup.body_hit({body},{x=10,y=0,z=10},{x=-3,y=0,z=10},1,2)
assert(frozen and frozen.actor==npc and queries==before+1)

-- QueryAndPhysics does not guarantee that a frozen mesh trace will hit.
before=queries
local sleeping=pickup.body_hit({body},{x=10,y=0,z=10},{x=-3,y=0,z=10},1,2)
assert(sleeping and sleeping.corpse and sleeping.body==body and not sleeping.exact)
assert(queries==before+1 and last_complex==false)
-- No contact beyond the tight bone volumes, or behind an earlier wall hit.
assert(pickup.body_hit({body},{x=40,y=0,z=10},{x=35,y=0,z=10},1,2)==nil)
assert(pickup.body_hit({body},{x=10,y=0,z=10},{x=-3,y=0,z=10},.1,2)==nil)
miss=false
local awake=pickup.body_hit({body},{x=10,y=0,z=10},{x=-3,y=0,z=10},1,2)
assert(awake and awake.exact and awake.corpse and awake.point.x==0 and not last_complex)
body.corpse=false
miss=true
assert(pickup.body_hit({body},{x=10,y=0,z=10},{x=-3,y=0,z=10},1,2)==nil)
assert(last_complex==true)
body.interaction=true
local a,b={x=10,y=0,z=10},{x=-3,y=0,z=10}
assert(pickup.body_hit({body},a,b,1,2,true))
assert(not pickup.body_hit({body},a,b,.1,2,true))
assert(not pickup.body_hit({body},a,b,1,2,false))
body.interaction=false
miss=false
-- A remembered surface follows both translation and rotation of the contacted bone.
local c={};pickup.remember_body_surface(c,touch)
plane=5;angle=math.pi/2
local followed=pickup.recall_body_surface(c,{x=5,y=1,z=10},2.2)
assert(followed and math.abs(followed.point.x-5)<.001 and followed.normal.y>.999)
assert(pickup.recall_body_surface(c,{x=5,y=8,z=10},2.2)==nil and c.body_surface==nil)
plane=0;angle=0

raw_x=1.5
hand={RelativeLocation=engine_vec(0,0,0)}
function hand:GetSocketLocation(bone)return engine_vec(raw_x+self.RelativeLocation.X,
 self.RelativeLocation.Y+(bone=='index' and 1 or bone=='pinky' and -1 or 0),10+self.RelativeLocation.Z)end
function hand:K2_SetRelativeLocation(p)self.RelativeLocation=p end
anchor={K2_GetComponentToWorld=function()return {x=0}end}
rig={anchors={[hand]=anchor},actors={}}
pawn={K2_GetActorLocation=function()return engine_vec(0,0,0)end}
driver={wrist='wrist',palm_index='index',palm_pinky='pinky'}
pickup.r.contact={obj=hand,base={x=0,y=0,z=0},last={x=5,y=0,z=10},raw={x=5,y=0,z=10}}
''')
l.execute(s[s.index('function pickup.contact_hand('):s.index('function pickup.step(')])
l.execute('''
pickup.contact_hand(pawn,'r',driver,hand,.02)
assert(#calls==1 and not calls[1].grip and calls[1].goal.X<0 and calls[1].point.X==0)
assert(raw_x+hand.RelativeLocation.X>=3.4-.0001 and pickup.r.contact.pressure>.5)
-- Missed mesh sweep while pushing: surface and pressure persist, without entering the body.
miss=true;state.ticks=2;pickup.contact_hand(pawn,'r',driver,hand,.02)
assert(#calls==2 and raw_x+hand.RelativeLocation.X>=3.4-.0001)
-- The NPC moves into the hand: the retained bone-local surface moves with it.
plane=2;state.ticks=3;pickup.contact_hand(pawn,'r',driver,hand,.02)
assert(raw_x+hand.RelativeLocation.X>=5.4-.0001)
-- Pulling away releases the patch and returns the tracked hand without sticking.
raw_x=10;state.ticks=4;pickup.contact_hand(pawn,'r',driver,hand,.02)
assert(hand.RelativeLocation.X==0 and pickup.r.contact.body_surface==nil)

plane=0;miss=false;state.ticks=5;calls={}
sampled_base={x=0,y=0,z=0,yaw=0};snapshot={x=100,y=0,z=0,yaw=0}
pickup.r.contact={velocity={x=-20,y=0,z=0}}
local positions={wrist={-97.8,0},index={-97.8,1},pinky={-97.8,-1},knuckle={-97.8,1},middle={-99,1},tip={-101,1}}
fingerhand={GetSocketLocation=function(_,b)local p=positions[b];return engine_vec(p[1],p[2],10)end,
 GetParentBone=function(_,b)return b=='tip' and 'middle' or 'knuckle'end}
bone_named=function()return 'knuckle'end
fingerdriver={wrist='wrist',palm_index='index',palm_pinky='pinky',fingers={{segment=3,bone='tip',finger='index'}}}
sys.SphereTraceSingle=function(_,pawn,a,b)assert(a.X>2 and a.X<3 and b.X<0);return false end
-- UEVR rejects a plain FVector assigned to FHitResult.Normal. Native trace
-- writes are simulated separately below; script code must only read this field.
local original_struct=StructObject.new
StructObject.new=function(_,kind)
 return setmetatable({}, {__newindex=function(self,k,v)
  if k=='Normal' then error('expected Vector_NetQuantizeNormal, got Vector') end
  rawset(self,k,v)
 end})
end
-- Keep this test focused on the reflected HitResult used by finger_contacts.
pickup.body_hit=function()
 return {actor=npc,mesh=npcmesh,bone='spine',point={x=0,y=1,z=10},normal={x=1,y=0,z=0}},.45
end
''')
l.execute(s[s.index('function pickup.finger_contacts('):s.index('function pickup.weapon_hand(')])
l.execute('''
pickup.finger_contacts(pawn,fingerdriver,fingerhand,.02,'r')
assert(fingerdriver.surface_bend.index>0 and #calls==1 and calls[1].goal.X<0)
assert(pickup.r.npc_touch and fingerdriver.tip_push.x>0)
''')
print('PASS: overlap recovery, no ghost capsule, bone-relative contact, clothing margin, pressure/release, rebased fingers and strict reflected normal type')
