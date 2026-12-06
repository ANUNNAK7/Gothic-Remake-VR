"""Use the ordinary blade solver and its world-reload fixture for flesh contact."""
from pathlib import Path
import runpy


fixture = runpy.run_path(str(Path(__file__).with_name("test_weapon_world_reload.py")))
lua = fixture["lua"]
source = fixture["source"]
lua.execute(source[source.index("function pickup.prepare_blade_lodge"):source.index("local function update_contact")])
lua.execute("""
local v=engine_vec
local function xyz(x,y,z) return {x=x,y=y,z=z} end
local start,tip=xyz(1,0,0),xyz(61,0,0)
local old={a=xyz(-2,0,0),b=xyz(58,0,0),player=xyz(0,0,0)}
assert(Core.blade_thrust(start,tip,old,old.player,.016))
assert(not Core.blade_thrust(start,tip,old,xyz(3,0,0),.016)) -- walking, stationary hand
old.a.x=4; old.b.x=64
assert(not Core.blade_thrust(start,tip,old,old.player,.016)) -- withdrawal
old.a.x=1;old.b.x=61;old.a.y=-5;old.b.y=-5
assert(not Core.blade_thrust(start,tip,old,old.player,.016)) -- slash
local angled={a=xyz(-2,-2,0),b=xyz(58,-2,0),player=xyz(0,0,0)}
local advancing,cm=Core.tracked_thrust(start,tip,angled,angled.player,.016)
assert(advancing and cm==3)
assert(not Core.tracked_thrust(start,tip,angled,xyz(3,2,0),.016)) -- locomotion
assert(not Core.tracked_thrust(start,tip,angled,angled.player,.15)) -- tracking gap
angled.a=xyz(4,0,0);angled.b=xyz(64,0,0)
assert(not Core.tracked_thrust(start,tip,angled,angled.player,.016))
angled.a=xyz(1,-5,0);angled.b=xyz(61,-5,0)
assert(not Core.tracked_thrust(start,tip,angled,angled.player,.016))

rig.bow_pose=false;bodies={};wall=false;pickup.suspend_blade();equip()
local def={}
local carry={GetEquippedItemDefinition=function() return def end,GetItemVisual=function() return rig.source end}
pawn.GetCarryComponent=function() return carry end
local boneX=20
local mesh={GetBoneIndex=function(_,b) return b=='spine' and 1 or -1 end,
            GetSocketTransform=function() return transform(v(boneX,0,0)) end}
local actor={Mesh=mesh}
local body={actor=actor,mesh=mesh}
local confirmed,armor=false,false
local function inverse(_,t) return transform(v(-t.Translation.X,-t.Translation.Y,-t.Translation.Z)) end
km.InvertTransform=inverse
km.TransformDirection=function(_,t,p) return p end
km.InverseTransformLocation=function(_,t,p) return km:TransformLocation(inverse(nil,t),p) end
km.ComposeTransforms=function(_,a,b) return transform(km:TransformLocation(b,a.Translation)) end
pickup.runtime.PrepareVRBladeLodge=function(_,p,target,d,h,s,speed,thrust)
    assert(p==pawn and target==actor and d==def and s==7 and speed==3)
    return not armor
end
pickup.runtime.IsVRBladeLodgeConfirmed=function(_,target,s) return confirmed and target==actor and s==7 end
local blend,withdrawals
pickup.runtime.SubmitVRBladeHold=function(_,target,s,goal,depth)
    assert(target==actor and s==7 and goal.X and depth>=0 and depth<=1)
    blend=depth;return true
end
pickup.runtime.WithdrawVRBlade=function(_,target,s) assert(target==actor and s==7);withdrawals=true end
pickup.runtime.BladeLodgeBone='spine'
pickup.runtime.BladeLodgeLocalPoint=v(40,0,0)
pickup.runtime.BladeLodgeLocalNormal=v(-1,0,0)
local function begin()
    rig.lodge=pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(60,0,0)},7,3,true)
end
step();armor=true;begin();assert(rig.lodge==nil);armor=false
assert(not pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(23,0,0)},7,3,true))
-- The tip crossed this surface earlier in the frame and is already past it.
body.tip_sample=.95
local swept_tip=pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(23,0,0)},7,3,true)
assert(swept_tip and swept_tip.point.X>60)
body.tip_sample=nil
assert(pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(23,0,0)},7,3,false))
assert(not pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(5,0,0)},7,3,false))
begin();step();assert(rig.lodge and not rig.wall_active)
confirmed=true;step()
assert(rig.wall_active and not rig.weapon.visible and rig.stopped_weapon.visible and sent.a.X==5)
boneX=29;step();assert(sent.a.X>5 and sent.a.X<=10)
local desired=transform(v(-1,8,0));desired.Rotation={X=0,Y=0,Z=.3,W=.95}
local last=-1
for i=1,10 do
    contact.clock=contact.clock+.016
    local pose,keep=pickup.lodged_pose(rig.lodge,pawn,km,desired)
    if not keep then break end
    assert(pose.Rotation==desired.Rotation and pose.Translation.Y>6 and pose.Translation.Y<=8)
    if i>=4 then assert(pose.Translation.Y>=last) end
    last=pose.Translation.Y
end
assert(last>7.90)
for i=1,65 do step() end
assert(not rig.lodge and not rig.wall_active and rig.weapon.visible)
boneX=20;begin();step();wall=true;step()
assert(not rig.lodge and rig.wall_active and rig.stopped_weapon.visible) -- ordinary wall takes ownership
wall=false;pickup.suspend_blade();step()
begin();step();boneX=100;step();assert(not rig.lodge and not rig.wall_active)
boneX=20;begin();step();def={};step();assert(not rig.lodge)
begin();step();confirmed=false;step();assert(not rig.lodge and rig.weapon.visible)
-- A queued cosmetic event has no authority until native confirms its mark.
-- A living thrust has a separate presentation receipt before its damage.
local presenting=true
local reports=0
pickup.runtime.HasVRBladeEntry=function(_,target,s) return presenting and target==actor and s==7 end
pickup.runtime.EntryBone='spine'
pickup.runtime.EntryLocalPoint=v(40,0,0)
pickup.runtime.ReportVRBladeEntryDrawn=function(_,target,s)
    assert(target==actor and s==7 and rig.stopped_weapon.visible and not rig.weapon.visible)
    reports=reports+1
end
confirmed=false;boneX=20
rig.lodge=pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(65,0,0)},7,3,true,nil,nil,true)
assert(rig.lodge)
step()
assert(reports==1 and sent.b.X>=62 and sent.b.X<=71)
for i=1,3 do step() end
assert(reports==4 and sent.b.X>65 and not confirmed)
presenting=false;confirmed=true;step()
assert(rig.lodge and rig.lodge.entered and sent.b.X>=64)
pickup.suspend_blade();step();confirmed=false
body.corpse=true
local function corpse(strong,queued,p)
    return pickup.prepare_blade_lodge(pawn,actor,body,{ImpactPoint=v(p,0,0)},7,3,true,nil,nil,strong,queued)
end
assert(not corpse(true,false,60) and not corpse(false,true,60) and not corpse(true,true,23))
rig.lodge=corpse(true,true,60);assert(rig.lodge)
step();assert(not rig.wall_active)
confirmed=true;step();assert(rig.wall_active)
contact.clock=contact.clock+.06
local shallow,held=pickup.lodged_pose(rig.lodge,pawn,km,transform(v(1,5,0)))
assert(held and shallow)
local shallow_blend=blend
local deep,still=pickup.lodged_pose(rig.lodge,pawn,km,transform(v(12,5,0)))
assert(still and blend>shallow_blend and deep.Translation.Y<shallow.Translation.Y)
local outside,kept=pickup.lodged_pose(rig.lodge,pawn,km,transform(v(-3,0,0)))
assert(kept and outside and withdrawals)
for i=1,12 do
    local previous=outside and math.abs(outside.Translation.Y) or 0
    outside,kept=pickup.lodged_pose(rig.lodge,pawn,km,transform(v(-3,0,0)),.016)
    assert(not outside or math.abs(outside.Translation.Y)<=previous)
    if not kept then break end
end
assert(not kept and not outside)
mesh.SkeletalMesh={};step();assert(not rig.lodge and rig.weapon.visible)
body.corpse=false
confirmed=true;begin();step();world={};load_world()
assert(not rig.lodge and not rig.weapon)
""")
print("PASS: thrust versus withdrawal/locomotion, confirmation, moving bone, duration, wall and cancellation")

