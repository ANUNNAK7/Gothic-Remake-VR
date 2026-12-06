from pathlib import Path

root = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
district = (root / "GothicVRLuteDistrict.as").read_text(encoding="utf-8")
assert "AreaTagOfLocation" not in district and "SameCamp" not in district
assert district.count("GetAllActorsOfClass(") == 1
assert district.index("if (Now < NextRefresh)") < district.index("GetAllActorsOfClass(")
assert "N.GetWorld() == Hero.GetWorld()" in district and "N != Hero" in district
assert "if (VRLuteInRange(Hero, N)" in district and "return VRLuteInRange(Hero, N)" in district
assert "const float RadiusCm = 1000.0f;" in district and "Candidates.Reset();" in district
assert "LineOfSight" not in district and "SphereOverlap" not in district
audience = (root / "GothicVRLuteAudience.as").read_text(encoding="utf-8")
assert "District.Refresh(Hero, Now)" in audience and ("District.InRange(Hero, N)" in audience or "VRLuteInRange(Hero, N)" in audience)
assert "District.Reset()" in audience
print("Strict ten-metre radius, no settlement override, throttled refresh and release checked")
