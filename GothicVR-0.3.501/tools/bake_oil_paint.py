"""Bake the linen ground and filbert bristle impression used by the easel."""
from pathlib import Path

import numpy as np
from PIL import Image


def palette_wood(output):
    # The original GothicVR palette artwork is supplied with AssetTools.
    from hashlib import sha256
    source = Path(__file__).with_name("PaletteWood.png")
    data = source.read_bytes()
    if sha256(data).hexdigest() != "167349ed991b994af6e2c496dfa2bc105719ac1c60109799b9989b01a4082fb8":
        raise ValueError("Invalid PaletteWood.png. Extract the complete GothicVR AssetTools archive.")
    (output / source.name).write_bytes(data)


def bake(output):
    output.mkdir(parents=True, exist_ok=True)
    palette_wood(output)
    rng = np.random.default_rng(378)
    y, x = np.mgrid[:768, :1024]
    warp = (x + .65*np.sin(y/137 + x/63) + .2*np.sin(y/39)) / 5.8
    weft = (y + .55*np.sin(x/111 - y/77) + .22*np.sin(x/53)) / 5.15
    over = np.cos(np.pi*warp)*np.cos(np.pi*weft)
    thread = (4.8 + 1.9*over)*np.cos(2*np.pi*warp) + (4.6 - 1.9*over)*np.cos(2*np.pi*weft)
    tone = thread + 1.4*np.sin(x/110+y/97) + rng.normal(0,.95,x.shape)
    linen = np.clip(np.array([217,203,175]) + tone[...,None],0,255).astype("uint8")
    Image.fromarray(linen).save(output/"Linen.png", optimize=True)

    y, x = np.mgrid[-1:1:96j,-1:1:192j]
    strand = y + .022*np.sin(4*x+2*y) + .010*np.sin(9*x+6*y)
    ridge = .5 + .5*np.sin(104*strand + 1.6*np.sin(23*strand))
    profile = 1 - (np.abs(x)**4 + abs(strand)**2)
    edge = np.clip(profile*5 + .58*(ridge-.5), 0, 1)
    rgb = np.clip(222 + 23*ridge + 8*np.sin(37*strand),0,255)
    alpha = 255*edge*(.78 + .19*ridge)
    brush = np.stack([rgb,rgb,rgb,alpha],axis=-1).astype("uint8")
    # Equal-pressure strokes and point impressions keep the original filbert.
    # Other rows run from a thin end to a full end in one uninterrupted pass.
    rows=[]
    progress=(x+1)*.5
    for level in range(1,16):
        radius=level/16+(1-level/16)*progress
        rounded=np.sqrt(np.clip(1-(np.maximum(0,np.abs(x)-.96)/.04)**2,0,1))
        coverage=np.clip((radius*rounded-np.abs(strand))*48+.2*(ridge-.5),0,1)
        alpha=255*coverage*(.78+.19*ridge)
        rows.append(np.stack([rgb,rgb,rgb,alpha],axis=-1).astype("uint8"))
    rows.append(brush)
    Image.fromarray(np.concatenate(rows,axis=0)).save(output/"OilBristles.png",optimize=True)

    # Across columns, separate bristle bundles break through as the brush empties.
    # Rows retain the width ratio used by the original tapered impression.
    pigment_rows=[]
    bundle=(.48+.34*np.sin(37*strand+.5*np.sin(4*x))+
            .18*np.sin(77*strand+np.sin(7*x)))
    lipid=np.clip(210+36*ridge+8*np.cos(31*strand)+2*np.sin(42*x+37*y),0,255)
    for row in rows:
        silhouette=np.clip(row[...,3].astype(float)/(255*(.78+.19*ridge)),0,1)
        impressions=[]
        for column in range(8):
            fill=column/7
            gaps=np.clip(2.7*(bundle-.42+.57*fill),0,1)
            coverage=silhouette*((.07+.08*fill)+(1-.07-.08*fill)*gaps)
            alpha=np.clip(255*coverage*(.94+.06*ridge),0,255)
            impressions.append(np.stack([lipid,lipid,lipid,alpha],axis=-1).astype("uint8"))
        pigment_rows.append(np.concatenate(impressions,axis=1))
    Image.fromarray(np.concatenate(pigment_rows,axis=0)).save(output/"OilPigment.png",optimize=True)


if __name__ == "__main__":
    bake(Path(__file__).resolve().parents[1]/"content/GothicVRPainting")
