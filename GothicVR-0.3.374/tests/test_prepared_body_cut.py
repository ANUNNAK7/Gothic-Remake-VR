from pathlib import Path

root = Path(__file__).resolve().parents[1]
script = root / "native/GothicVRBridge/Script"
part = (script / "GothicVRSeveredPart.as").read_text(encoding="utf-8-sig")
runtime = (script / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
lua = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8-sig")

assert part.index("GothicVRPreparedParts::Build") < part.index("M.HideBoneByName")
assert part.index("!LooseBody.IsSimulatingPhysics()") < part.index("M.HideBoneByName")
assert "Originals[J].UnHideBoneByName" in part
assert "M.GetSkinnedAsset()==HiddenAssets[I]" in part
assert "CopyBranch" not in part
assert "Inside(Mesh,Bone,Previous)" in part and "Inside(Mesh,Previous,Bone)" in part

cosmetic = runtime.split("bool QueueVRCorpseBladeCut(", 1)[1].split("void DetachBladePart(", 1)[0]
for guard in ("!T.IsDead()", "T.IsDead()", "IsSword", "Cuts.ContainsBranch", "Pending.Swing==Swing"):
    assert guard in cosmetic
for effect in ("QueueFinisher", "DamageCalls", "WitnessRevision", "ApplyGameplayEffect"):
    assert effect not in cosmetic
detach = runtime.split("void DetachBladePart(", 1)[1].split("void FinishWitnessTick()", 1)[0]
assert detach.index("!Loose.InitializeCut") < detach.index("Cuts.Joints.Add")
assert "Inside(Target.Mesh,CarryAnchorBone[I],Bone)" in detach
assert "AirReleasedGrip[I].GripSerial=CarryGestures[I].Serial" in detach
assert "not (body and body.corpse) and request_contact_attack" in lua
print("Prepared body cuts: atomic masking, corpse-only queue, no duplicate gameplay effects, selective hand release")
