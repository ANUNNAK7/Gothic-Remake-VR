"""Read Build106's cooked LOD material overrides alongside its render sections."""
import argparse
import collections
import concurrent.futures
import json
import struct
import subprocess
from pathlib import Path
from prepare_npc_parts import load_mesh, read_lod, read_skeleton


def audit(row, retoc, utoc):
    raw=subprocess.check_output([retoc,"get",utoc,row["key"]])
    names,export=load_mesh(raw)
    skeleton=read_skeleton(names,export)
    lod=row["lod"]
    sections=read_lod(export,len(skeleton[0]),lod)[0]
    slots=[s[1] for s in sections]
    # Build106 serializes the small int32 remap directly before its common
    # skeletal build-settings header. Each LOD has exactly one such header.
    cursor=0
    markers=[]
    while len(markers)<=lod:
        cursor=export.find(bytes.fromhex("801f0040"),cursor)
        if cursor<0 or cursor>280000:raise ValueError("LOD build-settings boundary")
        markers.append(cursor);cursor+=4
    end=markers[lod]
    start=end-4-4*len(slots)
    if start<0 or struct.unpack_from("<I",export,start)[0]!=len(slots):
        if export[end-4:end]==bytes(4) and bytes.fromhex("802b02") in export[max(0,end-25):end-8]:
            return dict(name=row["mesh"],lod=lod,slots=slots,materials=slots,empty=True)
        raise ValueError(f"unrecognized map before {end} for {slots}")
    materials=list(struct.unpack_from(f"<{len(slots)}i",export,start+4))
    if any(v< -1 or v>=512 for v in materials):raise ValueError("material index")
    materials=[v if v>=0 else s for s,v in zip(slots,materials)]
    if len(set(slots))!=len(slots) and len(set(zip(slots,materials)))!=len(set(slots)):
        raise ValueError("ambiguous section indices")
    return dict(name=row["mesh"],lod=lod,slots=slots,materials=materials)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for arg in ("retoc","utoc","output"):parser.add_argument(arg)
    parser.add_argument("--update-bridge",type=Path)
    cfg=parser.parse_args()
    rows=[r for r in json.loads(Path(__file__).with_name("creature_parts_355.json").read_text()) if r["files"]]
    def run(row):
        try:return audit(row,cfg.retoc,cfg.utoc)
        except (ValueError,AssertionError,struct.error) as error:return dict(name=row["mesh"],error=str(error))
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        results=list(pool.map(run,rows))
    Path(cfg.output).write_text(json.dumps(results,indent=1))
    print("assets",len(results),"errors",sum("error" in r for r in results))
    if cfg.update_bridge:
        if any("error" in r for r in results):raise ValueError("incomplete stock material audit")
        src=cfg.update_bridge.read_text(encoding="utf8")
        begin=src.index("    // Build106 material maps begin")
        end=src.index("    // Build106 material maps end",begin)
        cfg.update_bridge.write_text(src[:begin]+bridge_mapping(results)+src[end:],encoding="utf8")


def bridge_mapping(rows):
    groups=collections.defaultdict(list)
    for r in rows:
        changes=tuple((s,m) for s,m in zip(r["slots"],r["materials"]) if s!=m)
        if changes:
            groups[(r["lod"],changes)].append(r["name"])
    lines=["    // Build106 material maps begin",
           "    int OuterSlot(USkeletalMeshComponent Source,int Lod,int Slot)",
           "    {", "        FName Model=Source.GetSkinnedAsset().GetName();"]
    # Green/Prebaked duplicates short names but carries its own material slots.
    lines+=['        if ((Model==n"SK_Goblin_01" || Model==n"SK_Goblin_02" || Model==n"SK_Goblin_03") &&',
            '            Source.GetSkinnedAsset().GetPathName().Contains("/Goblin/Prebaked/Green/")) return Slot;']
    for (lod,pairs),models in sorted(groups.items()):
        predicates=['Model==n"'+name+'"' for name in sorted(models)]
        lines.append('        if (Lod=='+str(lod)+' && ('+' ||\n                '.join(predicates)+')) {')
        lines.extend(f'            if (Slot=={a}) return {b};' for a,b in pairs)
        lines.append('        }')
    return '\n'.join(lines+['        return Slot;','    }',''])

if __name__=="__main__":
    main()
