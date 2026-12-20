"""Bake anatomically named branches and audit every stock creature asset individually."""
import argparse
import concurrent.futures
import json
from pathlib import Path
from gpart_storage import encode_geometry
import re
import struct
import subprocess

from prepare_npc_parts import TARGET, build_zone, load_mesh, read_lod, read_skeleton

BRANCH=re.compile(r"head|neck(?:_01)?|tail(?:_01|_03)?|(?:upperarm|lowerarm|hand|thigh|calf|foot|[fb]_(?:legup|legdown|foot)|(?:front|back|midel|middle[a-c]?|back[a-b]|up)leg_0[0-3]|(?:shoulderwing|elbowwing|wristwing)|(?:upwing|backwing|wingup)_0[12])_[lr]")
def bake(args):
    record,rt,pack=args
    name=Path(record["path"]).stem
    if "/Goblin/Prebaked/Green/" in record["path"] and name in {"SK_Goblin_01","SK_Goblin_02","SK_Goblin_03"}:name="Green_"+name
    row=dict(mesh=name,family=record["family"],path=record["path"],key=record["key"],files=[],unavailable={})
    if re.search(r"skelet",record["path"],re.I):
        row["excluded"]="stock skeleton";return row
    try:
        names,b=load_mesh(subprocess.check_output([rt,"get",pack,record["key"]]))
        skel=read_skeleton(names,b)
        # SK_Molerat LOD3/4 remaps its opaque body to section 1. Its near
        # material table uses that slot for fur cards and slot 2 for skin.
        molerat=name=="SK_Molerat" and record["family"]=="Molerat"
        for lod in ((2,) if molerat else (4,3,2,1,0)):
            try: mesh=read_lod(b,len(skel[0]),lod);break
            except (AssertionError,ValueError,IndexError,struct.error):continue
        else:raise ValueError("no supported render LOD")
        row["lod"]=lod
        zones=[n for n in skel[0] if BRANCH.fullmatch(n)]
        if record["family"] in {"Pidgeon","Xardas_Raven"}:
            zones += [n for n in skel[0] if re.fullmatch(r"(?:shoulder|elbow|wrist)_[lr]",n)]
        if not zones:raise ValueError("no anatomical joint in stock rig")
        for zone in zones:
            try:
                profile={"socket_ring_slot":2} if molerat else None
                try:data=build_zone(zone,skel,mesh,profile,lod=lod)
                except ValueError as exc:
                    if str(exc)!="vertex out of packing range":raise
                    data=build_zone(zone,skel,mesh,profile,lod=lod,wide=True)
                if not data:raise ValueError("no surface")
                offset=7; caps=set()
                for _ in range(struct.unpack_from("<H",data,4)[0]):
                    slot,cap,tri,verts=struct.unpack_from("<HBIH",data,offset)
                    caps.add(cap);offset+=9+20*verts+6*tri
                if caps!={0,1} or offset!=len(data):raise ValueError("no complete paired cap")
                path=TARGET/f"{name}__{zone}.gpart"
                tmp=path.with_suffix(".tmp");tmp.write_bytes(encode_geometry(data));tmp.replace(path)
                row["files"].append(zone)
            except (ValueError,AssertionError,OverflowError) as e:row["unavailable"][zone]=str(e) or type(e).__name__
    except Exception as e:row["error"]=str(e) or type(e).__name__
    return row

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for key in ("inventory","retoc","utoc","report"):parser.add_argument(key)
    a=parser.parse_args();rows=json.loads(Path(a.inventory).read_text("utf8"))
    assert len({r["key"] for r in rows})==len(rows),"duplicate package"
    with concurrent.futures.ProcessPoolExecutor(5) as pool:
        out=list(pool.map(bake,((r,a.retoc,a.utoc) for r in rows)))
    Path(a.report).write_text(json.dumps(out,indent=1),"utf8")
    print(len(out),"audited;",sum(bool(r["files"]) for r in out),"covered;",sum(len(r["files"]) for r in out),"parts.",flush=True)
if __name__=="__main__":main()

