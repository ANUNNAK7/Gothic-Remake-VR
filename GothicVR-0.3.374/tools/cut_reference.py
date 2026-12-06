"""Re-measure the Build106 donors. Only numeric guides go into the procedural atlas."""
import json
from pathlib import Path
import struct
import subprocess

import numpy as np

from prepare_npc_parts import load_mesh, read_skeleton


def measure(retoc, utoc):
    def get(key):
        return subprocess.check_output([retoc, "get", utoc, key])

    color=get("8ca9780fbc64e1fc00000001")  # T_ItFo_MuttonrawD, cooked virtual texture
    address=color.rindex(b"PF_DXT1\0")+8
    linear=struct.unpack_from("<4f",color,address)
    if linear[3]!=1 or not 0<linear[2]<linear[1]<linear[0]<1:
        raise ValueError("Unexpected virtual-texture fallback color")
    srgb=[round(255*(1.055*x**(1/2.4)-.055)) for x in linear[:3]]
    # Build106 stores 28 raw 136x136 BC1 pages after its four-byte codec header.
    # Record the colour variation inside reddish opaque blocks, without copying pixels.
    bulk=get("8ca9780fbc64e1fc00000002")
    if len(bulk)!=4+28*136*136//2:
        raise ValueError("Unexpected Muttonraw virtual texture layout")
    blocks=np.frombuffer(bulk[4:],dtype="<u2").reshape(-1,4)[:,:2].astype(int)
    red=(blocks>>11)*255/31
    green=((blocks>>5)&63)*255/63
    flesh=(blocks[:,0]>blocks[:,1])&(red.mean(1)>green.mean(1)*1.25)
    contrast=int(round(np.percentile(abs(red[:,0]-red[:,1])[flesh],75)))
    names, data=load_mesh(get("f67a1cbcb6df8b0c00000001"))  # SK_Skeleton
    bones, _, poses=read_skeleton(names,data)
    def joint(name):
        return poses[bones.index(name)][:3,3]
    neck=joint("head")-joint("neck_01")
    chin=joint("jaw")-joint("head")
    return {"mutton_srgb":srgb,"fibre_contrast":contrast,"neck_span_cm":round(float(np.linalg.norm(neck)),3),
            "jaw_forward_cm":round(float(chin[1]),3),"neck_forward_cm":round(float(neck[1]),3)}


if __name__=="__main__":
    import sys
    print(json.dumps(measure(*sys.argv[1:]),indent=2))
