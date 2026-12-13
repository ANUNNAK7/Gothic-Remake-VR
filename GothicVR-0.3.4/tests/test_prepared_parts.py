"""Audit each shipped prepared mesh and the 35 independently catalogued outfits."""
from pathlib import Path
import collections
import json
import struct
import sys
import numpy as np

BUILD=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BUILD/"tools"))
from gpart_storage import load_geometry
ASSETS=BUILD/"content/GothicVRPreparedParts"
ZONES={"head","neck_01"}|{f"{joint}_{side}" for side in "lr" for joint in ("upperarm","lowerarm","hand","thigh","calf","foot")}
def decode(path):
    data=load_geometry(path.read_bytes())
    assert data[:4] in (b"GP02",b"GP03"),path
    count,lod=struct.unpack_from("<HB",data,4)
    assert 0<count<512 and 0<=lod<=4,path
    cursor=7
    for _ in range(count):
        slot,cap,tri,num=struct.unpack_from("<HBIH",data,cursor)
        assert cap<=1 and num>=3 and tri>=1,path
        cursor+=9
        v=np.frombuffer(data,"<i2",8*num,cursor).reshape(-1,8)
        cursor+=16*num
        tangents=np.frombuffer(data,"i1",4*num,cursor).reshape(-1,4)
        assert np.isin(tangents[:,3],[-127,127]).mean()>.8,path
        cursor+=4*num
        faces=np.frombuffer(data,"<u2",3*tri,cursor).reshape(-1,3)
        cursor+=6*tri
        assert faces.max()<num and np.abs(v[:,3:6]).max()<=127,path
        yield slot,cap,v,faces
    assert cursor==len(data),path

def main():
    grouped=collections.defaultdict(set)
    creatures=json.loads((BUILD/"tools/creature_parts_355.json").read_text("utf8"))
    by_mesh={row["mesh"]:set(row["files"]) for row in creatures}
    assert len(by_mesh)==len(creatures)==234
    assert all(not row["files"] or "skelet" not in row["path"].casefold() for row in creatures)
    parts=list(ASSETS.glob("*.gpart"))
    min_tris={}; external=0;cap_tri=0;no_cap=[]
    for path in parts:
        name,zone=path.stem.split("__")
        grouped[name].add(zone)
        opaque=closures=0
        for slot,cap,v,f in decode(path):
            if cap:closures+=len(f)
            else:opaque+=len(f)
        assert opaque>0,path
        if not closures:no_cap.append(path.name)
        min_tris[zone]=min(min_tris.get(zone,opaque),opaque)
        external+=opaque;cap_tri+=closures
    for name,expected in by_mesh.items():
        assert grouped.get(name,set())==expected,name
    humans={name:z for name,z in grouped.items() if name not in by_mesh}
    assert len(humans)==627 and all(v==ZONES for v in humans.values())
    assert not no_cap,no_cap
    outfits=json.loads(Path(__file__).with_name("outfit_meshes.json").read_text("utf8"))
    assert len(outfits)==35 and all(mesh in grouped for mesh in outfits)
    for model in ["SK_OC_VLK_Digger03_503","SK_NC_BAU_Jan_942","SK_OC_WOC_Velaya_108_02"]:
        pieces=list(decode(ASSETS/(model+"__head.gpart")))
        assert len({s for s,c,_,_ in pieces if not c})>=2 and any(c for _,c,_,_ in pieces)
        points=np.vstack([v[:,:3]*.01 for _,c,v,_ in pieces if not c])
        extent=np.ptp(points,axis=0)
        assert 12<extent.max()<45,(model,extent)
    print(f"{len(grouped)} stock meshes; {len(parts)} prepared pieces; {external} source/clipped triangles; "
          f"{cap_tri} cap triangles; {len(no_cap)} pieces without an interpolated crossing; "
          f"{len(outfits)} catalog outfits; minimum triangles per zone={min_tris}")
    if no_cap: print("No crossing examples:",no_cap[:8])
if __name__=="__main__":main()
