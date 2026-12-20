"""Refine existing exterior edges against a closer stock surface, preserving the original seam."""
import itertools
import struct
import numpy as np

def refine(data, mesh, sk, zone):
    # Express both stock surfaces in the detached joint reference frame.
    joint=sk[2][sk[0].index(zone)]
    inv=np.linalg.inv(joint)
    src=mesh[2]@inv[:3,:3].T+inv[:3,3]
    normal=mesh[3]@joint[:3,:3]
    normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-8)
    scale=10 if data[:4]==b'GP03' else 100
    step=1.5
    volume={}
    for i,cell in enumerate(np.floor(src/step).astype(np.int32)):
        volume.setdefault(tuple(cell),[]).append(i)
    output=[data[:7]]; off=7; total=0
    for _ in range(struct.unpack_from('<H',data,4)[0]):
        slot,cap,tri,n=struct.unpack_from('<HBIH',data,off)
        end=off+9+n*20+tri*6;block=data[off:end];off=end
        if cap or tri<3 or n>=65000:
            output.append(block);continue
        v=np.frombuffer(block,'<i2',n*8,9).reshape(n,8)
        tangent=np.frombuffer(block,'i1',n*4,9+16*n).reshape(n,4)
        f=np.frombuffer(block,'<u2',tri*3,9+20*n).reshape(-1,3)
        ed=np.stack((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]),axis=1).astype(np.int32)
        ed.sort(axis=2)
        keys=(ed[:,:,0].astype(np.int64)<<16)|ed[:,:,1]
        unique,many=np.unique(keys,return_counts=True)
        a=(unique>>16).astype(np.intp);b=(unique&65535).astype(np.intp)
        xyz=v[:,:3].astype(float)/scale
        mid=(xyz[a]+xyz[b])*0.5
        norm=v[a,3:6].astype(float)+v[b,3:6]
        norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
        length=np.linalg.norm(xyz[a]-xyz[b],axis=1)
        # One budget per section. The outward rim and UV/normal seams are boundary
        # edges after clipping and never split. Only move a midpoint along its normal.
        valid=np.flatnonzero((many==2)&(length>0.38))
        valid=valid[np.argsort(-length[valid],kind="stable")[:min(750,tri)]]
        cellids=np.floor(mid[valid]/step).astype(int); chosen=[]
        groups={}
        for i,k in zip(valid,cellids): groups.setdefault(tuple(k),[]).append(i)
        for cell,ids in groups.items():
            near=list(itertools.chain.from_iterable(volume.get(tuple(cell[d]+x[d] for d in range(3)),()) for x in itertools.product((-1,0,1),repeat=3)))
            if not near:continue
            si=np.array(near);ids=np.asarray(ids,dtype=int)
            for batch in np.array_split(ids,max(1,(len(ids)*len(si)+200000)//200000)):
                diff=src[si][None,:,:]-mid[batch,None,:]
                d2=np.sum(diff*diff,axis=2);agreement=norm[batch]@normal[si].T
                d2[agreement<0.82]=np.inf
                k=np.argmin(d2,axis=1);d=d2[np.arange(len(batch)),k]
                offsets=np.sum(diff[np.arange(len(batch)),k]*normal[si[k]],axis=1)
                for i,dist,dis,source in zip(batch,d,offsets,si[k]):
                    if dist>1.3**2 or abs(dis)<max(0.012,0.65/scale) or abs(dis)>min(0.6,length[i]*0.22):continue
                    chosen.append((abs(dis)*length[i],i,dis,source))
        chosen.sort(reverse=True)
        chosen=chosen[:min(384,max(6,tri//5),65000-n)]
        if not chosen:output.append(block);continue
        newv=[];newt=[];where={}
        for j,(_,i,dis,source) in enumerate(chosen):
            va=v[a[i]].astype(float);vb=v[b[i]].astype(float)
            vertex=np.rint((va+vb)/2)
            vertex[:3]=np.rint((mid[i]+norm[i]*dis)*scale)
            vertex[3:6]=np.rint(normal[source]*127)
            if np.abs(vertex).max()>32767:continue
            where[unique[i]]=n+len(newv)
            newv.append(vertex)
            tan=np.rint((tangent[a[i]].astype(float)+tangent[b[i]])/2)
            tan[3]=tangent[a[i],3];newt.append(tan)
        faces=[]
        for (u,w,z),(i,j,k) in zip(f,keys):
            ab=where.get(i);bc=where.get(j);ca=where.get(k)
            if ab is None and bc is None and ca is None:faces.append((u,w,z));continue
            if ab is not None and bc is not None and ca is not None:
                faces.extend(((u,ab,ca),(ab,w,bc),(ca,bc,z),(ab,bc,ca)));continue
            # Rotate triangles to the unique exceptional edge.
            for _ in range(3):
                if ab is not None and bc is None and ca is None:
                    faces.extend(((u,ab,z),(ab,w,z)));break
                if ab is not None and bc is not None and ca is None:
                    faces.extend(((u,ab,z),(ab,bc,z),(ab,w,bc)));break
                u,w,z=w,z,u;ab,bc,ca=bc,ca,ab
        if not newv:output.append(block);continue
        output.extend((struct.pack('<HBIH',slot,cap,len(faces),n+len(newv)),v.tobytes(),np.asarray(newv,'<i2').tobytes(),tangent.tobytes(),np.asarray(newt,'i1').tobytes(),np.asarray(faces,'<u2').tobytes()))
        total+=len(newv)
    return b''.join(output) if total else None
