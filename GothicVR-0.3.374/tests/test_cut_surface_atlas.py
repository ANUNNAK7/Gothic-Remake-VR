"""Verify the shipped cut atlas, its lit data, and visible bone count in each cell."""
import hashlib
import json
from pathlib import Path
import tempfile

import numpy as np
from PIL import Image, ImageFilter

build = Path(__file__).resolve().parents[1]
import sys
sys.path.insert(0, str(build / "tools"))
from bake_cut_surface import main as bake

assets = build / "content/GothicVRPreparedParts"
manifest = json.loads((build / "tools/player_assets_359.json").read_text())["ancillary"]
with tempfile.TemporaryDirectory() as tmp:
    bake(Path(tmp))
    for name in ("JointColor.png", "JointORM.png", *(f"JointPigment{i}.png" for i in range(1,7))):
        raw = (Path(tmp) / name).read_bytes()
        if assets.is_dir():
            assert (assets / name).read_bytes() == raw
        assert hashlib.sha256(raw).hexdigest() == manifest["GothicVRPreparedParts/" + name]

    source = assets if assets.is_dir() else Path(tmp)
    albedo = Image.open(source / "JointColor.png").copy()
    for index, expected in ((1,2),(2,0),(3,1),(4,2)):
        # Tile 3 is the invertebrate surface, sample at the texture's real UVs.
        pigment=np.asarray(Image.open(source / f"JointPigment{index}.png"))
        sample=np.median(pigment[32:224,800:992],axis=(0,1))
        assert sample.argmax()==expected,(index,sample)
        if index==2: assert sample[1]>2*sample[2]-16
    orm = np.asarray(Image.open(source / "JointORM.png"))
assert albedo.size == (2048, 2048) and orm.shape == (2048, 2048, 3)
assert orm[:, :, 0].min() == 255 and orm[:, :, 2].max() == 0
assert 60 < np.percentile(orm[:, :, 1], 5) < 80 and 100 < np.median(orm[:, :, 1]) < 120
def islands(mask):
    remaining = set(zip(*np.where(mask)))
    groups = []
    while remaining:
        stack = [remaining.pop()]
        area = 0
        while stack:
            y, x = stack.pop()
            area += 1
            near = {(y+1,x), (y-1,x), (y,x-1), (y,x+1)} & remaining
            remaining -= near
            stack.extend(near)
        if area >= 10:
            groups.append(area)
    return sorted(groups)

for tile, count in enumerate([1, 2, 1, 0, 1, 2, 3, 1, 2, 2, 0, 2, 2]):
    x, y = (tile % 4) * 512, (tile // 4) * 512
    small = np.asarray(albedo.crop((x,y,x+512,y+512)).resize((100,100)))
    if tile==2:
        # Count cortical and cancellous tissue together. A central pore or
        # patch of marrow breaks up the light rim without splitting the bone.
        eligible=(small[:,:,0]>135) & (small[:,:,1]>86) & (small[:,:,2]>60)
    else:
        eligible=(small[:,:,1]>121) & (small[:,:,2]>106)
    mask = Image.fromarray(eligible.astype("uint8")*255)
    # Close one-pixel gaps in the cortical rim at downsampled resolution.
    closed = mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    bones = islands(np.asarray(closed)>0)
    assert len(bones) == count, (tile,bones)
    if tile in (1,5):
        assert bones[1] > bones[0] * 1.25, bones
def tile_pixels(tile):
    row,col=divmod(tile,4)
    return np.asarray(albedo)[row*512:(row+1)*512,col*512:(col+1)*512]

assert len({tile_pixels(i).tobytes() for i in range(16)})==16
for tile in (2,8,9,13,15):
    throat=tile_pixels(tile)
    inside=throat[342:345,250:253,0].mean()
    surrounding=throat[315:325,211:221,0].mean()
    assert inside+15<surrounding,(tile,inside,surrounding)
assert abs(orm[370:380,1832:1842,1].mean()-orm[1870:1880,1260:1270,1].mean())>2
print("16 distinct joint surfaces verified, including lit throat lumens, shell variation and local rebuild hashes")
