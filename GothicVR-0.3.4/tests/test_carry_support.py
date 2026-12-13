"""Check ownership transfer of the second torso constraint and combat eligibility."""
from pathlib import Path

source = (Path(__file__).resolve().parents[1] /
          "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
body = source.split("void BodyTick(", 1)[1].split("\n    }", 1)[0]
release = source.split("void ReleaseHand(", 1)[1].split("\n    }", 1)[0]
eligibility = source.split("int VRGripDisposition(", 1)[1].split("\n    }", 1)[0]
support = body.split("if (TorsoTurn && Held[1-I]==Target && CarryTurn[1-I])", 1)[1].split("if (TorsoTurn)", 1)[0]
assert "TorsoTurn=false" in support and "CarrySupport[I]=true" in support
assert "continue;" not in support
assert body.index("Held[1-I]!=Target") < body.index("H.GrabComponentAtLocationWithRotation")
assert "if (CarrySupport[I])" in body and "GetClampedToMaxSize(12.0f)" in body
assert "CarrySupport[I]=false" in release and "SetLinearStiffness(2400.0f)" in release
assert "HandStrength<100.0f || !CarryStateSafe(Target)" in eligibility
print("PASS: two torso constraints, one angular owner, release transfer and guarded combat eligibility")
