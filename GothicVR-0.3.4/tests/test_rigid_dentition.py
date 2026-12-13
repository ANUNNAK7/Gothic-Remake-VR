"""Regression for Build106 dental weights. No game, old installation or retoc is needed."""
from collections import Counter
import hashlib
import json
from pathlib import Path
import struct
import sys
import numpy as np

BUILD = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BUILD / "tools"))
from gpart_storage import load_geometry
from prepare_loose_jaws import rigid_dentition

parts = BUILD / "content/GothicVRPreparedParts"
models = json.loads((BUILD / "tools/player_assets_359.json").read_bytes())["models"]
hashes = json.loads((BUILD / "tools/loose_jaws_sha256.json").read_bytes())
records = {}
for path in parts.glob("Jaw*.gjaw"):
    assert hashlib.sha256(path.read_bytes()).hexdigest() == hashes[path.name]
    fields = path.read_text("utf16").split("!")
    records.update(zip(fields[1::2], fields[2::2]))


def read(key, zone):
    packed = key + "__" + ("head" if zone == "face" else zone)
    jaw = bytearray(ord(c) - 256 for c in records[packed.lower()])
    if zone == "face":
        data = (parts / "Faces" / (key + ".gface")).read_bytes()
        words = np.frombuffer(data, "<u2")
        size = int(words[5]) - 256
        jaw[18:] = (words[8:6 + size] - 256).astype("u1").tobytes()
        data = data[:2] + data[2 * (6 + size):]
    else:
        data = (parts / (packed + ".gpart")).read_bytes()
    return load_geometry(data), jaw


def verify(raw, jaw):
    offset, cursor = 7, 20
    count, = struct.unpack_from("<H", jaw, 18)
    assert count == struct.unpack_from("<H", raw, 4)[0]
    for _ in range(count):
        slot, cap, t, n = struct.unpack_from("<HBIH", raw, offset)
        attrs = np.frombuffer(raw, "<i2", n * 8, offset + 9).reshape(n, 8)
        offset += 9 + 20 * n
        triangles = np.frombuffer(raw, "<u2", t * 3, offset).reshape(t, 3)
        offset += t * 6
        size, = struct.unpack_from("<H", jaw, cursor)
        w = np.frombuffer(jaw, "u1", size, cursor + 2)
        cursor += 2 + size
        # The tooth crowns occupy the high V band on the human oral atlas.
        # This check is independent of the connected-island vote in the baker.
        if cap or size == 0 or np.ptp(attrs[:, 6:], axis=0).min() < 2000:
            continue
        if not (1500 <= t <= 3450 and np.ptp(attrs[:, :3], axis=0).max() < 1300):
            continue
        assert np.array_equal(w, rigid_dentition(attrs, triangles, w))
        tooth = triangles[(attrs[triangles, 7] >= 1060).all(axis=1)]
        assert len(tooth) >= 300
        assert np.all(np.ptp(w[tooth], axis=1) == 0)
        assert np.sum(w[tooth[:, 0]] == 0) > 100 and np.sum(w[tooth[:, 0]] == 255) > 100
        assert np.isin(w[tooth], [0, 255]).all()
        # Emulate accidental transfer from the other row, then bake again.
        broken = w.copy()
        changed = tooth[0, 0]
        broken[changed] = 255 - broken[changed]
        assert np.array_equal(rigid_dentition(attrs, triangles, broken), w)
        return True
    return False


counts = Counter()
seen = set()
for key, model in models.items():
    if model[1] != "human":
        continue
    for zone in ("head", "neck_01", "face"):
        if zone == "face" and not (parts / "Faces" / (key + ".gface")).exists():
            continue
        raw, jaw = read(key, zone)
        if raw[6] == 4:
            continue  # Distant surface without independent teeth.
        assert verify(raw, jaw), (key, zone)
        seen.add(key)
        counts[zone] += 1
assert counts == {"head": 370, "neck_01": 406, "face": 251} and len(seen) == 621
print(f"Verified both rigid dental rows on {sum(counts.values())} surfaces and {len(seen)} human models")
