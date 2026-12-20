from pathlib import Path

source = (Path(__file__).resolve().parents[1] /
          "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
recover = source.split("void RecoveryTick()",1)[1].split("void BodyLeanTick()",1)[0]
thrown = source.split("void StrongBodyTick(",1)[1].split("for (int I = FaceLaunches",1)[0]
assert thrown.index("Held[1-I] == T") < thrown.index("AddImpulseToAllBodiesBelow") < thrown.index("ThrownFromCarry=true")
assert "LiveContacts[J].Target!=T || !LiveContacts[J].CarryRagdoll" in thrown
assert recover.index("if (Holding && C.ThrownFromCarry)") < recover.index("C.ThrownFromCarry=false") < recover.index("LandingSurface(")
assert "T.Mesh.GetCenterOfMass(Driver)" in recover
assert "if (!Settled) C.RestingCarrySince=-1" in recover
assert "Settled && (!C.ThrownFromCarry || Now-C.RestingCarrySince>=2.0f)" in recover
assert "CanStand || Now-C.LastTouch>6.0f" in recover
capture = recover.index("C.ThrowLanding=FVector")
assert recover.index("Settled && C.ThrownFromCarry") < capture < recover.index("EndCarryRagdoll(T)")
assert "C.CarryStandingMesh==T.Mesh" in recover[:capture] and "(Center-Hip).Size2D()<45" in recover[:capture]
assert recover.index("RegisterBodyGetup(Standing,true)") < recover.index("EndCarryRagdoll(T)")
restore = recover.split("if (C.HasThrowLanding &&",1)[1]
assert restore.index("!T.Mesh.IsAnySimulatingPhysics()") < restore.index("PalmPathClear(T,At,Goal)")
assert restore.index("Math::Abs(Point.Z-Floor.Z)<10.0f") < restore.index("Move.MoveUpdatedComponent")
fix = restore.split("FVector Returned=", 1)[1].split("T.Mesh.SetRelativeLocation", 1)[0]
assert "C.SafeCapsule-At" in fix and "(C.SafeCapsule-Goal).SizeSquared()<9" in fix
assert "TransformVector(Residual)" in fix and "< -0.94f" in fix and "(WorldError+Returned).Size()" in fix
assert "T.Mesh.SetRelativeLocation(FVector(Base.X,Base.Y,Relative.Z))" in restore
print("PASS: committed live throw keeps Chaos active over settled contact; regrip and finite recovery")
