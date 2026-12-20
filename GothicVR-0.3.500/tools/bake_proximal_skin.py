"""Build the retained transition skin from precisely the same donor LOD and edge as the loose part."""
import argparse
import concurrent.futures
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import numpy as np
from prepare_npc_parts import cut_coordinates, load_mesh, read_lod, read_skeleton

BUILD=Path(__file__).resolve().parents[1]
ZONES=[f"{joint}_{side}" for side in "lr" for joint in ("upperarm","lowerarm","hand","thigh","calf","foot")]

def collar(zone, skel, mesh):
    names,parents,poses=skel
    sections, faces, xyz, norm, uv, bones, weights, tangent, sign=mesh
    j,inv,local,frac,threshold=cut_coordinates(zone,skel,mesh)
    parent_inv=np.linalg.inv(poses[parents[j]])
    proximal=xyz@parent_inv[:3,:3].T+parent_inv[:3,3]
    normal=norm@poses[j][:3,:3]
    normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-8)
    tan=tangent@inv[:3,:3].T
    tan/=np.maximum(np.linalg.norm(tan,axis=1,keepdims=True),1e-8)
    # The loose cap is rigidly attached to the cut joint. Match it exactly
    # at w=1. The outside edge (w=0) stays in the proximal parent frame.
    attrs=np.column_stack([local,proximal,normal,tan,sign,uv,np.clip(frac/threshold,0,1)])
    out=[]
    for _,slot,base,ntri,*_ in sections:
        tris=faces[base//3:base//3+ntri]
        fw=frac[tris]
        tris=tris[(fw.min(1)<threshold)&(fw.max(1)>0)]
        if len(tris)==0:continue
        vs=[]; fs=[];lookup={}
        def add(key, vec):
            if key not in lookup:
                lookup[key]=len(vs);vs.append(vec)
            return lookup[key]
        for tri in tris:
            poly=[]
            for a,b in zip(tri,np.roll(tri,-1)):
                va,vb=frac[a],frac[b]
                if va<threshold:poly.append(add(int(a),attrs[a]))
                if (va<threshold)!=(vb<threshold):
                    t=(threshold-va)/(vb-va);vec=attrs[a]+(attrs[b]-attrs[a])*t
                    vec[-1]=1
                    poly.append(add((min(a,b),max(a,b)),vec))
            fs.extend((poly[0],poly[i],poly[i+1]) for i in range(1,len(poly)-1))
        v=np.asarray(vs)
        pos=np.rint(v[:,:6]*100);uvq=np.rint(v[:,13:15]*2048)
        if max(abs(pos).max(),abs(uvq).max())>32767:raise ValueError(f"{zone}: packed coordinates overflow")
        # Six positions, two texture coordinates, normal, tangent and blend.
        body=np.empty((len(v),24),np.uint8)
        body[:,:12]=pos.astype('<i2').view('u1').reshape(-1,12)
        body[:,12:16]=uvq.astype('<i2').view('u1').reshape(-1,4)
        body[:,16:23]=np.rint(np.clip(v[:,6:13],-1,1)*127).astype('i1').view('u1')
        body[:,23]=np.rint(v[:,-1]*255).astype('u1')
        assert len(v)<65536
        out.append(struct.pack("<HHI",slot,len(v),len(fs))+body.tobytes()+np.asarray(fs,'<u2').tobytes())
    return struct.pack('<H',len(out))+b''.join(out)

def build_job(job):
    name,key,retoc,pack,folder=job
    names,raw=load_mesh(subprocess.check_output([retoc,"get",pack,key]))
    sk=read_skeleton(names,raw);mesh=read_lod(raw,len(sk[0]),4)
    chunks=[collar(z,sk,mesh) for z in ZONES]
    offsets=np.cumsum([48]+[len(c) for c in chunks[:-1]])
    raw=struct.pack('<12I',*offsets)+b''.join(chunks)
    data=b'\xff\xfe'+'GC01'.encode('utf-16le')+(np.frombuffer(raw,'u1').astype('<u2')+256).tobytes()
    target=Path(folder)/(name+'.gcollar');tmp=target.with_suffix('.tmp')
    tmp.write_bytes(data);tmp.replace(target)
    return name,hashlib.sha256(data).hexdigest()

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('retoc');p.add_argument('utoc');p.add_argument('--workers',type=int,default=5)
    p.add_argument('--output',type=Path,default=BUILD/'content/GothicVRPreparedParts/Collars')
    p.add_argument('--model',action='append')
    a=p.parse_args();a.output.mkdir(exist_ok=True,parents=True)
    records=json.loads((BUILD/'tools/player_assets_359.json').read_text())['models']
    jobs=[(n,spec[0],a.retoc,a.utoc,str(a.output)) for n,spec in records.items()
          if spec[1]=='human' and (not a.model or n in a.model)]
    with concurrent.futures.ProcessPoolExecutor(a.workers) as pool:
        hashes=dict(pool.map(build_job,jobs,chunksize=1))
    print(len(hashes),"retained donor meshes",flush=True)
