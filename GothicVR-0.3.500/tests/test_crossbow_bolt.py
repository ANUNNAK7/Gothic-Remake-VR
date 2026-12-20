from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().bolt = lua.execute((root/'scripts/gothic_crossbow_bolt.lua').read_text(encoding='utf-8'))
core = (root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua.globals().nocks = lua.execute("return " + core.split("Core.crossbow_nocks=", 1)[1].split("Core.crossbow_fingers=", 1)[0])
lua.execute("""
local function v(x,y,z) return {X=x,Y=y,Z=z} end
local function live(w) return w~=nil and w.dead~=true end
local function near(x,y) assert(math.abs(x-y)<.001) end
local hand,front,rear,up=v(-10,10,0),v(40,0,0),v(0,0,0),v(0,0,1)
local pawn,weapon,owner={},{},{}
weapon.K2_GetComponentScale=function()return v(1,1,1)end
local notched=true;weapon.HasArrowNotched=function()return notched end
local function mesh()
 return {bVisible=true,bCastHiddenShadow=true,SetVisibility=function(self,t)self.bVisible=t end}
end
local actual=mesh();local arrow={m_MeshComp=actual,m_MovementComp={Velocity=v(0,0,0)}}
local parent=weapon;arrow.GetAttachParentActor=function()return parent end
local component={GetCurrentArrow=function()return arrow end}
local pickup={crossbow_component=function()return component,weapon end,
 ember_asset=function(kind,path)assert(kind=='StaticMesh' and path:find('SM_ItAm_Bolt.SM_ItAm_Bolt',1,true));return {} end}
local visual;local count=0
local noop=function()end
local api={find_uobject=function()return {get_class_default_object=function()
 return {MakeRotFromX=function(_,d)return d end,MakeRotFromXZ=function(_,d,z) d.up=z;return d end}
end} end,add_component_by_class=function(_,o)
 assert(o==owner);count=count+1
 local n=mesh();visual=n
 n.SetMobility=noop;n.SetHiddenInGame=noop;n.SetGenerateOverlapEvents=noop
 n.SetCastShadow=function(_,t)assert(t)end;n.SetOwnerNoSee=noop
 n.SetCollisionEnabled=function(_,mode)assert(mode==0) end
 n.SetStaticMesh=function()return true end;n.SetAbsolute=function(_,a,b,c)assert(a==b and c);n.absolute=a end
 n.K2_AttachToComponent=function(_,rail,socket)assert(rail==weapon and socket=='None');n.parent=rail;return true end
 n.K2_DetachFromComponent=function()n.parent=nil end
 n.K2_SetRelativeLocation=function(_,pos)assert(n.parent and not n.absolute);n.localpos=pos;n.writes=(n.writes or 0)+1 end
 n.K2_SetRelativeRotation=function(_,r)assert(r.Z==1 and r.up.X==-1);n.rot=r end
 n.SetWorldScale3D=function(_,s)assert(s.X==1 and s.Y==1 and s.Z==1)end
 n.K2_SetWorldLocationAndRotation=function(_,pos,rot)n.pos=pos;n.rot=rot end
 n.K2_DestroyComponent=function(_,o)assert(o==owner);n.dead=true end
 return n
end}
local left={GetSocketLocation=function(_,bone)assert(bone=='hand_l');return v(-10,0,0)end}
local rig={weapon=weapon,crossbow_fitted=1,hand_driver={obj=left,wrist='hand_l'},owned={[left]=owner,[weapon]=owner}}
StructObject={new=function()return {}end}
local render=bolt.new(function()return rig end,pickup,api,live,v,nocks)
render(pawn,'held',hand,front,rear,0,up);assert(count==1 and visual.bVisible)
near(visual.pos.X,-10);near(visual.pos.Y,-5)
assert(not actual.bVisible and not actual.bCastHiddenShadow)
render(pawn,'drawing',hand,front,rear,.5,up)
near(visual.localpos.Z-.65576171875,nocks[1][3]+.5*nocks[1][6]);assert(visual.parent==weapon)
local old_driver=rig.hand_driver;rig.hand_driver=nil
render(pawn,'loaded',nil,front,rear,0,up);rig.hand_driver=old_driver
near(visual.localpos.Z-.65576171875,nocks[1][3]+nocks[1][6]);assert(count==1)
for model=1,4 do
 rig.crossbow_fitted=model
 render(pawn,'loaded',nil,front,rear,1,up)
 local writes=visual.writes;local point=visual.localpos;local n=nocks[model]
 near(point.X,n[1]+n[4]);near(point.Y,n[2]+n[5]);near(point.Z-.65576171875,n[3]+n[6])
 -- Stale game-thread rail samples cannot feed back into the rendered child transform.
 render(pawn,'loaded',nil,v(80,90,12),v(22,54,-31),1,up)
 assert(visual.writes==writes and visual.parent==weapon and not visual.absolute)
end
rig.crossbow_fitted=1
render(nil,'empty');assert(visual.dead and actual.bVisible and actual.bCastHiddenShadow and not rig.crossbow_bolt)
-- Native release waits until the game Tick: late draw calls must not re-hide the queued shot.
pickup.crossbow_shot={pending=true};render(pawn,'loaded',hand,front,rear,1,up)
assert(count==1 and actual.bVisible)
pickup.crossbow_shot=nil
-- The real, flying bolt is separate from the preview even beside the weapon.
parent=nil;arrow.m_MovementComp.Velocity=v(3100,0,0)
render(pawn,'held',hand,front,rear,0,up);assert(actual.bVisible and count==2)
render(pawn,'empty',nil,front,rear,0,up);assert(not visual.dead and not visual.bVisible and actual.bVisible)
local polls=0
local get_component=pickup.crossbow_component
pickup.crossbow_component=function(...)polls=polls+1;return get_component(...)end
for _=1,30 do render(pawn,'empty',nil,front,rear,0,up) end
assert(polls==0);pickup.crossbow_component=get_component
-- Stock hidden meshes keep their original flags.
parent=pawn;arrow.m_MovementComp.Velocity=v(0,0,0);actual.bVisible=false
render(pawn,'held',hand,front,rear,0,up);render(nil,'empty')
assert(not actual.bVisible and actual.bCastHiddenShadow)
-- Dropping any pose argument retires the cosmetic, including after unequip.
actual.bVisible=true;render(pawn,'loaded',hand,front,rear,1,up)
render(pawn,'loaded',nil,nil,nil,1,up);assert(visual.dead and actual.bVisible)
-- A re-show by the reload montage and an inter-frame replacement must not expose two bolts.
local dispatched={}
pickup.runtime={IsVRReleasedCrossbowBolt=function(_,a)return dispatched[a] end}
pickup.runtime.IsVRWaitingCrossbowBolt=function()return false end
local first=arrow
local function loading()render(pawn,'loaded',nil,front,rear,1,up)end
loading();local instance=visual
actual.bVisible=true;actual.bCastHiddenShadow=true;loading();assert(not actual.bVisible and not actual.bCastHiddenShadow)
local secondMesh=mesh()
local second={m_MeshComp=secondMesh,m_MovementComp={Velocity=v(0,0,0)},GetAttachParentActor=function()return weapon end}
arrow=second;loading();assert(not actual.bVisible and not secondMesh.bVisible and instance==visual)
local issued=0
pickup.runtime.WasVRCrossbowReleaseIssued=function(_,serial)return serial==issued end
pickup.runtime.IsVRCrossbowRailPending=function(_,serial)return serial~=issued end
local shot={pawn=pawn,pending=true,serial=7,runtime=pickup.runtime}
pickup.crossbow_shot=shot;render(pawn,'handoff')
assert(instance.bVisible and not actual.bVisible and not secondMesh.bVisible)
render(pawn,'empty',nil,v(45,0,0),v(5,0,0),0,up)
near(instance.localpos.Z-.65576171875,nocks[1][3]+nocks[1][6]);assert(instance.bVisible and instance.parent==weapon)
shot.issued=true;render(pawn,'empty',nil,front,rear,0,up)
assert(instance.bVisible and not secondMesh.bVisible)
second.GetAttachParentActor=function()return nil end;second.m_MovementComp.Velocity=v(1100,0,0)
pickup.runtime.IsVRWaitingCrossbowBolt=function(_,a)return a==second end
render(pawn,'empty',nil,front,rear,0,up)
assert(instance.bVisible and not secondMesh.bVisible)
-- Stock advances to the next actor before the gesture learns about the release.
issued=7;dispatched[second]=true;arrow=first
render(pawn,'empty',nil,front,rear,0,up)
assert(not instance.bVisible and secondMesh.bVisible and not actual.bVisible)
shot.issued=true;render(pawn,'held',hand,front,rear,0,up)
assert(instance.bVisible and not instance.parent and instance.absolute and secondMesh.bVisible and not actual.bVisible)
shot.pending=false
-- Point-blank completion may happen entirely between two preview frames.
local immediate={pawn=pawn,pending=true,serial=8,runtime=pickup.runtime}
pickup.crossbow_shot=immediate;render(pawn,'handoff');assert(instance.bVisible)
immediate.pending=false;issued=8;dispatched[first]=true
render(pawn,'empty',nil,front,rear,0,up)
assert(actual.bVisible and not instance.bVisible)
dispatched[first]=nil
-- Hit an NPC: a zero velocity by itself cannot turn the old projectile into ammo.
local npc={};parent=npc;loading();assert(actual.bVisible and actual.bCastHiddenShadow)
-- Holster after a failed repeat during pending must restore both saved flags and destroy the single node.
parent=pawn;arrow=first;loading();assert(not actual.bVisible)
pickup.crossbow_shot.pending=true;render(pawn,'empty',nil,nil,nil,0)
assert(actual.bVisible and actual.bCastHiddenShadow and instance.dead and not rig.crossbow_bolt)
pickup.crossbow_shot=nil;notched=false;loading();assert(not actual.bVisible and visual.bVisible);render(nil,'empty');assert(actual.bVisible)
""")
print("PASS: stock bolt mesh, left-hand orientation, native scale, slide/latch, roll, shadow, pending release, flight isolation and teardown")
