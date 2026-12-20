"""Check printed page bounds against the measured source atlas inventory."""
from pathlib import Path
import json

version = Path(__file__).resolve().parents[1]
rows = json.loads((version / "tests/fixtures/image_bounds.json").read_text())
script = (version / "native/GothicVRBridge/Script/GothicVRHandDocument.as").read_text(encoding="utf-8-sig")
for row in rows:
    width, height = row["size"]
    x, y, r, b = row["ink"]
    left, top, right, bottom = row["keep"]
    assert 0 <= left <= x < r <= right <= width
    assert 0 <= top <= y < b <= bottom <= height
    measured = f'Address.EndsWith("/Writings/{row["name"]}")'
    assert (measured in script) == row["use"]

assert len(rows) == 87 and sum(row["use"] for row in rows) == 31
assert "WideImages ? 2 : 1" in script
assert "FineBook=Book && (!PreserveStock || Store.ReadInkColor(StyleKey())==3)" in script
assert script.count("StyleKey(),StockBook && FineBook ? 3 : WideImages ? 2 : 1")==2
assert "if(FineBook){" in script and "EStretch::UserSpecified" in script
print("passed image coverage and lossless trim for all 87 original printed textures")
