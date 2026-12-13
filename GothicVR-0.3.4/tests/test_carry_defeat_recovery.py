from pathlib import Path

source = (Path(__file__).resolve().parents[1] /
          "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
recover = source.split("void RecoveryTick()", 1)[1].split("void BodyLeanTick", 1)[0]
handoff = recover.split("if (T.IsDefeated())", 1)[1].split("continue;", 1)[0]
assert handoff.index("if (C.CarryRagdoll)") < handoff.index("RegisterBodyGetup(Entered,true)") < handoff.index("EndCarryRagdoll(T)") < handoff.index("LiveContacts.RemoveAt")
restore = source.split("if (W.CarryAttachmentOnly)", 1)[1].split("FVector At=T.CapsuleComponent", 1)[0]
for guard in ("W.Mesh.IsAnySimulatingPhysics()", "T.IsSitting()", "T.IsJumpProvidingForce()",
              "T.CharacterState.IsDoingAnyInteraction()", "IsValid(T.GetCurrentMontage())", "CapsuleFloor", "NavFloorForStrongRagdoll"):
    assert restore.index(guard) < restore.index("W.Mesh.SetRelativeLocation")
assert "!M.IsMovingOnGround()" not in restore  # The stock KO exit can have a supported capsule with movement disabled.
assert "T.GetBaseRotationOffset()" in restore and "MoveUpdatedComponent" not in restore
end = source.split("void EndCarryRagdoll(", 1)[1].split("UFUNCTION", 1)[0]
assert "T.IsDead()" in end and "T.IsDefeated()" not in end
assert "GameplayTag::End_Action_Ragdoll" in end
room = source.split("void DownedRecoveryTick(", 1)[1].split("bool OwnDownedPose(", 1)[0]
assert room.index("Now>=Hold.RoomDeadline") < room.index("Pending=true")
assert "Hold.ASC.RemoveActiveGameplayEffect(Hold.Effect)" in room
refresh = source.split("void RefreshDownedRecovery(", 1)[1].split("void DownedRecoveryTick(", 1)[0]
assert refresh.index("if (ActiveGrip)") < refresh.index("Until = Now")
assert "Target.HasGameplayTag(GameplayTag::Character_StayDefeated)" in refresh
print("PASS: live carry transfers to KO, owned stays finite, quest holds remain native")
