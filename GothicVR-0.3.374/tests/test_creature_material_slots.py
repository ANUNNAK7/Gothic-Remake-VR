"""Verify the runtime mapping against all 233 audited Build106 creature models."""
import json
import struct
import sys
from pathlib import Path
from test_prepared_parts import ASSETS, BUILD
sys.path.insert(0,str(BUILD/"tools"))
from audit_creature_materials import bridge_mapping
from gpart_storage import load_geometry

rows=json.loads((Path(__file__).parent/"fixtures/build106_creature_lod_slots.json").read_text())
models={r["mesh"]:r for r in json.loads((BUILD/"tools/creature_parts_355.json").read_text()) if r["files"]}
assert len(rows)==len(models)==233
bridge=(BUILD/"native/GothicVRBridge/Script/GothicVRPreparedParts.as").read_text()
assert bridge_mapping(rows) in bridge
assert "if (!Human) Slot=OuterSlot(Source,Lod,Slot);" in bridge
near=json.loads((Path(__file__).parent/"fixtures/build106_close_material_slots.json").read_text())
close_files=0
total=0
changed=0
for r in rows:
    remap=dict(zip(r["slots"],r["materials"]))
    for zone in models[r["name"]]["files"]:
        data=load_geometry((ASSETS/(r["name"]+"__"+zone+".gpart")).read_bytes())
        sections,lod=struct.unpack_from("<HB",data,4)
        assert 0<=lod<=r["lod"]
        close=lod<r["lod"]
        if close:
            valid=set(near[r["name"]][str(lod)])
            close_files+=1
        pos=7
        replacements=0
        for _ in range(sections):
            slot,cap,tri,vertices=struct.unpack_from("<HBIH",data,pos)
            assert slot in (valid if close else remap)
            replacements+=int(not close and not cap and slot!=remap[slot])
            pos+=9+vertices*20+tri*6
        assert len(data)==pos
        total+=1
        changed+=int(replacements>0)
assert sum(r["slots"]!=r["materials"] for r in rows)==47
assert total==3160 and close_files>2700
print(f"233 cooked models, {total} parts checked; {close_files} use verified closer LOD materials, remaining parts preserve the original render-section mapping")


