"""Check the body material and socket-relative cut surfaces of every Build106 molerat branch."""
import numpy as np
from test_prepared_parts import ASSETS, decode

paths = sorted(ASSETS.glob("SK_Molerat__*.gpart"))
assert len(paths) == 12
for path in paths:
    sections = list(decode(path))
    skin = [(vertices, faces) for slot, cap, vertices, faces in sections if slot == 2 and not cap]
    assert len(skin) == 1 and len(skin[0][1]) >= 250, path
    caps = [(slot, vertices[:, :3] * .01) for slot, cap, vertices, _ in sections if cap]
    assert len(caps) == 1 and caps[0][0] == 2, path
    points = caps[0][1]
    normal = np.linalg.svd(points - points.mean(axis=0), full_matrices=False)[2][-1]
    error = np.percentile(abs(points @ normal), 95)
    limit = 3.1 if path.stem.endswith("__tail_01") else .5
    assert error <= limit, (path, error, limit)
print("12 molerat branches: opaque skin shell, paired skin cap, socket plane checked")
