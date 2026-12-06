"""Transfer actual Build106 vertex-morph deltas onto the visible detached surface."""
import itertools
from pathlib import Path
import struct
import subprocess
import numpy as np
from gpart_storage import load_geometry
from prepare_npc_parts import load_mesh,read_skeleton,read_lod
from prepare_close_parts import material_mesh


def match_deltas(points,directions,xyz,normals,delta,strict=False):
    out=np.zeros_like(points)
    moving=np.linalg.norm(delta,axis=1)>0.015
    if not moving.any():return out
    cell=0.62
    low=xyz[moving].min(0)-cell;high=xyz[moving].max(0)+cell
    source=np.flatnonzero(((xyz>=low-cell)&(xyz<=high+cell)).all(1))
    candidates=np.flatnonzero(((points>=low)&(points<=high)).all(1))
    bins={};queries={}
    for i,k in zip(source,np.floor(xyz[source]/cell).astype(np.int32)):bins.setdefault(tuple(k),[]).append(i)
    for i,k in zip(candidates,np.floor(points[candidates]/cell).astype(np.int32)):queries.setdefault(tuple(k),[]).append(i)
    for k,idx in queries.items():
        neighbors=list(itertools.chain.from_iterable(bins.get((k[0]+x,k[1]+y,k[2]+z),()) for x,y,z in itertools.product((-1,0,1),repeat=3)))
        if not neighbors:continue
        src=np.asarray(neighbors)
        for start in range(0,len(idx),32):
            sel=np.asarray(idx[start:start+32])
            d=xyz[src][None,:,:]-points[sel,None,:]
            distance=np.sum(d*d,axis=2)
            dot=directions[sel]@normals[src].T
            score=distance+(1-np.clip(dot,-1,1))*0.05
            score[dot<(0.88 if strict else 0.7)]=np.inf
            best=np.argmin(score,axis=1)
            use=(distance[np.arange(len(sel)),best]<cell*cell)&np.isfinite(score[np.arange(len(sel)),best])
            if strict:
                # Remapped far atlases merge skin, teeth, eyes and gear. A close
                # fixed surface always wins an ambiguous match across donor slots.
                fixed=~moving[src]
                if fixed.any():
                    fixed_distance=np.min(np.where(dot[:,fixed]>0.75,distance[:,fixed],np.inf),axis=1)
                    use &= fixed_distance>distance[np.arange(len(sel)),best]+0.12**2
                use &= distance[np.arange(len(sel)),best]<0.46**2
            out[sel[use]]=delta[src[best[use]]]
    return out


def mandible_deltas(mesh,bones,parents,poses):
    chains=(('jawup_01','jawup_04'),('jawside_01_l','jawside_04_l'),('jawside_01_r','jawside_04_r'))
    if not all(n in bones for pair in chains for n in pair):return None,None
    ends=np.array([poses[bones.index(tip)][:3,3] for root,tip in chains])
    bases=np.array([poses[bones.index(root)][:3,3] for root,tip in chains])
    if len(set(parents[bones.index(root)] for root,tip in chains))!=1:return None,None
    xyz,indices,weights=mesh[2],mesh[5],mesh[6]
    result=np.zeros_like(xyz)
    angle=np.deg2rad(22.0)
    for (root,tip),base,end in zip(chains,bases,ends):
        chain=np.zeros(len(bones),bool);j=bones.index(root)
        for i,parent in enumerate(parents):
            chain[i]=i==j or parent>=0 and chain[parent]
        weight=(chain[indices]*weights).sum(1)/255.0
        if not weight.any():return None,None
        direction=end-base
        outward=end-ends.mean(0)
        axis=np.cross(direction,outward)
        if np.linalg.norm(axis)<0.02:return None,None
        axis/=np.linalg.norm(axis)
        radial=xyz-base
        perpendicular=radial-(radial@axis)[:,None]*axis
        result+=weight[:,None]*(perpendicular*(np.cos(angle)-1)+np.cross(axis,perpendicular)*np.sin(angle))
    return result,bases.mean(0)
