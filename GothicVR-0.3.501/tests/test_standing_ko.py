"""354 leaves all new human knockouts on the native Gothic defeat path."""
from pathlib import Path

scripts = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
runtime = (scripts / "GothicVRRuntime.as").read_text(encoding="utf-8")
previous_module = (scripts / "GothicVRStandingKO.as").read_text(encoding="utf-8")
assert "StandingKO" not in runtime and "SetLeaderPoseComponent" not in previous_module
assert "RegisterGameplayTagEvent" not in previous_module and "UScriptWorldSubsystem" not in previous_module
print("PASS: stock defeat has no standing animation observer or pose driver")
