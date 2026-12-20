"""The portable bridge drawing uses its own ten original props and persistent ID."""
from pathlib import Path
import runpy

root = Path(__file__).resolve().parents[1]
extra = (root / "native/GothicVRBridge/Script/GothicVRExtraStations.as").read_text(encoding="utf-8-sig")
portable = (root / "native/GothicVRBridge/Script/GothicVRPortablePipe.as").read_text(encoding="utf-8-sig")
builder = runpy.run_path(str(root / "tools/build_easel_override.py"))
cell = "89e4adbc4148855c"
row = next(entry for entry in builder["CELLS"] if entry[1] == cell)
assert row[0] == "EUFL11H9SXUTXGFL63JNK0ZGW"
assert len(builder["ATTACHED"][cell]) == 9
assert len({pos for pos, bounds in builder["ATTACHED"][cell]}) == 9
bridge = extra.split("class AVRBridgeSketchStand :", 1)[1].split("namespace GothicVRExtraStations", 1)[0]
assert bridge.count('AddPiece(Root,Blocking,"/Game/') == 10
assert bridge.count("/SM_BambooStick_") == 6
assert bridge.count("/SM_Nail_01_") == 2
assert "MI_PaintersCave_Landscape_02.MI_PaintersCave_Landscape_02" in bridge
assert "Sketch.SetMaterial(0,Landscape)" in bridge
assert all(name not in bridge for name in ("WoodenStool", "CandleHolder", "Bottle_08"))
assert "SheetTransform()" in bridge and "Box.GetExtent().Z" in bridge
assert "Store.Data.CollectedEasels.Contains(Id)" in extra and "Id>=-3" in extra
assert "Hero.m_FollowCamera" in extra and "Verification.GetActor()==Candidate" in extra
assert "TargetFocused(Hero,Target)" in extra
print("Guarded bridge frame, its ten placements, save ID, HMD and second sight line verified")
