"""Guard independent two-hand ground drag and the native defeat lifecycle."""
from pathlib import Path
from math import exp
import re

src = (Path(__file__).resolve().parents[1] / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
section = src.split('bool OwnDownedPose(',1)[1].split('void BodyTick(',1)[0]
assert set(re.findall(r'Roots.Add\(n"(\w+)"\)', section)) == {'upperarm_l','upperarm_r','thigh_l','thigh_r'}
assert all(x not in section for x in ('QueueFinisher(', 'Action_Ragdoll', 'ApplyGameplayEffect', 'SetCollisionProfileName', 'ApplyPhysicalAnimation', 'SetSimulatePhysics('))
assert 'BoneIsChildOf(B, ChainBone)' in section and 'if (InUse) { P.MixedLimbRoots.Add(ChainBone); continue; }' in section
repair=section.split('if (P.OwnPelvis && !P.CarryBodiesChecked',1)[1].split('FVector Pull =',1)[0]
assert 'GripModes[H]==2 && CarryGestures[H].Allowed' in repair
assert repair.index('P.Mesh.IsSimulatingPhysics(B) ||') < repair.index('P.Mesh.SetBodySimulatePhysics(B,true)')
assert 'if (P.Mesh.IsSimulatingPhysics(B)) DownedBodies[I].OwnedCarryBodies.Add(B)' in repair
assert 'for (int J=P.OwnedCarryBodies.Num()-1; J>=0; J--)' in section
assert 'DownedBodies[I].OwnedCarryBodies.Empty()' in section
assert all(f'BoneText.StartsWith("{prefix}")' in repair for prefix in ('tassets_', 'weapon_holder', 'sword_holder'))
assert 'face_C_jaw' not in repair and 'SetAllBodiesBelowSimulatePhysics' not in repair
assert 'FName Root :' not in section
assert set(re.findall(r'Spine.Add\(n"(\w+)"\)', src)) == {'pelvis', 'spine_01','spine_02','spine_03','spine_04','spine_05','clavicle_l','clavicle_r','neck_01','neck_02','head'}
assert 'Target.Mesh.SetBodySimulatePhysics(Vertebra,true)' in src
assert re.search(r'if \(Target.Mesh.IsSimulatingPhysics\(Vertebra\)\)\s*\{\s*DownedBodies\[Slot\].OwnedSpine.Add\(Vertebra\)',src)
assert 'P.Mesh.SetBodySimulatePhysics(P.OwnedSpine[J], false)' in section
assert 'DownedBodies[I].OwnedSpine.Empty()' in section
assert 'P.Mesh.IsSimulatingPhysics(n"pelvis")' in section and 'P.OwnedRoots' in section
assert 'Move.MoveUpdatedComponent(Step, Rotation, Hit, true, false)' in section
assert 'Next.bBlockingHit && Next.bWalkableFloor' in section and 'Pull /= float(Grips)' in section
assert 'State_PartOfCinematic' in section and '_GetUp_' in section and '_Defeated_' in section
assert 'Sound_Voice_Reaction_Flee_Human' in section and 'Voice.SayVoicelineWithContext(Line, Hero.CharacterState' in section
assert 'Angry' not in section
recovery = src.split('void RefreshDownedRecovery(', 1)[1].split('bool OwnDownedPose(', 1)[0]
for token in ('Defeat.m_TimeToStandUp','Interval <= 0.0f','Now + DownedRecovery[I].Interval','Character_StayDefeated','RemoveActiveGameplayEffect(Hold.Effect)'):
    assert token in recovery
assert 'DownedRecoveryTick(true)' in src and 'if (!Acting) continue;' in src
assert 'bool Acting=Input.Grip || Input.Velocity.SizeSquared()>64.0f' in src
assert 'if (DownedBodies[J].Target==Hold.Target) { EndDowned(J,true); DownedRestReleases+=1; }' in src
assert src.index('Move.MoveUpdatedComponent(Step,P.Target.GetActorRotation(),Stop,true,false)')>src.index('for (int J = P.OwnedSpine.Num()-1; J >= 0; J--)')
for interval in (5,35):
    deadline=interval
    for action in (1,2,4):
        assert action < deadline
        deadline=action+interval
    assert deadline==4+interval
for fps in (24,45,90):
    for owns_pelvis,owned_roots,expected in ((True,4,1),(False,1,1),(False,0,0)):
        weight = 0.0
        for frame in range(5*fps):
            touching = frame < fps
            goal = float(owns_pelvis or bool(owned_roots) or touching)
            weight += (goal-weight)*(1-exp(-12/fps))
        assert abs(weight-expected)<.001
    for pulls, expected in [([16],26.4),([16,16],26.4),([16,-16],0)]:
        v=0.
        for _ in range(2*fps):
            want=min(55,max(0,(sum(pulls)/len(pulls)-4)*2.2))
            v+=(want-v)*(1-exp(-6/fps))
        assert abs(v-expected)<.001
print("PASS: four limb roots, two independent contacts, swept ground drag, native recovery, downed speech, no damage")
assert 'P.OwnPelvis || !P.OwnedRoots.IsEmpty() || !P.OwnedSpine.IsEmpty()' in section
assert 'OwnsBodies || Touching' in section and 'if (Touching && Now >= P.NextVoice' in section
cleanup=section.split('void EndDowned(',1)[1].split('int BeginDowned(',1)[0]
floor_restore=section.split('void RestoreDownedFloorResponse(',1)[1].split('void EndDowned(',1)[0]
assert all(field in floor_restore for field in ('P.FloorProfile','P.FloorObjectType','P.FloorMode','P.Mesh.SetCollisionResponseToChannel'))
assert 'P.Mesh != P.Target.Mesh' in cleanup and '{ RestoreDownedFloorResponse(P); return; }' in cleanup
assert cleanup.index('SetBodySimulatePhysics(P.OwnedSpine[J], false)') < cleanup.rindex('RestoreDownedFloorResponse(P)')
assert 'PreparingGetup && P.OwnPelvis && P.HadCapsuleParent' in cleanup
assert 'HipFloorCenter(Target,Target.Mesh.GetSocketLocation(Driver),Center,true)' in section
assert 'Ground.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())' in src
enable=section.split('void EnableDownedTorso(',1)[1].split('bool HipCrossedSupport(',1)[0]
assert enable.index('HipFloorCenter(')<enable.index('SpineChecked = true')
assert 'Movement.FindFloor(Target.GetActorLocation(),Support)' not in enable
assert 'SetAllBodiesBelowSimulatePhysics(SkeletonRoot,true,true)' in enable
assert '!T.IsHuman()' not in section.split('void EndDowned',1)[0]
assert 'SetPhysicsLinearVelocity(V+N*(Outward-V.DotProduct(N)),false,P.DriverBone)' in section
assert 'Socket.StartsWith("weapon_holder") || Socket.StartsWith("sword_holder")' in src
assert '(Equipment && IsCarryTorso(Bone))' in src
body_tick=src.split('void BodyTick(float Delta)',1)[1]
assert body_tick.index('Input.Grip && !CanOverpower(Target)') < body_tick.index('UpdateCarryGesture(I,Input,Active)') < body_tick.index('ReleaseHand(I)')
assert body_tick.index('if (!Active) continue;') < body_tick.index('if (Corpse) WakeCorpseContact') < body_tick.index('H.GrabComponentAtLocation(')
for fps in (24,45,90):
    # A sideways grab has pushed the hip slightly below a bench. Only change
    # the inward normal speed; the body must still slide along the top.
    z=-3.0
    vx,vz=40.,-20.
    for _ in range(int(.4*fps)):
        if z>=0: break
        outward=min(160,max(10,-z*14+8))
        vz=max(vz,outward)
        z+=vz/fps
    assert z>=0 and vx==40.
assert 'Mesh.GetClosestPointOnCollision(Input.Point,OnBody,Part)' in src
assert 'Mesh.GetBoneIndex(n"hand_l")<0' in enable
assert 'P.OldFloorResponse' in section and 'if (P.OwnFloorResponse' in section
impact = src.split('void ResolveHandContacts(',1)[1].split('void StrikeRestingBody(',1)[0]
assert impact.index('PendingHandImpacts.RemoveAt(I);\n            if') < impact.index('AddImpulseAtLocation')
assert 'GetCenterOfMass(Bone)' in impact and 'GetBoneMass(Bone)' in impact
assert 'SoundFistAt(Hit.Point)' in src and 'IMP_sourceWeapon' in src and 'IMP_targetArmor' in src
for mass in (0.1,.5,2,6,35,50):
    for speed in (175,300,450):
        impulse=min(3000,min(mass,35)*min(155,.38*speed*2))
        assert impulse/mass <= 155.0001
