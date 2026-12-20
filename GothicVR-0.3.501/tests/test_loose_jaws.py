"""Verify section order, fixed caps and weights on the actual prepared exteriors."""
import json
import struct
import sys
from pathlib import Path

import numpy as np

build = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(build/'tools'))
from prepare_loose_jaws import bucket
from gpart_storage import load_geometry

parts = build/'content/GothicVRPreparedParts'
files = {p.stem.lower():p for zone in ('head','neck_01','neck') for p in parts.glob(f'*__{zone}.gpart')}
records = {}
morph_heads=set()
for i in range(64):
    content = (parts/f'Jaw{i}.gjaw').read_text('utf-16')
    offset = 0
    while offset<len(content):
        assert content[offset]=='!'
        end=content.index('!',offset+1)
        name=content[offset+1:end]
        assert bucket(name)==i and name not in records
        stop=content.find('!',end+1)
        offset=len(content) if stop<0 else stop
        data=bytes(ord(c)-256 for c in content[end+1:offset])
        axis=np.array(struct.unpack_from('<3h',data,6))/10000
        lever=np.array(struct.unpack_from('<3h',data,12))/10000
        assert abs(np.linalg.norm(axis)-1)<.001 and abs(np.linalg.norm(lever)-1)<.001
        raw=load_geometry(files[name].read_bytes())
        sections=struct.unpack_from('<H',raw,4)[0]
        encoded=struct.unpack_from('<H',data,18)[0]
        morph=bool(encoded&32768)
        if morph and name.endswith('__head'):
            morph_heads.add(name.split('__')[0])
        assert sections==(encoded&32767)
        geom,weights=7,20
        active=fixed=0
        for _ in range(sections):
            _,cap,tris,count=struct.unpack_from('<HBIH',raw,geom)
            geom+=9+count*(16 if raw[:4]==b'GP01' else 20)+tris*6
            n=struct.unpack_from('<H',data,weights)[0]
            assert n==0 or (n==count and cap==0)
            if morph and n:
                num=struct.unpack_from('<H',data,weights+2)[0]
                deltas=np.frombuffer(data,dtype='<u2',offset=weights+4,count=num*4).reshape(-1,4)
                ids=deltas[:,0]
                assert num>0 and num<=n and ids.max()<n and len(np.unique(ids))==num
                assert (deltas[:,1:]!=0).any(1).all()
                active+=num;fixed+=n-num;weights+=4+num*8
                continue
            w=data[weights+2:weights+2+n]
            assert len(w)==n
            if not cap:
                active+=n-w.count(0)
                fixed+=count-(n-w.count(0))
            weights+=2+n
        assert geom==len(raw) and weights==len(data) and active>0
        records[name]=(active,fixed)
for model in ('sk_oc_vlk_digger03_503','sk_wolf','sk_scavenger_adult','sk_molerat'):
    for zone in ('head','neck_01'):
        active,fixed=records[f'{model}__{zone}']
        assert active>8 and fixed>8
print(len(records),'weighted exterior meshes verified, with separate fixed caps')
heads={name.split('__')[0] for name in records if name.endswith('__head')}
orcs={row['mesh'].lower() for row in json.loads((build/'tools/creature_parts_355.json').read_text()) if row['family']=='Orcs'}
assert orcs<=heads and len(orcs&morph_heads)==107
assert {'sk_swampshark','sk_swampshark_prime'}<=heads
assert heads.isdisjoint({'sk_zombie','sk_zombie_03','sk_zombie_04'})

