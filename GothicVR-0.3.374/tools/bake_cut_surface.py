"""Bake socket-local joint surfaces and their wetness into matching lit atlases."""
from pathlib import Path

import numpy as np
from PIL import Image


def soften(x):
    a = np.clip(x, 0, 1)
    return a * a * (3 - 2 * a)


def mix(base, other, weight):
    return base * (1 - weight[..., None]) + np.asarray(other) * weight[..., None]


def tissue(tile, size, reference):
    rng = np.random.default_rng(905 + tile)
    v, u = np.mgrid[:size, :size] / (size - 1) * 2 - 1
    r = np.hypot(u, v)
    brown = tile in (3,14)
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
    strand = (.5+.5*np.cos(235*(cross + .055*np.sin(5*y)+.070*broad)))**5
    fibers = strand*(.5+fine) + small*.7
    fibre_light=16 if brown else .25*reference["fibre_contrast"]
    light = 34*broad + 20*fine + fibre_light*fibers + np.array([-9,3,7,-5,9,-2,3,1])[group]
    base = np.array([108,22,32] if not brown else [85,51,32])
    if not brown:
        base=.86*base+.14*np.array(reference["mutton_srgb"])
    rgb = base + light[...,None]*np.array([1.2,.56,.45])
    seam = np.exp(-((ds[1]-ds[0])/(.022+.014*small))**2) * soften(.44+1.6*broad+.45*fine)*.7
    rgb = mix(rgb, [208,134,128] if not brown else [186,137,80], seam)
    edge = soften((r+.025*broad-.90)/.075)
    rgb = mix(rgb,[86,22,32] if not brown else [64,42,27],edge*.75)
    # Pools collect between fascicles; alternating wetter planes create moving
    # highlights under real lights without painting specular dots in albedo.
    pool=soften((.23-(ds[1]-ds[0]))*4+.55*broad+.3*fine)
    rgb=mix(rgb,[63,7,18] if not brown else [57,30,17],.34*pool)
    rough = 112 + 24*broad + 14*fine - 49*pool + 11*strand
    # Fine branching lines lie inside the groups and intermittently disappear
    # under the strands. Avoid a uniform grid or highlights baked into albedo.
    for sign in (-1, 1):
        spine = sign*(.44+.105*np.sin(3.1*y+tile*.43))+.038*broad
        dist = np.abs(x-spine)
        for root_y in (-.62, .08, .63):
            along = sign*(x-spine)
            fork = np.abs(y-root_y-.54*along-.15*np.sin(6*along))
            dist = np.minimum(dist,np.where((along>0)&(along<.29),fork*1.7,2.0))
        vein = np.exp(-(dist/(.006+.008*(fine+.5)))**2)*soften(.68+1.6*broad)
        rgb = mix(rgb,[61,16,30] if not brown else [57,34,24],.76*vein)
        rough -= 14*vein
    bone_mask = np.zeros_like(r)
    # Paired bones differ in size and position. Neck/tail use a small central
    # structure. Chitin has continuous patterned tissue and no bone islands.
    centers = [
        [(.055,-.035,.232,.203)],                             # upper arm
        [(-.32,.08,.181,.143),(.19,-.21,.099,.156)],          # forearm
        [(.00,.00,.185,.165)],                                # single cervical vertebra
        [],                                                    # chitin
        [(-.025,.015,.238,.218)],                            # proximal femoral joint
        [(-.13,-.11,.224,.19),(.42,.10,.079,.084)],           # lower hind limb
        [(-.24,.12,.12,.09),(.00,-.05,.10,.11),(.22,.14,.08,.10)],
        [(.035,-.01,.18,.156)],                              # tail
        [(-.175,-.06,.104,.158),(.175,-.06,.104,.158)],        # paired occipital articular surfaces
        [(-.146,-.015,.091,.119),(.146,-.015,.091,.119)],      # compact quadruped skull base
        [],                                                    # soft tissue offset from the joint
        [(-.26,.08,.115,.096),(.19,-.09,.145,.094)],           # distal wing articulation
        [(-.21,-.06,.174,.132),(.22,.14,.12,.099)],           # heel/ankle facet
        [(0,-.17,.155,.137)],                                 # quadruped cervical body
        [],                                                    # thin partitioned insect shell
        [(0,-.18,.13,.116)],                                  # swamp predator neck

    ][tile]
    for a,b,w,h in centers:
        w *= .86
        h *= .86
        angle = np.arctan2(y-b, x-a)
        d = np.hypot((x-a)/w,(y-b)/h) + .05*np.sin(3*angle+.6) + .12*fine
        if tile == 2:
            # One connected cervical cross-section. The small arch surrounds a
            # dark canal behind the vertebral body. The two processes join it.
            body = np.hypot(x/.168,(y-.055)/.116)
            arc = np.abs(np.hypot(x/.129,(y+.079)/.125)-.84)/.25
            process = np.hypot((np.abs(x)-.137)/.078,(y+.015)/.051)
            dorsal = np.hypot(x/.048,(y+.195)/.042)
            d = np.minimum.reduce([body,arc,process,dorsal]) + .12*fine
        edge_bone = 1-soften((d-.96)/.07)
        inner = 1-soften((d-.78)/.12)
        bone_mask = np.maximum(bone_mask,edge_bone)
        pores = soften((small+fine*.55-.08)*5)
        core = np.array([180,144,124])+20*fine[...,None]-pores[...,None]*np.array([24,17,14])
        rim = np.array([214,184,155])+17*broad[...,None]+10*small[...,None]
        rgb = mix(rgb,mix(rim,core,inner),edge_bone)
        rough = rough*(1-edge_bone)+(150+fine*16)*edge_bone
    if tile in (2,8,9,13,15):
        anterior=reference["jaw_forward_cm"]/reference["neck_span_cm"]
        width={2:.144,8:.17,9:.122,13:.19,15:.23}[tile]
        height={2:.106,8:.098,9:.087,13:.119,15:.083}[tile]
        lumen=np.hypot((x+.018)/width,(y-anterior)/height)+.10*fine
        cartilage=(1-soften((lumen-.92)/.17))
        rgb=mix(rgb,[139,62,70],cartilage)
        inside=1-soften((lumen-.62)/.21)
        rgb=mix(rgb,[43,8,17],inside)
        rough=rough*(1-cartilage)+(50+9*fine)*cartilage
        if tile in (2,8,9,15):
            root=np.hypot(x/(width*1.23),(y-anterior-.224)/.072)+.14*broad
            tongue=1-soften((root-.72)/.25)
            rgb=mix(rgb,[136,45,58]+np.stack([16*strand,7*fine,6*fine],axis=-1),tongue)
            rough=rough*(1-tongue)+(64+9*fine)*tongue
    if tile in (8,9):
        # The head separates at its base. Leave a small canal between paired
        # facets, with no ornament resembling an entire skull in cross-section.
        canal=np.hypot(x/(.083 if tile==8 else .064),(y+.025)/.11)
        rgb=mix(rgb,[53,17,25],1-soften((canal-.72)/.28))
        rough=np.where(canal<.8,84+fine*12,rough)
    if brown:
        pockets=[(-.36,-.18,.24,.31),(.28,-.34,.19,.25),(.19,.28,.30,.23)] if tile==3 else [
            (-.45,-.29,.17,.19),(-.08,-.28,.13,.25),(.33,-.19,.20,.25),(-.25,.25,.23,.19),(.20,.28,.15,.17)]
        for cx,cy,w,h in pockets:
            wall=np.hypot((x-cx)/w,(y-cy)/h)+.18*broad+.07*fine
            cavity=1-soften((wall-.75)/.27)
            lining=np.exp(-((wall-.96)/.105)**2)
            rgb=mix(rgb,[123,89,55],.65*lining)
            rgb=mix(rgb,[57,38,19] if tile==3 else [74,53,24],.82*cavity)
            rough=rough*(1-cavity)+(43 if tile==3 else 61)*cavity
        shell=soften((r-.78+.045*broad)/.12)
        rgb=mix(rgb,[103,68,34],shell*.72)
        rough=rough*(1-shell)+(129+12*fine)*shell
    return (np.uint8(np.clip(rgb,0,255)), np.uint8(np.clip(rough,0,255)),
            np.uint8(255*np.clip(bone_mask,0,1)))


