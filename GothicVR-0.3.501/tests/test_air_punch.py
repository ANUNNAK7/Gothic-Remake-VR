"""Verify the entry points and exclusions for the Build106 airborne strike fixture."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
def method(declaration):
    return src.split(declaration, 1)[1].split("\n    }", 1)[0]

gate = method("bool CanOverpower(")
assert "Opponent>=0" in gate and "GetStrengthAttribute(-1.0f)>=Opponent" in gate
air = method("bool AirPunchEligible(")
for requirement in ("HandStrength<100", "Hit.TorchStrike", "Hit.OpenPalm", "Hit.PalmLaunchSpeed>0",
                    "!CanOverpower(T)", "FlightDriver(T)", "MOVE_Falling", "GetClosestPointOnCollision"):
    assert requirement in air
launch = method("void LaunchAirPunch(")
assert launch.index("ReleaseHand(Other)") < launch.index("AddImpulseToAllBodiesBelow")
assert "GothicGAS::ApplyDamageTo" not in launch and "ObserveBodyFlight(T,Now)" in launch
assert "LaunchAirPunch" not in method("void SlapTick(")
assert "WasAirPunchRelease(I,Target,Input.GripSerial)" in method("void BodyTick(")
assert "WasAirPunchRelease" in (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
print("PASS: airborne-only launch, actual strength comparison, release latch and unchanged slap path")
