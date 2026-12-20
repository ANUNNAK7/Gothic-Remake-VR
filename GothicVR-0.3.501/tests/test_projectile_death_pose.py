"""Guards around the bounded pose handoff after a matched physical projectile."""
from pathlib import Path

d = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
runtime = (d / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
damage = (d / "GothicVRBowDamage.as").read_text(encoding="utf-8-sig")
before = runtime.split("void ObserveProneProjectile(", 1)[1].split("void ProjectileDeathTick", 1)[0]
after = runtime.split("void ProjectileDeathTick()", 1)[1].split("void WakeCorpseContact", 1)[0]
assert damage.index("VR.ConsumeCrossbowDamage") < damage.index("VR.ObserveProneProjectile(Victim)")
assert damage.index("VR.ResolveBowDraw") < damage.index("VR.ObserveProneProjectile(Victim)")
assert damage.count("Super::Execute(") == 1
assert "OwnDownedPose(Target,Target.Mesh)" in before
assert after.index("if(!P.Target.IsDead())") < after.index("EnableDownedTorso") < after.index("WakeCorpseContact")
assert "P.Finishing && !P.Prepared && OwnDownedPose" in after
assert "DownedBodies[Slot].ReleasePoseTethers=DownedBodies[Slot].OwnPelvis" in after
assert "bool Carrying=P.ReleasePoseTethers" in runtime
assert "ProneProjectiles[I].Until=Now+1.25f" in after and "Now-P.DeadSince>=0.10f" in after
assert 'IsSimulatingPhysics(n"pelvis")' in after and "P.Mesh!=P.Target.Mesh" in after
assert "Finishing ? 2.4f : 0.35f" in before and "ProneProjectiles[I].Requested=true" in after
assert "SetActorLocation" not in after and "ApplyDamage" not in after
assert "ProneProjectiles.Empty();" in runtime.split("void SuspendOwner()", 1)[1]
print("PASS: verified projectile, confirmed death, one corpse handoff, bounded life and world cleanup")