# Exercise the exact ordinary/finisher submission, including a rejected prepared
# visual. Neither branch may send a second stock strike to obtain confirmation.
from lupa import LuaRuntime
vm=LuaRuntime()
vm.globals().Core=vm.execute(source)
vm.execute("""
dialogue_input={};rig={};cfg={}
function live(obj) return obj~=nil end
local cls={}
uevr={api={find_uobject=function(_,name)
    if name:find('StringLibrary') then
        return {get_class_default_object=function() return {Conv_StringToName=function(_,s)return s end} end}
    end
    return cls
end}}
StructObject={new=function()return {} end}
pawn={}; actor={get_full_name=function()return 'Guard' end,is_a=function()return true end}
contact={clock=1,hand_motion={speed=3},swing={number=7,active=true,peak_speed=4,elapsed=.14,travel=.36,direction={x=0,y=0,z=-1}},
    motion={row={swing=7,direction='не определено'},right={x=1,z=0}}}
pickup={r={},l={},runtime={IsCorpse=function()return false end,
    QueueVRMeleeHit=function(_,p,a,h,t) assert(t.TagName=='Combat.Attack.Top');seq=seq..'H';return true end}}
pickup.inventory_bridge=function()return {IsVRFinishingTarget=function()return down end,
    TryVRFinishingHit=function()seq=seq..'F';return finish_ok and 1 or 2 end}end
pickup.prepare_blade_lodge=function(_,a,b,h,s,speed,thrust)
    assert(a==actor and s==7 and speed==3 and thrust);seq=seq..'P'
    if not armor then return {swing=s} end
end
""" + source[source.index("local direct_trial={"):source.index("local function request_contact_attack(")] + """
direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true
local function hit(ko,protected,armored)
    seq='';down=ko;finish_ok=not protected;armor=armored;rig.lodge=nil;contact.clock=contact.clock+1
    local event={swing=7}
    try_direct_trial(pawn,actor,{},event,{},true);try_direct_trial(pawn,actor,{},event,{},true)
    return seq,rig.lodge~=nil,event.direct_called
end
local seq1,ready,did=hit(false,false,false);assert(seq1=='PH' and ready and did)
seq1,ready,did=hit(false,false,true);assert(seq1=='PH' and not ready and did)
seq1,ready,did=hit(true,false,false);assert(seq1=='PF' and ready and did)
seq1,ready,did=hit(true,true,false);assert(seq1=='PF' and not ready and not did)
seq='';rig.lodge={actor=actor,tip_hold=true,started=contact.clock}
local repeat_event={swing=7}
assert(try_direct_trial(pawn,actor,{},repeat_event,{},true))
assert(seq=='' and not repeat_event.direct_called)
""")
print("PASS: one accepted stock strike or stock finisher; armor and protected targets never start a hold")
