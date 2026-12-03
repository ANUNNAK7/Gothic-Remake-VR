"""Check ownership and the transition from a short standing recoil to a downed neck."""
from pathlib import Path

script = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
head = (script / "GothicVRHeadReaction.as").read_text(encoding="utf-8-sig")
runtime = (script / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
release = head.split("bool ReleaseDownedNeck(", 1)[1].split("int Applied=", 1)[0]
assert 'Body.OwnedSpine.Contains(n"head")' in release
assert 'Active.RemoveAt(I)' in release
assert 'Mesh.GetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic)' in release
assert all(f'Chain.Add(n"{bone}")' in release for bone in ("neck_01", "neck_02", "head"))
assert "Body.PassiveNeck,1.0f" in release
strike = runtime.split("void StrikeRestingBody(", 1)[1].split("SoundFistAt", 1)[0]
assert strike.index("OwnDownedPose(") < strike.index("HipFloorCenter(") < strike.index("ReleaseDownedNeck(")
end = runtime.split("void EndDowned(", 1)[1].split("int BeginDowned(", 1)[0]
assert end.index("P.Target.IsDead()") < end.index("P.PassiveNeck,0.0f") < end.index("P.OwnedSpine.Num()")
print("PASS: supported neck ownership, full head blend, stock ragdoll handoff and get-up cleanup")
