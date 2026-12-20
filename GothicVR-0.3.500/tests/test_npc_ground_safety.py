"""Guard all VR-authored character translations, including the second slide sweep."""
from pathlib import Path

runtime = (Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf8")
eligible = runtime.split("bool CanDisplaceBody(",1)[1].split("bool QueueBodyMotion(",1)[0]
assert eligible.index("!ForRagdoll && Target.IsPlayingRootMotion()") < eligible.index("Movement.IsMovingOnGround()")
motion = runtime.split("void BodyMotionTick(",1)[1].split("BodyMotions[I] = Motion;",1)[0]
down = runtime.split("void DownedTick(",1)[1].split("\n    }",1)[0]
for fn, step, call in ((motion,"SupportedBodyStep(Target,Movement,Step)","Movement.MoveUpdatedComponent(Step"),
                       (motion,"SupportedBodyStep(Target,Movement,Slide)","Movement.MoveUpdatedComponent(Slide"),
                       (down,"SupportedBodyStep(P.Target,Move,Step)","Move.MoveUpdatedComponent(Step")):
    assert fn.count(step) == fn.count(call)
    assert fn.index(step)<fn.index(call)
palm = runtime.split("void CommitPalmPush(",1)[1].split("\n    }",1)[0]
move = palm.index("Move.MoveUpdatedComponent(Step")
for guard in ("T.IsPlayingRootMotion()", "!NavFloorForStrongRagdoll(T,Move,At)",
              "!NavFloorForStrongRagdoll(T,Move,Dest,Step)", "Math::Abs(At-Dest)>4",
              "!SupportedBodyStep(T,Move,Step,true)"):
    assert palm.index(guard) < move
assert palm[:move].count("!PalmPathClear(T,T.GetActorLocation(),T.GetActorLocation()+Step)") == 1
supported = runtime.split("bool SupportedBodyStep(",1)[1].split("\n    }",1)[0]
assert "bool Palm=false" in supported and "Palm ? PalmPathClear(T,Start,Start+Step) : CapsulePathClear(T,Start,Start+Step)" in supported
assert supported.index("CapsuleFloor(T,M,Start+Step,B)") < supported.index("Palm ?")
path = runtime.split("bool PalmPathClear(",1)[1].split("\n    }",1)[0]
for guard in ("CapsuleTraceMultiForObjects", "ECC_Pawn", "ECC_PhysicsBody", "EObjectTypeQuery::Pawn", "ECR_Block"):
    assert guard in path
assert "Block,true,false)" in palm[move:]
nav = runtime.split("bool NavFloorForStrongRagdoll(",1)[1].split("\n    }",1)[0]
assert "C.GetWorldLocation()+Offset" in nav and "M.UpdatedComponent!=C" in nav
assert "if (C.HasSafeCapsule) RestoreBuriedCapsule(T,C.SafeCapsule)" in runtime
assert "RestoreBuriedCapsule(T,Anchor,true)" in runtime
assert "FVector ContactPoint=Input.Point" in runtime
anchor = runtime.split("if (PhysicalAnchor)", 1)[1].split("}", 1)[0]
assert "ContactPoint=TrackedAnchor" in anchor and "Input.Bone=CarryAnchorBone[I]" in anchor
assert "GripPathBlocked(Target,ContactPoint,Goal,Down,Wall)" in runtime
grip_path = runtime.split("bool GripPathBlocked(", 1)[1].split("void BodyTick(", 1)[0]
assert "SphereTraceMultiForObjects(From,To" in grip_path
assert "Cast<AVolume>(C.GetOwner())" in grip_path
assert "Mode!=2 && Mode!=3" in grip_path
assert grip_path.count("!=ECollisionResponse::ECR_Block") == 2
assert "if (Down) Types.Add" in grip_path
check = runtime.split("void RestoreBuriedCapsule(",1)[1].split("bool CanDisplaceBody(",1)[0]
for guard in ("Delta.Z>", "Delta.X*Delta.X+Delta.Y*Delta.Y","CapsuleFloor(T,M,Now","!CapsuleFloor(T,M,Anchor","!CapsulePathClear(T,Anchor","IsDead()","PartOfCinematic"):
    assert check.index(guard)<check.index("SetActorLocation")
def eligible_restore(dz,dx,dest_supported,occupied,current_supported):
    return 88<=dz<=350 and abs(dx)<=55 and dest_supported and not occupied and not current_supported
assert eligible_restore(120,20,True,False,False)
for args in ((25,20,True,False,False),(120,85,True,False,False),(120,20,False,False,False),
             (120,20,True,True,False),(120,20,True,False,True),(520,20,True,False,False)):
    assert not eligible_restore(*args)
print("PASS: live root motion, supported swept steps, handle clipping and bounded get-up rescue")

# Last queried pelvis remains the anchor during idle frames and tracking noise.
def trace_path(points, slope=0.0, solid=True):
    last = points[0]
    count=0
    for hip in points[1:]:
        if sum((b-a)**2 for a,b in zip(last,hip)) <= .25**2:
            continue
        count+=1
        before=last[2]-slope*last[0]
        after=hip[2]-slope*hip[0]
        if solid and before>=0>after:
            return True,count
        last=hip
    return False,count

assert trace_path([(0,0,10),(60,30,-8)])==(True,1)
assert trace_path([(0,0,10),(60,30,-8)],solid=False)==(False,1)
assert trace_path([(0,0,5),(50,20,-5)],slope=-.2)==(False,1)
assert trace_path([(0,0,10),(.05,.02,10)]*180)==(False,0)
assert trace_path([(i*.02,0,.5-i*.02) for i in range(65)])[0]
assert down.index('if ((Hip-P.LastSafeHip).SizeSquared()>0.0625f)') < down.index('if (HipCrossedSupport(')
assert '(!P.FollowBlocked || (Hip-P.BlockedFollowHip).SizeSquared()>1.0f)' in down
support=runtime.split('bool HipCrossedSupport(',1)[1].split('void DownedTick(',1)[0]
assert 'Ground.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())' in support
assert 'T.Mesh.GetCollisionResponseToChannel(Ground.GetCollisionObjectType())' in support

pelvis=down.split('if (P.OwnPelvis &&',1)[1].split('if (Grips > 0',1)[0]
assert "HipFloorCenter(P.Target,Hip,Anchor)" in pelvis and 'MoveUpdatedComponent(' not in pelvis
handoff=runtime.split('void EndDowned(',1)[1].split('int BeginDowned(',1)[0]
assert handoff.index('ReleaseHand(H)') < handoff.index('RegisterBodyGetup(P)') < handoff.index('SetBodySimulatePhysics')
assert 'P.OwnPelvis && P.HasSafeCapsule' not in handoff
begin=runtime.split('int BeginDowned(',1)[1].split('void EnableDownedTorso(',1)[0]
assert 'RegisterBodyGetup(P)' in begin and 'GetupWatches.RemoveAt' not in begin
watch=runtime.split('void GetupWatchTick()',1)[1].split('void RestoreBuriedCapsule(',1)[0]
assert watch.index('T.Mesh!=W.Mesh') < watch.index('M.MoveUpdatedComponent')
assert watch.index('W.Mesh.IsSimulatingPhysics(n"pelvis")') < watch.index('RestoreBuriedCapsule(T,Anchor,true)')
assert watch.index('GetupWatches[I].Placed=true;',watch.index('FHitResult Hit;')) < watch.index('M.MoveUpdatedComponent')
assert "GetClosestPointOnPhysicsAsset(Input.Point" in runtime and 'downed_grip_outside_body' in runtime
assert "RestoreBuriedCapsule(T,Entry,true)" in watch
assert watch.index('T.IsDefeated()')<watch.index('AlignStandingBody(T,M,I)')
assert watch.index('if (M.MovementMode==EMovementMode::MOVE_Falling) continue;')<watch.index('RestoreBuriedCapsule(T,Entry,true)')
alignment=runtime.split('void AlignStandingBody(',1)[1].split('void GetupWatchTick(',1)[0]
for token in ('Mesh.GetAttachParent()!=Cap','GetupWatches[Slot].StandingSamples<2','Upright=T.GetActorRotation()',
              'T.GetBaseTranslationOffset()','T.GetBaseRotationOffset()','Ground.GetCollisionResponseToChannel'):
    assert token in alignment
for token in ('T.IsJumpProvidingForce()', 'M.Velocity.SizeSquared()>4.0f', 'Now-GetupWatches[Slot].HoverStart<0.75f',
              'Center-GetupWatches[Slot].HoverOrigin', 'Gap<6.0f || Gap>80.0f', 'GetupWatches[Slot].HoverSettled=true'):
    assert token in alignment
for fps in (24,45,90):
    grounded_samples=0
    for frame in range(7*fps):
        defeated=frame<6*fps
        if defeated:
            grounded_samples=0
        elif frame%max(1,round(fps*.12))==0:
            grounded_samples+=1
    assert grounded_samples>=2
assert watch.index('GetScaledCapsuleHalfHeight()-W.HalfHeight')<watch.index('CapsuleFloor(T,M,Anchor,Gap)')
# Capsule touching a slope must account for its rounded bottom. At get-up the
# same foot position remains valid even when Gothic expands a crouched capsule.
for normal_z in (1., .86, .67):
    ground_z, radius, down_half, standing_half = 80.,30.,55.,90.
    anchor = ground_z + down_half + radius*(1/normal_z-1) + 2
    standing_center = anchor + standing_half-down_half
    sphere_height = standing_center-standing_half+radius-ground_z-2
    assert abs(sphere_height*normal_z-radius)<1e-8
