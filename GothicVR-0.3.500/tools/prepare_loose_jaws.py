"""Transfer Build106's face skin weights onto already cut head meshes."""
import argparse
import concurrent.futures
import itertools
import json
import struct
import subprocess
from pathlib import Path

import numpy as np

from gpart_storage import load_geometry
from prepare_npc_parts import load_mesh, read_lod, read_skeleton


def bucket(key):
    value = 0
    for char in key:
        value = (value * 31 + ord(char)) % 64
    return value


def transfer(xyz, normals, weight, points, directions, cell):
    # Include unmoving cheek, upper teeth and eye vertices in the search.
    # The normal distinguishes coincident, opposite-facing lip surfaces.
    result = np.zeros(len(points), dtype='u1')
    low, high = xyz[weight > 0].min(0) - cell, xyz[weight > 0].max(0) + cell
    near = np.where(((xyz >= low-cell) & (xyz <= high+cell)).all(1))[0]
    query = np.where(((points >= low) & (points <= high)).all(1))[0]
    bins = {}
    for i, key in zip(near, np.floor(xyz[near]/cell).astype(int)):
        bins.setdefault(tuple(key), []).append(i)
    queries = {}
    for i, key in zip(query, np.floor(points[query]/cell).astype(int)):
        queries.setdefault(tuple(key), []).append(i)
    for key, ids in queries.items():
        src = list(itertools.chain.from_iterable(
            bins.get((key[0]+x,key[1]+y,key[2]+z), ())
            for x,y,z in itertools.product((-1,0,1), repeat=3)))
        if not src:
            continue
        ref = xyz[src]
        for start in range(0,len(ids),32):
            part = ids[start:start+32]
            diff = points[part,None,:] - ref
            dist = np.einsum('ijk,ijk->ij',diff,diff)
            score = dist + (1-np.clip(directions[part] @ normals[src].T,-1,1)) * (0.25*cell)**2
            best = np.argmin(score,axis=1)
            result[part] = np.where(dist[np.arange(len(part)),best]<=cell**2,weight[np.asarray(src)[best]],0)
    return result


def rigid_dentition(attrs, triangles, weights):
    """Keep connected teeth and their gum islands on one jaw in Build106.

    The nearest skinned point can lie on the opposing incisor when the bite
    is closed. Vote per island using the original transferred skeletal weights.
    Never weld the output vertices or change the index buffer.
    """
    n = len(attrs)
    if not (1250 <= n <= 3600 and 1500 <= len(triangles) <= 3450):
        return weights
    # Identify the human teethTongue atlas, independent of section order or
    # head vs. neck pose. GP02 uses hundredths of a cm and UV units of 1/2048.
    spans = np.ptp(attrs[:, :3].astype(np.int32), axis=0)
    uv = attrs[:, 6:8].astype(np.int32)
    if spans.min() < 300 or spans.max() > 1300 or np.ptp(uv, axis=0).min() < 2000:
        return weights
    if n > 3200:
        # The split-normal variant repeats vertices along the same UV seam.
        # A UV match alone could join two touching, unrelated shells.
        keys = np.ascontiguousarray(attrs[:, [0, 1, 2, 6, 7]]).view("V10").ravel()
        _, ids = np.unique(keys, return_inverse=True)
    else:
        ids = np.arange(n)
    faces = ids[triangles]
    parent = np.arange(ids.max()+1)
    while True:
        prior = parent.copy()
        for i in range(3):
            np.minimum.at(parent, faces[:, i], prior[faces[:, (i+1)%3]])
        parent = parent[parent]
        if np.array_equal(parent, prior):
            break
    _, groups = np.unique(parent[ids], return_inverse=True)
    counts = np.bincount(groups)
    centres = np.column_stack([np.bincount(groups, x) / counts for x in uv.T])
    # Only the tongue has its UV island centred inside this atlas patch.
    tongue = (centres[:, 0] > 1500) & (centres[:, 1] > 512) & (centres[:, 1] < 1000)
    lower = np.bincount(groups, weights) > 127.5 * counts
    # The upper strip contains the flexible inner mouth walls. Their paired
    # UV borders must keep the original blend when the bite opens.
    fix = (counts > 1) & (centres[:, 1] > 465) & ~tongue
    result = weights.copy()
    result[fix[groups]] = np.where(lower[groups[fix[groups]]], 255, 0)
    return result


