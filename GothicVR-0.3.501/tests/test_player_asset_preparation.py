"""Check public resource coverage and hash validation with a small synthetic staged model."""
import hashlib
import json
from pathlib import Path
import tempfile
import sys

TOOLS = Path(__file__).resolve().parents[1] / "tools"
sys.path.insert(0, str(TOOLS))
from prepare_player_assets import group_digest, verified

manifest = json.loads((TOOLS / "player_assets_359.json").read_text())
models = manifest["models"]
assert len(models) == 860
assert sum(s[2] for s in models.values()) == 11938
assert sum(s[1] == "human" for s in models.values()) == 627
assert len({s[0] for s in models.values()}) == len(models)
ancillary = manifest["ancillary"]
expected = {f"GothicVRPreparedParts/Joint{suffix}.png" for suffix in ("Color", "ORM", *(f"Pigment{n}" for n in range(1,7)))}
expected.update(f"{folder}/zzz_GothicVR{feature}_P.{suffix}" for folder,feature in [("wind","Wind"), ("GothicVREasels","Easels")] for suffix in ("pak", "ucas", "utoc"))
expected.update(f"GothicVRPainting/{suffix}.png" for suffix in ("PaletteWood","Linen","OilBristles","OilPigment"))
assert set(ancillary) == expected
assert hashlib.sha256((TOOLS / "PaletteWood.png").read_bytes()).hexdigest() == ancillary["GothicVRPainting/PaletteWood.png"]
assert len(json.loads((TOOLS/"face_detail_sha256.json").read_bytes())) == 251
assert len(json.loads((TOOLS/"loose_jaws_sha256.json").read_bytes())) == 64
with tempfile.TemporaryDirectory() as work:
    folder = Path(work)
    part = folder / "Digger__head.gpart"
    part.write_bytes(b"synthetic A")
    digest = hashlib.sha256(part.read_bytes()).digest()
    expected = hashlib.sha256(part.name.encode() + b"\0" + digest).hexdigest()
    assert group_digest(folder, "Digger", 2) is None
    assert group_digest(folder, "Digger", 1) == expected
    assert verified(part, digest.hex())
    part.write_bytes(b"synthetic B")
    assert group_digest(folder, "Digger", 1) != expected
    assert not verified(part, digest.hex())
print("PASS: 627 human and 233 creature meshes, 11938 local parts, file hashes and cached group checks")
