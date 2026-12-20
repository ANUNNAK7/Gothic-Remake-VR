"""Static contract for the Lua/AS boundary. Real character travel is tested in Build106."""
from pathlib import Path

scripts = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
runtime = (scripts / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
motion = (scripts / "GothicVRLocomotion.as").read_text(encoding="utf-8-sig")


def method(source, declaration):
    start = source.index("{", source.index(declaration))
    level = 1
    for pos in range(start + 1, len(source)):
        level += (source[pos] == "{") - (source[pos] == "}")
        if not level:
            return source[start + 1:pos]
    raise AssertionError("Unclosed method " + declaration)


roll = method(runtime, "void QueueVRRoll(FVector WorldDirection)")
sprint = method(runtime, "void QueueVRSprint(bool Pressed)")
for callback in (roll, sprint):
    assert "Hero." not in callback and "ReadyForActivation" not in callback
    assert "InputID(" not in callback and "OnMontageStarted" not in callback
assert "GetSafeNormal2D" in roll and "IsNearlyZero" in roll
assert roll.index("VRRolling") < roll.index("VRLocomotion.Direction=")
assert roll.index("VRLocomotion.RollRequested") < roll.index("VRLocomotion.Direction=")
for retired in ("QueueVREvade", "OnVREvadeMontage", "VRDodging", "TaskDodge", "UGA_Dodge", '"_Dodge_"'):
    assert retired not in runtime and retired not in motion
assert "Skill_Acrobatics_Trained" in method(runtime, "bool VRCanRoll() const")
assert "UFUNCTION(BlueprintCallable)\n    bool VRCanRoll() const" in runtime
tick = method(runtime[runtime.index("class AGothicVRRuntime :"):], "void Tick(float DeltaSeconds)")
assert tick.index("if (!Ready())") < tick.index("VRLocomotion.Tick(this)")
assert "VRLocomotion.Reset(this,true)" in method(runtime, "void SuspendOwner()")
assert "VRLocomotion.Reset(this,false)" in method(runtime, "void SubmitHeartbeat(")

dispatch = method(motion, "void Tick(AGothicVRRuntime Runtime)")
assert dispatch.index("!Runtime.VRCanRoll()) RollRequested=false") < dispatch.index("TaskRoll(")
assert dispatch.index("Hero.CanDodgeNow()") < dispatch.index("TaskRoll(")
assert dispatch.index("OnMontageStarted.AddUFunction") < dispatch.index("ReadyForActivation()")
assert dispatch.index("ReadyForActivation()") < dispatch.index("OnMontageStarted.Unbind")
assert "IsAbilityActive(UGameplayAbilityRoll::StaticClass())" in dispatch
assert 'Contains("_Roll_")' in method(runtime, "void OnVRRollMontage(")
assert "EAbilityInputID::SprintAction" in dispatch
assert "ReleaseInputID" in method(motion, "void Reset(")
for forbidden in ("SetActorLocation", "SetActorRotation", "SetControlRotation",
                  "LaunchCharacter", "AddLooseGameplayTag", "RemoveAllWarpTargets"):
    assert forbidden not in motion
guide = method(motion, "void GuideMotion(")
assert "ExtractRootMotionFromAnimation" in guide and "Hero.GetActorLocation()" in guide
assert "RemoveWarpTarget" in method(motion, "void ClearMotion(")
print("PASS 397: trained roll only, game-thread dispatch, scoped montage and sprint ownership")
