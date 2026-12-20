from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]/'scripts'
vm = LuaRuntime()
vm.globals().M = vm.execute((root/'gothic_waterpipe.lua').read_text(encoding='utf8'))
vm.execute("""
local s={};local n=0
local function advance(d,frames)
  for i=1,frames do if M.draw(s,d,1/50) then n=n+1 end end
end
advance(5,150);assert(n==0)
advance(30,2);advance(5,6);advance(17,3);advance(5,10)
assert(n==0 and s.delay);advance(5,150);assert(n==1)
advance(18,60);advance(5,100);assert(n==1)
advance(30,2);advance(5,12);advance(28,50);assert(n==2)
assert(M.working('smoking02') and M.working('loop01') and not M.working('exit'))
local c={dt=.03,pawn={},station={},live=function(o)return type(o)=='table' end}
local src={bVisible=true,VisibilityBasedAnimTickOption=3,SkeletalMesh={get_full_name=function()return 'SkeletalMesh /Game/Test.SK_waterpipe'end}}
local function V(x,y,z)return {X=x,Y=y,Z=z}end
local function T(x,y,z)return {Translation=V(x,y,z)}end
local t=T(0,0,0);local changes={};local show=0
function src:GetNumMaterials()return 0 end
function src:GetSocketTransform()return t end
function src:GetBoneIndex()return 9 end
function src:SetVisibility(v)self.bVisible=v end
local proxy={}
function proxy:K2_AttachToComponent(o,_,a,b,c)assert(o==src and a==2 and b==2 and c==2);return true end
function proxy:CopyPoseFromSkeletalComponent(o)assert(o==src)end
function proxy:SetBoneTransformByName(n,x,space)assert(space==0);changes[n]=x end
function proxy:GetSocketTransform(n)return assert(changes[n]) end
function proxy:SetHiddenInGame()end
function proxy:SetVisibility(v)if v then show=show+1 end end
local km={ComposeTransforms=function(_,a,b)local p,q=a.Translation,b.Translation;return T(p.X+q.X,p.Y+q.Y,p.Z+q.Z) end,
  InvertTransform=function(_,a)local p=a.Translation;return T(-p.X,-p.Y,-p.Z) end,
  TransformLocation=function(_,a,p)local q=a.Translation;return V(q.X+p.X,q.Y+p.Y,q.Z+p.Z)end,
  TLerp=function(_,_,_,w) assert(w>0 and w<1);return t end}
function c.station:K2_GetComponentsByClass()return {src} end
c.vec=V;c.right={GetSocketTransform=function(_,n)assert(n=='Hand_R');return T(50,10,5) end,
    GetSocketLocation=function()return V(60,10,5) end};c.right_wrist='Hand_R'
c.mesh={GetSocketTransform=function()return T(-70,10,15)end,GetNumChildrenComponents=function()return 0 end}
c.spawn=function(_,kind,asset,_,deferred)assert(kind=='PoseableMeshComponent' and asset==src.SkeletalMesh and deferred);return proxy end
local dead=0;c.destroy=function(o)assert(o==proxy);dead=dead+1 end
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
assert(M.update(c) and M.update(c));assert(show==1 and changes.wire_08 and not changes.wire_01 and not changes.body)
local p=km:TransformLocation(changes.wire_08,V(29,0,0));assert(math.abs(p.X-57.2)<.001 and p.Y==10)
-- The lip exits the thumb side on upright and quarter-turned hands.
-- In both orientations the 29 cm section of the rigid pipe stays in the palm.
c.right_index='index';c.right_pinky='pinky';c.right_finger='middle'
local quarter=false
c.right.GetSocketLocation=function(_,bone)
  local side=bone=='index' and 3 or bone=='pinky' and -3 or 0
  return V(60,10+(quarter and 0 or side),5+(quarter and side or 0))
end
function km:MakeRotFromXY(axis,forward)
  assert(forward.X>.99)
  local len=math.sqrt(axis.X^2+axis.Y^2+axis.Z^2)
  return V(axis.X/len,axis.Y/len,axis.Z/len)
end
function km:MakeTransform(loc,rot) return {Translation=loc,axis=rot} end
function km:TransformLocation(tr,v)
  local a=tr.axis or V(1,0,0);local o=tr.Translation
  return V(o.X+a.X*v.X,o.Y+a.Y*v.X+v.Y,o.Z+a.Z*v.X+v.Z)
end
for n=1,2 do
  quarter=n==2
  assert(M.update(c))
  local end_at=changes.wire_08
  local grip=km:TransformLocation(end_at,V(29,0,0))
  local lip=km:TransformLocation(end_at,V(39.6,0,0))
  local expected_y=10-(quarter and .32*6 or 0)
  local expected_z=5+(quarter and 0 or .32*6)
  assert(math.abs(grip.X-(57.2+.17*6))<.001 and math.abs(grip.Y-expected_y)<.001 and math.abs(grip.Z-expected_z)<.001)
  assert((quarter and lip.Z-grip.Z or lip.Y-grip.Y)>10 and lip.X<grip.X)
end
local joints={}
for _,digit in ipairs({'index','middle','ring','pinky','thumb'}) do
  for segment=1,3 do
    local name=digit..'_0'..segment..'_r'
    joints[#joints+1]={finger=digit,segment=segment,bone={to_string=function()return name end}}
  end
end
local pose=M.grip(joints);assert(pose.tracked_wrist and not pose.wrist and pose.side=='r')
for _,joint in ipairs(joints)do
  local q=assert(pose.fingers[joint.bone:to_string()])
  assert(math.abs(q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w-1)<.0001)
end
assert(pose.fingers.thumb_01_r.x<-.9 and pose.fingers.middle_02_r.z>.65)
assert(M.grip({})==nil)
-- Move the tracked mouth to and from the actual projected lip. No Niagara
-- asset is available in this test, so the gameplay effect must be independent.
local lip=km:TransformLocation(changes.wire_08,V(39.6,0,0))
local head=T(0,0,0)
c.tracker={K2_GetComponentToWorld=function()return head end}
local applications=0
c.runtime={QueueVRPipePuff=function(_,pawn,station)
    assert(pawn==c.pawn and station==c.station)
    applications=applications+1
    return true
end}
c.asset=function()return nil end
for puff=1,2 do
    head=T(lip.X-40,lip.Y,lip.Z+8)
    assert(M.update(c))
    head=T(lip.X-4,lip.Y,lip.Z+8)
    for frame=1,90 do assert(M.update(c)) end
    assert(applications==puff)
end
assert(not src.bVisible and src.VisibilityBasedAnimTickOption==0);M.reset(false)
assert(src.bVisible and src.VisibilityBasedAnimTickOption==3 and dead==1)
assert(M.update(c));M.reset(true);assert(dead==1 and not src.bVisible)
local player,other={},{}
local actor={get_full_name=function()return 'Interactive_WaterPipe_C /Game/Level:IO_012' end}
local pc={GetViewTarget=function()return player end}
assert(M.owner(player,pc,false,false,1,c.live)==nil)
pc.GetViewTarget=function()return actor end
local used,route=M.owner(player,pc,false,true,2,c.live)
assert(used==actor and route=='player_view_target')
local tasks={{GetSelf=function()return other end,GetUsedActor=function()error('NPC task')end},
    {GetSelf=function()return player end,GetUsedActor=function()return actor end}}
pc.GetViewTarget=function()return player end
player.CharacterState={GetCharacterAI=function()return {GetActiveTasksOfClass=function()return tasks end}end}
M.owner(player,pc,false,false,3,c.live)
used,route=M.owner(player,pc,true,true,4,c.live);assert(used==actor and route=='player_active_task')
tasks[2]=nil
used=M.owner(player,pc,true,true,60,c.live);assert(used==nil)
""")
print('PASS: seated right-hand waterpipe, fixed bowl, original pose/visibility, single delayed exhale and world abandonment')