def main(root=None,reference=None):
    if reference is None:
        import json
        reference=json.loads(Path(__file__).with_name("cut_reference_371.json").read_text())
    size = 512
    atlas = np.zeros((4*size,4*size,3), dtype=np.uint8)
    orm = np.zeros_like(atlas)
    bone = np.zeros(atlas.shape[:2],dtype=np.uint8)
    orm[:,:,0] = 255
    for i in range(16):
        ys = slice((i//4)*size,(i//4+1)*size)
        xs = slice((i%4)*size,(i%4+1)*size)
        atlas[ys,xs], orm[ys,xs,1], bone[ys,xs] = tissue(i,size,reference)
    if root is None:
        root = Path(__file__).resolve().parents[1] / "content/GothicVRPreparedParts"
    Image.fromarray(atlas).save(root/"JointColor.png")
    Image.fromarray(orm).save(root/"JointORM.png")
    # Compact variants share the red atlas's UVs and full-resolution wetness.
    # Keep exposed bone neutral, while tinting the fibers, membranes and fluid.
    rgb=np.asarray(Image.fromarray(atlas).resize((1024,1024),Image.Resampling.LANCZOS),dtype=float)
    mask=np.asarray(Image.fromarray(bone).resize((1024,1024),Image.Resampling.LANCZOS),dtype=float)/255
    detail=rgb[:,:,0]/105.0
    swatches=[(.019830,.022712,.088542),(.223958,.210720,.055990),
              (.045176,.083333,.015625),(.059502,.010254,.093750),
              (0.,0.,0.),(.593750,.580880,.442220)]
    for index,linear in enumerate(swatches,1):
        # Convert the game's linear swatches to display space before baking
        # sRGB PNGs. Black blood retains enough diffuse contrast to read in VR.
        tint=255*(1.055*np.maximum(linear,.008)**(1/2.4)-.055)
        colored=tint*detail[:,:,None]+(rgb[:,:,1:2]-23)*.23
        image=mix(colored,rgb,mask)
        Image.fromarray(np.uint8(np.clip(image,0,255))).save(root/f"JointPigment{index}.png")


if __name__ == "__main__":
    main()
