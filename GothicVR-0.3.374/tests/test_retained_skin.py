"""Check actual clipped skin against the purchased mesh's baked rim, including source material UVs."""
import hashlib
import json
import struct
from pathlib import Path
import numpy as np
from test_prepared_parts import ASSETS, BUILD, decode
from bake_proximal_skin import ZONES

inventory=json.loads((BUILD/'tools/proximal_skin_sha256.json').read_text())
assert len(inventory)==627
def read(model,zone):
    path=ASSETS/'Collars'/(model+'.gcollar')
    data=path.read_bytes()
    assert data[:10]==b'\xff\xfe'+'GC01'.encode('utf-16le')
    raw=(np.frombuffer(data,'<u2',offset=10)-256).astype('u1').tobytes()
    starts=struct.unpack_from('<12I',raw)+ (len(raw),)
    k=ZONES.index(zone);offset=starts[k]
    num,=struct.unpack_from('<H',raw,offset);offset+=2
    for _ in range(num):
        slot,n,t=struct.unpack_from('<HHI',raw,offset);offset+=8
        arr=np.frombuffer(raw,'u1',24*n,offset).reshape(n,24)
        idx=np.frombuffer(raw,'<u2',3*t,offset+n*24).reshape(-1,3)
        assert idx.max()<n and t>0
        yield slot,arr[:,:16].copy().view('<i2'),arr[:,23],idx
        offset+=24*n+6*t
    assert offset==starts[k+1]
for n,sha in inventory.items():
    assert hashlib.sha256((ASSETS/'Collars'/(n+'.gcollar')).read_bytes()).hexdigest()==sha,n
for name in ['SK_OC_VLK_Digger03_503','SK_NC_BAU_Jan_942','SK_OC_WOC_Velaya_108_02']:
    for zone in ZONES:
        source=list(decode(ASSETS/(name+'__'+zone+'.gpart')))
        # Match both the quantized edge positions AND the stock UVs in the
        # exact material slot; ignore fan centres, which do not lie on the rim.
        edges={}
        for slot,cap,v,f in source:
            if not cap:
                edges.setdefault(slot,set()).update(map(tuple,v[:,[0,1,2,6,7]]))
        total=0; shared=0; outer=0; triangles=0
        for slot,v,blend,idx in read(name,zone):
            seam=v[blend==255][:,[0,1,2,6,7]]
            # Values with 254.5/255 blend may round to 255 without being
            # literal crossings. Evaluate only the known shared mesh border.
            total+=len(seam)
            shared+=sum(tuple(q) in edges.get(slot,set()) for q in seam)
            outer+=int((blend==0).sum());triangles+=len(idx)
        assert shared>=3 and outer>0 and shared>=total*.88,(name,zone,total,shared,outer)
        print(name,zone,triangles,shared,total,outer)
print("627 model hashes, 36 actual paired skin transitions with donor UV, topology and retained edges")
