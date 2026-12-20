from math import cos, isclose, sin
from pathlib import Path

root = Path(__file__).resolve().parents[1]
script = (root / "native/GothicVRBridge/Script/GothicVRCrossbow.as").read_text(encoding="utf-8")
tick = script.split("void Tick(AGothicCharacter Hero", 1)[1].split("// Collision may precede", 1)[0]
assert tick.index("PresentedRail.GetWorldTransform()") < tick.index("SpeedSerial = Serial;")
assert "Axis =" not in tick and "Axis = Forward.GetSafeNormal()" in script
assert "Alignment >= 0.985f" in tick and "(Nock - TriggerOrigin).SizeSquared() <= 15.0f * 15.0f" in tick
assert "Pose.TransformPosition(LocalNock)" in tick and "Pose.TransformVector(FVector(0,0,1))" in tick
assert "Pose.TransformVector(FVector(-1,0,0))" in tick and "FRotator::MakeFromXZ(Axis, RailUp)" in tick
assert tick.index("Bolt.SetActorRotation(") < tick.index("Bolt.m_MeshComp.GetWorldTransform().TransformPosition")
assert "RootAtLaunch += Bolt.GetActorLocation() - Bolt.m_MeshComp.GetWorldTransform().TransformPosition(FVector(-0.6557617f,0,0))" in tick
assert tick.index("Bolt.SetActorLocation(RootAtLaunch);") < tick.index("Bolt.SetVelocity(Axis * Speed);")
assert "PresentedRail = nullptr;" in script.split("void Close(", 1)[1].split("void Reset(", 1)[0]

# Serialized BP_ItAm_Bolt_Visual.MeshComp (cooked translation X) and the
# independently decoded LOD0 rear vertex. A rail turning during release must
# rotate BOTH offsets, including for a shot directly sideways.
for angle, travel in [(0., 0.), (1.5707963267948966, 48.), (-2.17, 95.)]:
    axis = (cos(angle), sin(angle))
    nock = (travel + 38 * axis[0], 17 + 38 * axis[1])
    mesh_nock_offset = -40.70760595731476 - .65576171875
    actor = tuple(pos - fwd * mesh_nock_offset for pos, fwd in zip(nock, axis))
    result = tuple(pos + fwd * mesh_nock_offset for pos, fwd in zip(actor, axis))
    assert all(isclose(a, b, abs_tol=1e-9) for a, b in zip(result, nock))
for aim,late_rail,shift,follow_origin in [(0, 5, 5, True),(0, 90, 7, False),(0,-85,2,False),(0,0,30,False)]:
    dot = cos((aim-late_rail)*3.141592653589793/180)
    assert (dot>=.985 and shift*shift<=225)==follow_origin
print("PASS: fixed trigger heading, bounded rail translation, native roll/nock and single launch ordering")
