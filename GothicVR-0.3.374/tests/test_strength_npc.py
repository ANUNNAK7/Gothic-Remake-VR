"""Guard the native paths exercised on a live Build106 guard in the 333 probes."""
from pathlib import Path

runtime = (Path(__file__).resolve().parents[1] /
           "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")


def method(signature):
    start = runtime.index(signature)
    return runtime[start:runtime.index("\n    }", start)]


hit = method("void FistTick()")
assert hit.count("GothicGAS::ApplyDamageTo(") == 1
assert "!InAir && FistLaunch && HandStrength > 90.0f" in hit
assert "bool FistLaunch = !Hit.TorchStrike && Hit.PalmLaunchSpeed<=0;" in hit
assert "CanStrongRagdoll(Target) && CanOverpower(Target)" in hit
assert hit.index("GothicGAS::ApplyDamageTo(") < hit.index("Target.GetHealthAttribute() < Before") < hit.index("QueueFaceLaunch(")
assert "HandStrength >= 100.0f && Input.Grip && Pull.Z >= 12.0f" in method("bool LiveContactRagdoll(")
assert "HandStrength < 100.0f" in method("void ReleaseStrongBody(")

# A relative change in effective throwing mass is applied once to the whole body.
tick = method("void StrongBodyTick(")
assert 'FlightDriver(T,Hit.PalmLaunchSpeed<=0)==n"None"' in tick
assert 'if (Hit.PalmLaunchSpeed<=0)' in tick
assert "Hero.CharacterState.GetStrengthAttribute(-1.0f)-T.CharacterState.GetStrengthAttribute(-1.0f)" in tick
assert "0.50f + 0.90f*Advantage/(Advantage+40.0f)" in tick
assert tick.index("BodyReleases[I] = Empty") < tick.index("ReleaseHand(I)") < tick.index("AddImpulseToAllBodiesBelow(Change,")
assert "Held[1-I] == T" in tick and tick.index("FName Driver=FlightDriver(T)") < tick.index("ReleaseHand(I)")
assert 'Driver==n"None"' in tick and "GetPhysicsLinearVelocity(Driver)" in tick
assert tick.index("EnableDownedTorso(T,Slot)") < tick.index("AddImpulseToAllBodiesBelow(Kick.") < tick.index("FaceLaunchCount += 1")

# Navigation geometry can authorize a ragdoll in place, while get-up/translation
# still require the original blocking-capsule checks.
assert "NavFloorForStrongRagdoll(" in method("bool RequestLiveRagdoll(")
assert "NavFloorForStrongRagdoll(" not in method("bool CapsuleFloor(")
assert "NavFloorForStrongRagdoll(" not in method("bool SupportedBodyStep(")
assert "NavFloorForStrongRagdoll(" not in method("void RestoreBuriedCapsule(")
floor = method("bool NavFloorForStrongRagdoll(")
for guard in ("MOVE_NavWalking", "ECC_PhysicsBody", "Hit.bStartPenetrating", "Hit.ImpactNormal.Z<0.7f",
              "Separation < -1.0f || Separation > 8.0f"):
    assert guard in floor, guard

recover = method("void RecoveryTick()")
assert "Hands[H].Grip && Now-Hands[H].Time<0.15f" in recover
assert "if (Holding) C.LastTouch=Now;" in recover
assert recover.index("LandingSurface(") < recover.index("EndCarryRagdoll(T)")
assert "GameplayTag::End_Action_Ragdoll" in method("void EndCarryRagdoll(")
assert method("void SuspendOwner()").index("EndCarryRagdoll(") < method("void SuspendOwner()").index("LiveContacts.Empty()")

print("PASS: face damage once, strict face and inclusive carry thresholds, one release impulse, NavWalking support and carry recovery")

gesture = method("void UpdateCarryGesture(")
for rule in ("Input.Goal-Hero.GetActorLocation()", "G.Serial!=Input.GripSerial",
             "Step.Size()>24.0f", "Input.Time-G.StartTime>0.22f", "G.Samples>=3",
             "Travel.Size()>=16.0f", "NewGrip.Allowed=IsCarryTorso(Input.Bone)"):
    assert rule in gesture, rule
body = method("void BodyTick(")
assert body.index("UpdateCarryGesture(I,Input,Active)") < body.index("LiveContactRagdoll(Target")
assert body.index("if (!CarryGestures[I].Allowed && !LocalLimb)") < body.index("H.SetTargetLocation(Goal)")
assert "!LocalLimb && !Palm && !Corpse && !Down" in body
assert "AddForceToAllBodiesBelow" not in body
assert "!CarryGestures[Hand].Allowed" in method("void ReleaseStrongBody(")
assert "if (!G.Allowed && IsCarryLimb(Input.Bone))" in gesture
assert body.index("Bone=NearBone; GripPoint=Surface") < body.index("CarryColliderAllowed(Input.Bone,Bone,") < body.index("H.GrabComponentAtLocation(Mesh, Bone, GripPoint)")
assert "StrongPull && IsCarryLimb(Requested) && IsCarryLimb(Collider)" in method("bool CarryColliderAllowed(")
limb = method("bool IsCarryLimb(")
for label in ("b_legup", "b_legdown", "b_ankle", "b_toe", "hand", "calf", "wing_01", "paw"):
    assert f'Bone==n"{label}_l"' in limb
for label in ("head", "jaw", "tail", "weapon", "hair"):
    assert label not in limb