def weighted_model(args):
    name, asset, retoc, utoc, parts = args
    paths = [p for zone in ('head','neck_01','neck') if (p:=parts/f'{name}__{zone}.gpart').exists()]
    if not paths:
        return []
    names, data = load_mesh(subprocess.check_output([retoc,'get',utoc,asset]))
    bones, parents, poses = read_skeleton(names,data)
    roots = [n for n in ('face_c_jaw','jaw','jaworc','jaw_01','lowerjaw','mandible') if n in bones]
    if not roots:
        return []
    for lod in (0,1,2):
        try:
            mesh = read_lod(data,len(bones),lod)
            break
        except (ValueError, AssertionError, IndexError):
            continue
    else:
        print('unsupported skin stream',name,flush=True)
        return []
    _,_,xyz,normals,_,indices,weights,_,_ = mesh
    moving = np.zeros(len(bones),bool)
    for i,n in enumerate(bones):
        moving[i] = n in roots or (parents[i]>=0 and moving[parents[i]])
    weight = (moving[indices]*weights).sum(1).clip(0,255).astype('u1')
    if not np.any(weight>0):
        return []
    human_teeth = 'face_c_teethupper' in bones and 'face_c_teethlower' in bones
    pivot = poses[bones.index(roots[0])][:3,3]
    lever = np.average(xyz[weight>0],axis=0,weights=weight[weight>0])-pivot
    axis = np.cross(lever,[0.,0.,-1.])
    if np.linalg.norm(axis)<0.01:
        return []
    cell = np.clip(np.linalg.norm(lever)*0.16,1.3,4.0)
    records=[]
    for path in paths:
        zone=path.stem.split('__')[-1]
        if zone not in bones:
            continue
        pose=poses[bones.index(zone)]
        inv=np.linalg.inv(pose)
        p=(inv@np.r_[pivot,1.])[:3]
        a=inv[:3,:3]@axis
        l=inv[:3,:3]@lever
        header=np.rint(np.r_[p*100,a/np.linalg.norm(a)*10000,l/np.linalg.norm(l)*10000])
        if abs(header).max()>32767:
            continue
        raw=load_geometry(path.read_bytes())
        sections=struct.unpack_from('<H',raw,4)[0]
        off=7
        result=bytearray(header.astype('<i2').tobytes()+struct.pack('<H',sections))
        total=0
        for _ in range(sections):
            _,cap,tris,count=struct.unpack_from('<HBIH',raw,off)
            off+=9
            verts=np.frombuffer(raw,'<i2',count=count*8,offset=off).reshape(-1,8)
            off+=count*(16 if raw[:4]==b'GP01' else 20)+tris*6
            if cap:
                w=None
            else:
                points=verts[:,:3].astype(float)/(10 if raw[:4]==b'GP03' else 100)
                w=transfer(xyz,normals,weight,points@pose[:3,:3].T+pose[:3,3],verts[:,3:6]@inv[:3,:3]/127.,cell)
                if human_teeth and raw[:4]==b'GP02' and raw[6] in (2,3):
                    triangles=np.frombuffer(raw,'<u2',tris*3,off-tris*6).reshape(-1,3)
                    w=rigid_dentition(verts,triangles,w)
            if w is not None and w.any():
                result.extend(struct.pack('<H',count)+w.tobytes()); total+=int((w>0).sum())
            else:
                result.extend(b'\0\0')
        assert off==len(raw),path
        if total:
            records.append((path.stem.lower(),bytes(result),total))
    return records


def model(args):
    records=weighted_model(args)
    if records:return records
    from transfer_stock_jaw import model as morphed_model
    return morphed_model(args)


def bundles_for(parts,models,retoc,utoc,workers,only=None):
    records={}
    if only:
        for i in range(64):
            text=(parts/f'Jaw{i}.gjaw').read_text('utf16')
            pieces=text.split('!')
            records.update(dict(zip(pieces[1::2],pieces[2::2])))
        selected={n.lower() for n in only}
        records={k:v for k,v in records.items() if k.split('__')[0] not in selected}
    jobs=[(n,v[0],retoc,utoc,parts) for n,v in models.items() if not only or n in only]
    with concurrent.futures.ProcessPoolExecutor(workers) as pool:
        for i,rows in enumerate(pool.map(model,jobs)):
            for key,raw,count in rows:
                records[key]=''.join(chr(256+b) for b in raw)
            if (i+1)%100==0:print('models',i+1,flush=True)
    bundles=[[] for _ in range(64)]
    for key in sorted(records):
        bundles[bucket(key)].extend(('!',key,'!',records[key]))
    return [('\ufeff'+''.join(entries)).encode('utf-16le') for entries in bundles]


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('retoc');parser.add_argument('utoc')
    parser.add_argument('--workers',type=int,default=3)
    parser.add_argument('--model',action='append')
    parser.add_argument('--model-list',type=Path)
    args=parser.parse_args()
    base=Path(__file__).resolve().parents[1]
    parts=base/'content/GothicVRPreparedParts'
    models=json.loads((base/'tools/player_assets_359.json').read_text())['models']
    only=args.model or (json.loads(args.model_list.read_text()) if args.model_list else None)
    for i,contents in enumerate(bundles_for(parts,models,args.retoc,args.utoc,args.workers,only)):
        path=parts/f'Jaw{i}.gjaw';tmp=path.with_suffix('.staging')
        tmp.write_bytes(contents);tmp.replace(path)
    print('64 verified model buckets written')

if __name__=='__main__':
    main()


