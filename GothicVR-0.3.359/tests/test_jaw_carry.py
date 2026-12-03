from pathlib import Path

scripts = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
head = (scripts / "GothicVRHeadReaction.as").read_text(encoding="utf-8")
runtime = (scripts / "GothicVRRuntime.as").read_text(encoding="utf-8")
jaw = head.split("void FreeCarriedJaw(", 1)[1].split("bool ReleaseDownedNeck(", 1)[0]
for guard in ('!Body.OwnPelvis', 'Body.Mesh!=Mesh', '!Mesh.IsSimulatingPhysics(n"head")',
              'Mesh.GetBoneIndex(JawBone)<0', '!Mesh.BoneIsChildOf(JawBone,n"head")',
              'Mesh.GetBoneMass(JawBone)<=0', 'Mesh.IsSimulatingPhysics(JawBone)) return'):
    assert jaw.index(guard) < jaw.index("Mesh.SetBodySimulatePhysics(JawBone,true)")
assert jaw.index("if (!Mesh.IsSimulatingPhysics(JawBone)) return;") < jaw.index("Body.OwnedSpine.Add(JawBone)")
assert "SetAllBodiesBelowPhysicsBlendWeight(JawBone,0.0f,false,true)" in jaw
assert "SetWorldLocation" not in jaw and "SetPhysicsLinearVelocity" not in jaw
assert "HeadReaction.FreeCarriedJaw(Target,DownedBodies[Slot])" in runtime
assert "SetBodySimulatePhysics(P.OwnedSpine[J], false)" in runtime
grab=runtime.split("if (PhysicalAnchor) ArmDrives[I].DownedGripBone=Bone;",1)[1]
facial=grab[:grab.index("if (Corpse || Down ||")]
assert all(s in facial for s in ('(Down || Corpse || Target.HasGameplayTag(GameplayTag::State_Ragdoll))',
    'Target.IsHuman()', 'StartsWith("face_")',
    'Mesh.BoneIsChildOf(Bone,n"head")','Mesh.IsSimulatingPhysics(n"head")','Bone=n"head"'))
assert "GripPoint=" not in facial and "SetBodySimulatePhysics" not in facial
assert grab.index('Bone=n"head"') < grab.index('H.GrabComponentAtLocation(Mesh, Bone, GripPoint)')
assert grab.index('H.GrabComponentAtLocation(Mesh, Bone, GripPoint)') < grab.index('CarryAnchorBone[I]=Bone')
print("PASS: optional jaw body ownership, independent facial blend and native pose handoff")