def model(args):
    from stock_jaw_morph import read_jaw_delta
    name,key,retoc,pack,parts=args
    paths=[p for z in ('head','neck_01','neck') if (p:=parts/(name+'__'+z+'.gpart')).exists()]
    if not paths:return []
    package=subprocess.check_output([retoc,'get',pack,key])
    names,data=load_mesh(package)
    has_morph=any(n.lower()=='jaw_open' for n in names)
    bones,parents,poses=read_skeleton(names,data)
    piv=next((bones.index(n) for n in ('jaworc','jaw','face_c_jaw','jaw_01','lowerjaw') if n in bones),None)
    three_lobes=all(n in bones for n in ('jawup_01','jawside_01_l','jawside_01_r'))
    if not three_lobes and (not has_morph or piv is None):return []
    prepared={};records=[]
    for path in paths:
        raw=load_geometry(path.read_bytes());count,lod=struct.unpack_from('<HB',raw,4)
        if lod not in prepared:
            for ref_lod in dict.fromkeys((lod,2,1,0)):
                try:mesh=material_mesh(data,read_lod(data,len(bones),ref_lod),ref_lod)
                except (ValueError,AssertionError,IndexError):continue
                if three_lobes:
                    delta,pivot=mandible_deltas(mesh,bones,parents,poses)
                else:
                    delta=read_jaw_delta(package,data,ref_lod,len(mesh[2]));pivot=poses[piv][:3,3]
                if delta is not None and np.linalg.norm(delta,axis=1).max()>0.015:
                    prepared[lod]=(mesh,delta,pivot,ref_lod!=lod);break
        if lod not in prepared:continue
        mesh,delta,pivot,strict=prepared[lod]
        mag=np.linalg.norm(delta,axis=1);live=mag>0.015
        if not live.any():continue
        j=bones.index(path.stem.split('__')[-1]);pose=poses[j];inv=np.linalg.inv(pose)

        lever=np.average(mesh[2][live],axis=0,weights=mag[live])-pivot
        axis=np.cross(lever,[0.,0.,-1.])
        if min(np.linalg.norm(lever),np.linalg.norm(axis))<0.01:continue
        h=np.rint(np.r_[(inv[:3,:3]@pivot+inv[:3,3])*100,
                        (inv[:3,:3]@axis)/np.linalg.norm(inv[:3,:3]@axis)*10000,
                        (inv[:3,:3]@lever)/np.linalg.norm(inv[:3,:3]@lever)*10000])
        if abs(h).max()>32767:continue
        output=bytearray(h.astype('<i2').tobytes()+struct.pack('<H',0x8000|count));offset=7;total=0
        for _ in range(count):
            slot,cap,tri,n=struct.unpack_from('<HBIH',raw,offset);offset+=9
            vertices=np.frombuffer(raw,'<i2',n*8,offset).reshape(-1,8)
            offset+=n*20+tri*6
            pieces=[s for s in mesh[0] if strict or s[1]==slot]
            if cap or not pieces:
                output.extend(b'\0\0');continue
            src=np.concatenate([np.arange(s[4],s[4]+s[5]) for s in pieces])
            point=vertices[:,:3].astype(float)/(10 if raw[:4]==b'GP03' else 100)
            matched=match_deltas(point@pose[:3,:3].T+pose[:3,3],vertices[:,3:6]@inv[:3,:3]/127.0,
                                 mesh[2][src],mesh[3][src],delta[src],strict)
            motion=np.rint(matched@inv[:3,:3].T*100).astype(np.int32)
            ix=np.flatnonzero((motion!=0).any(1))
            if not len(ix):output.extend(b'\0\0');continue
            if abs(motion).max()>32767:raise ValueError(name+": jaw morph range")
            words=np.empty((len(ix),4),'<u2');words[:,0]=ix;words[:,1:]=motion[ix].astype('<i2').view('<u2')
            output.extend(struct.pack('<HH',n,len(ix))+words.tobytes());total+=len(ix)
        if offset!=len(raw):raise ValueError("invalid prepared geometry "+str(path))
        if total:records.append((path.stem.lower(),bytes(output),total))
    return records


