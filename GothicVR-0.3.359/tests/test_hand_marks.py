"""Verify hit-local ownership and the parameters of the cooked decal when the game is available."""
from pathlib import Path
import subprocess
import os

root = Path(__file__).resolve().parents[1]
code = (root / "native/GothicVRBridge/Script/GothicVRHandMarks.as").read_text(encoding="utf-8-sig")
assert "UDecalComponent::Create(Target)" in code and "AttachToComponent(Target.Mesh,Bone,EAttachmentRule::KeepWorld)" in code
assert "SetWorldLocationAndRotation(Point,Velocity.Rotation())" in code
assert "State.Marks[I].Bone==Bone" in code and ".LocalPoint.Distance(Local)<=3.5f" in code
assert "Hits+1,5" in code and "State.Marks.Num()>=8" in code
assert "Blood.HitBloodAmount=Previous;" in code and "SetBloodColor" not in code and "ClearBlood" not in code
retoc = Path(os.getenv("GOTHIC_RETOC", "retoc.exe"))
utoc = Path(os.getenv("GOTHIC_GAME_ROOT", ".")) / "G1R/Content/Paks/G1R-Windows.utoc"
if retoc.exists() and utoc.exists():
    listing = subprocess.check_output([retoc, "list", "--path", utoc]).decode("utf-8")
    path = "Assets/VFX/Particles/Magic/AdditionalResources/TransformAssets/Materials/Decals/MI_BloodDecal_02"
    key, = [line.split()[1] for line in listing.splitlines() if line.endswith("/" + path + ".uasset")]
    data = subprocess.check_output([retoc, "get", utoc, key])
    for field in ("MainColor", "SecondaryColor", "Alpha", "Roughness"):
        assert field.encode() in data and f'n"{field}"' in code
    assert b"FDeferredDecalPS" in data and b"T_BloodSpots_01" in data
    print("PASS: Build106 cooked deferred decal shader, spot texture and material parameter names")
print("PASS: bone-local capped patches and scoped blood amount")
