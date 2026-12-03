from pathlib import Path

source = (Path(__file__).resolve().parents[1] /
          "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
body = source.split("void BodyTick(", 1)[1].split("\n    }", 1)[0]
resolve = body.split("!PhysicalAnchor && Target.Mesh.GetBoneIndex(Input.Bone)<0", 1)[1]
assert resolve.index("GetClosestPointOnPhysicsAsset") < resolve.index("UpdateCarryGesture")
assert "Input.Bone=CarryAnchorBone[I]" in body and "Target || NewSerial)) ReleaseHand(I)" in body
promotion = body.split("if (CarrySupport[I] && Held[I]==Target && Held[1-I]!=Target)", 1)[1]
assert promotion.index("Input.Point=TrackedAnchor") < promotion.index("ReleaseHand(I)")
assert "ArmDrives[I].DownedGripBone=Bone;" in promotion
assert 'BodyStatus="live_grip_outside_body"' in body
assert body.index("!CanOverpower(Target)") < body.index("UpdateCarryGesture(")
assert "CarryColliderAllowed(Input.Bone,Bone,CarryGestures[I].StrongPull)" in body
assert "Goal=Origin+(Goal-Origin).GetClampedToMaxSize(6.0f)" in body
print("PASS: body surface resolves before gesture, per-hand anchor survives transfer, lift restrictions persist")
