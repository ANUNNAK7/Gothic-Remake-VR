"""Regression contracts for incoming native arrow and bolt presentation."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = root / "native/GothicVRBridge/Script"
embedded = (src / "GothicVREmbeddedArrows.as").read_text(encoding="utf-8-sig")
for file, bolt in (("GothicVRArrowImpact.as", False), ("GothicVRCrossbow.as", True)):
    hook = (src / file).read_text(encoding="utf-8")
    impact = hook.split("bool CanAttachArrowOnHitActor_Scriptable", 1)[1].split("\n    }", 1)[0]
    assert impact.index("HitActor == VR.Hero") < impact.index("bool Allowed = Super::CanAttach")
    assert f"if (Allowed) VR.EmbeddedArrows.Observe(VR,this,HitActor,{str(bolt).lower()})" in impact
    assert "return Allowed" in impact
    bounce = hook.split("bool HasBouncingWhenHit_Scriptable", 1)[1].split("\n    }", 1)[0]
    assert "EmbeddedArrows" not in bounce

assert "A.GetAttachParentActor() != R.Hero" in embedded
assert "H.Previous.Contains(A)" in embedded
assert "GetAllActorsOfClass" not in embedded
assert "A.AttachTo" not in embedded and "M.Shaft.AttachTo" not in embedded
for operation in ("SetVelocity", "SetActorLocation", "ApplyDamage", "SetLifeSpan"):
    assert operation not in embedded
assert "M.Copy.AttachToComponent(Source,M.Bone,EAttachmentRule::KeepWorld)" in embedded
assert "M.Copy.AttachToComponent(Target,M.Bone" in embedded
assert "M.Copy.SetCollisionEnabled(ECollisionEnabled::NoCollision)" in embedded
assert "M.Copy.SetGenerateOverlapEvents(false)" in embedded
assert "M.Shaft.RootComponent.GetAttachSocketName()==M.Socket" in embedded
assert "M.Copy.DestroyComponent(M.Copy)" in embedded
assert "M.StockMesh.SetRenderInDepthPass(M.Depth)" in embedded
print("PASS stock embed/deflect decision, exact shaft provenance, non-colliding proxy and cleanup contracts")
