"""Bake four local-space procedural joint patterns into one lit material atlas."""
from pathlib import Path

import numpy as np
from PIL import Image


def soften(x):
    a = np.clip(x, 0, 1)
    return a * a * (3 - 2 * a)


def mix(base, other, weight):
    return base * (1 - weight[..., None]) + np.asarray(other) * weight[..., None]


def tissue(tile, size):
    rng = np.random.default_rng(905 + tile)
    v, u = np.mgrid[:size, :size] / (size - 1) * 2 - 1
    r = np.hypot(u, v)
    brown = tile == 3
    def noise(grid):
        samples = Image.fromarray(rng.integers(0, 256, (grid, grid), dtype=np.uint8))
        return np.asarray(samples.resize((size, size), Image.Resampling.BICUBIC)) / 255.0 - .5

    broad, fine, small = noise(10), noise(45), noise(118)
    x, y = u + .10*broad, v + .08*noise(13)
    seeds = [(-.54,-.38),(.10,-.62),(.62,-.30),(.62,.27),(.32,.68),(-.28,.6),(-.68,.22),(-.16,-.02)]
    fields = np.array([np.hypot((x-a)*1.12, y-b) for a,b in seeds])
    group = fields.argmin(axis=0)
    ds = np.sort(fields,axis=0)
    direction = np.array([.42,-.8,1.8,-1.1,.2,1.4,-.17,2.1])[group]
    cross = x*np.cos(direction) + y*np.sin(direction)
    strand = (.5+.5*np.cos(172*(cross + .055*np.sin(5*y)+.070*broad)))**5
    fibers = strand*(.5+fine) + small*.7
    light = 34*broad + 20*fine + 16*fibers + np.array([-9,3,7,-5,9,-2,3,1])[group]
    base = np.array([143,46,48] if not brown else [113,78,46])
    rgb = base + light[...,None]*np.array([1.2,.56,.45])
    seam = np.exp(-((ds[1]-ds[0])/(.022+.014*small))**2) * soften(.44+1.6*broad+.45*fine)*.7
    rgb = mix(rgb, [208,134,128] if not brown else [186,137,80], seam)
    edge = soften((r+.025*broad-.90)/.075)
    rgb = mix(rgb,[86,22,32] if not brown else [64,42,27],edge*.75)
    rough = 174 + 24*broad + 12*fine
    # Paired bones differ in size and position. Neck/tail use a small central
    # structure. Chitin has continuous patterned tissue and no bone islands.
    centers = [[(.055,-.035,.232,.203)], [(-.32,.08,.173,.155),(.18,-.21,.117,.141)],
               [(.04,.18,.148,.116)], []][tile]
    for a,b,w,h in centers:
        angle = np.arctan2(y-b, x-a)
        d = np.hypot((x-a)/w,(y-b)/h) + .05*np.sin(3*angle+.6) + .12*fine
        edge_bone = 1-soften((d-.96)/.07)
        inner = 1-soften((d-.59)/.17)
        pores = soften((small+fine*.55-.08)*5)
        core = np.array([167,105,82])+28*fine[...,None]-pores[...,None]*np.array([35,28,20])
        rim = np.array([214,184,155])+17*broad[...,None]+10*small[...,None]
        rgb = mix(rgb,mix(rim,core,inner),edge_bone)
        rough = rough*(1-edge_bone)+(202+fine*10)*edge_bone
    return np.uint8(np.clip(rgb,0,255)), np.uint8(np.clip(rough,0,255))


def main(root=None):
    size = 256
    atlas = np.zeros((2*size,2*size,3), dtype=np.uint8)
    orm = np.zeros_like(atlas)
    orm[:,:,0] = 255
    for i in range(4):
        ys = slice((i//2)*size,(i//2+1)*size)
        xs = slice((i%2)*size,(i%2+1)*size)
        atlas[ys,xs], orm[ys,xs,1] = tissue(i,size)
    if root is None:
        root = Path(__file__).resolve().parents[1] / "content/GothicVRPreparedParts"
    Image.fromarray(atlas).save(root/"JointColor.png")
    Image.fromarray(orm).save(root/"JointORM.png")


if __name__ == "__main__":
    main()
