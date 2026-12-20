"""Prepare Build106 rigid joint parts from purchased prebaked skeletal meshes, offline."""
from pathlib import Path
from gpart_storage import encode_geometry
import argparse
import concurrent.futures
import json
import re
import struct
import subprocess
import numpy as np

def load_mesh(data):
    # Zen package name table and export map, UE 5.4.3. The skeletal mesh is
    # the largest export; the other exports are morphs, cloth and physics data.
    header = struct.unpack_from("<15I", data)
    count = header[13]
    lengths = 68 + count * 8
    offset = lengths + count * 2
    names = []
    for index in range(count):
        entry = int.from_bytes(data[lengths + index * 2:lengths + index * 2 + 2], "big")
        wide = entry >> 15
        size = (entry & 0x7fff) * (1 + wide)
        names.append(data[offset:offset + size].decode("utf-16le" if wide else "utf-8"))
        offset += size
    exports = [struct.unpack_from("<QQII", data, pos)
               for pos in range(header[8], header[9], 72)]
    start, size, _, _ = max(exports, key=lambda entry: entry[1])
    return names, data[header[1] + start:header[1] + start + size]

TARGET=Path(__file__).resolve().parents[1]/"content/GothicVRPreparedParts"
ZONES=["head","neck_01"]+[bone+"_"+side for side in ("l","r") for bone in ("upperarm","lowerarm","hand","thigh","calf","foot")]
SECTION=re.compile(rb"\x05\x00(..)(....)(....)\x00\x00\x00\x00.\x01\x00\x00\x00\x01\x00\x00\x00",re.S)
def u32(b,p): return struct.unpack_from("<I",b,p)[0]
def transform(q,t,s):
    x,y,z,w=q
    a=np.eye(4)
    a[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],
        [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])*s
    a[:3,3]=t
    return a
def read_skeleton(names,b):
    for m in re.finditer(rb"\xff\xff\xff\xff",b):
        p=m.start()-8
        if p<4:continue
        n=u32(b,p-4)
        if not (4<=n<=1800 and p+92*n+4<=len(b) and u32(b,p+12*n)==n):continue
        joints=struct.iter_unpack("<IIi",b[p:p+12*n])
        if not all(key<len(names) and -1<=parent<i for i,(key,number,parent) in enumerate(joints)):continue
        bones=[];parents=[];pose=[]
        for i in range(n):
            key,number,parent=struct.unpack_from("<IIi",b,p+12*i)
            assert -1<=parent<i
            bones.append(names[key].lower()+(f'_{number-1}' if number else ''));parents.append(parent)
            data=struct.unpack_from("<10d",b,p+12*n+4+80*i)
            local=transform(data[:4],data[4:7],data[7:])
            pose.append(pose[parent]@local if parent>=0 else local)
        return bones,parents,pose
    raise ValueError("missing reference skeleton")
def read_lod(b,bonecount,lod=4):
    # Select the actual stock LOD4 material assignment and rendering buffers.
    lods=[]
    for match in SECTION.finditer(b):
        i=match.start()
        slot,base,tri=struct.unpack_from("<HII",b,i+2)
        begin,cloth,n=struct.unpack_from("<III",b,i+25)
        if slot<1024 and base==0 and begin==0 and tri and cloth<=8:lods.append([])
        # Cloth mappings precede the ordinary section bone map. Each authored
        # FMeshToMeshVertData record occupies 64 bytes in this Build106 stream.
        bone_at=i+33
        if cloth>8:continue
        for _ in range(cloth):
            if bone_at+4>len(b):break
            bone_at+=4+64*u32(b,bone_at)
        if bone_at+4>len(b):continue
        n=u32(b,bone_at)
        if not (slot<1024 and 0<n<=bonecount and tri and bone_at+8+2*n<=len(b)):continue
        bm=np.frombuffer(b,"<u2",n,bone_at+4)
        if bm.max()>=bonecount:continue
        nv=u32(b,bone_at+4+2*n)
        if not (0<nv<300000):continue
        if lods and (not lods[-1] or lods[-1][-1][2]+lods[-1][-1][3]*3==base):
            lods[-1].append((i,slot,base,tri,begin,nv,bm))
    assert len(lods)>lod and lods[lod],"incomplete section tables"
    ss=lods[lod];i,_,base,tri,first,lastn,_=ss[-1]
    nidx=base+3*tri;nverts=first+lastn
    needle=struct.pack("<I",nidx)
    for m in re.finditer(re.escape(needle),b[i:(lods[lod+1][0][0] if len(lods)>lod+1 and lods[lod+1] else len(b))]):
        start=i+m.start()+4
        for ist in (2,4):
            q=start+ist*nidx
            if q+16>len(b):continue
            stride,n,st2,n2=struct.unpack_from("<4I",b,q)
            if n==nverts==n2 and stride==st2 and stride in (8,12):break
        else:continue
        break
    else:raise ValueError("cannot match stock indices and position buffer")
    idx=np.frombuffer(b,"<u"+str(ist),nidx,start).reshape(-1,3)
    xyz=np.frombuffer(b,"<f2" if stride==8 else "<f4",n*(4 if stride==8 else 3),q+16).reshape(n,-1)[:,:3].astype(float)
    q+=16+stride*n
    channels,check,full,quality,ts,tn=struct.unpack_from("<6I",b,q+2)
    assert (check,tn,quality,ts)==(n,n,0,8)
    basis=np.frombuffer(b,"i1",n*8,q+26).reshape(n,8).astype(float)/127
    norm=basis[:,4:7];tangent=basis[:,:3];sign=np.sign(basis[:,7])
    q+=26+8*n
    us,un=struct.unpack_from("<II",b,q)
    assert us in (4,8) and un==channels*n
    uv=np.frombuffer(b,"<f4" if us==8 else "<f2",un*2,q+8).reshape(n,channels,2)[:,0,:]
    q+=8+us*un
    variable,ni,nb,nn,wide,widew,ws,sz=struct.unpack_from("<8I",b,q+2)
    assert variable==wide==widew==0 and nn==n and nb==n*ni and ws==1 and sz==n*ni*2
    raw=np.frombuffer(b,"u1",sz,q+34).reshape(n,2*ni)
    bones=np.zeros((n,ni),dtype=np.int32)
    for _,_,base,tc,first,nv,bm in ss:
        sub=raw[first:first+nv,:ni]
        assert sub.max()<len(bm) and idx[base//3:base//3+tc].min()>=first and idx[base//3:base//3+tc].max()<first+nv
        bones[first:first+nv]=bm[sub]
    return ss,idx,xyz,norm,uv,bones,raw[:,ni:],tangent,sign
def packed_section(slot,cap,v,f,wide=False):
    if not len(f):return b""
    v=np.asarray(v);f=np.asarray(f)
    # Rigid reference geometry in 0.01 cm, original tangent-space normal and UV0.
    block=np.rint(v[:,:8]*np.array([10 if wide else 100]*3+[127]*3+[256 if wide else 2048]*2)).astype(np.int32)
    if np.abs(block).max()>32767:raise ValueError("vertex out of packing range")
    assert len(v)<65536
    basis=np.rint(np.clip(v[:,8:12],-1,1)*127).astype("i1")
    return (struct.pack("<HBIH",slot,cap,len(f),len(v))+block.astype("<i2").tobytes()+
            basis.tobytes()+f.astype("<u2").tobytes())
def cut_coordinates(zone,skel,mesh,profile=None):
    names,parents,poses=skel;ss,faces,xyz,norm,uv,bones,weights,tangent,sign=mesh
    if zone not in names:return None
    j=names.index(zone);tree=np.zeros(len(names),bool)
    for i,p in enumerate(parents):tree[i]=i==j or p>=0 and tree[p]
    # Some heads have face geometry weighted to a secondary facial skeleton.
    # Its actual hierarchy determines membership just like fingers and garments.
    fraction=(tree[bones]*weights).sum(1)/255.
    inv=np.linalg.inv(poses[j]);positions=xyz@inv[:3,:3].T+inv[:3,3]
    profile=profile or {}
    threshold=profile.get("threshold",0.5)
    if not 0.05<=threshold<=0.95:raise ValueError("invalid branch threshold")
    if "socket_ring_slot" in profile:
        # Fit the normal to the skin's original anatomical boundary, but
        # intersect the skin through the socket that HideBone collapses to.
        slot=profile["socket_ring_slot"]
        rows=[faces[base//3:base//3+tc] for _,material,base,tc,*_ in ss if material==slot]
        skin=np.concatenate(rows)
        edges=skin[:,[0,1,1,2,2,0]].reshape(-1,2)
        edges=edges[(fraction[edges[:,0]]>=threshold)!=(fraction[edges[:,1]]>=threshold)]
        if not len(edges):raise ValueError("no stock skin boundary for socket")
        a,b=edges.T
        ring=positions[a]+(positions[b]-positions[a])*((threshold-fraction[a])/(fraction[b]-fraction[a]))[:,None]
        center=ring.mean(axis=0)
        normal=np.linalg.svd(ring-center,full_matrices=False)[2][-1]
        outward=(positions[b]-positions[a])*np.sign(fraction[b]-fraction[a])[:,None]
        if outward.mean(axis=0)@normal<0:normal=-normal
        # Limit the cutting plane to this limb, including nearby rigid skin
        # triangles. Other limbs can cross the same infinite plane.
        radius=np.linalg.norm(ring-center,axis=1).max()
        dist=positions@normal
        lateral=positions-center-np.outer((positions-center)@normal,normal)
        local=(np.linalg.norm(lateral,axis=1)<=radius+3)&(abs(dist)<=max(4,abs(center@normal)+5))
        fraction=threshold+np.where(fraction>=threshold,1,-1)*abs(dist)
        fraction[local]=threshold+dist[local]
    # Optional art-directed joint-space plane. Limit it to the local blend
    # region so the same infinite plane cannot include a different limb.
    if "plane" in profile:
        normal=np.asarray(profile["plane"][:3],dtype=float)
        if normal.shape!=(3,) or np.linalg.norm(normal)<1e-8:raise ValueError("invalid cut plane")
        distance=positions@(normal/np.linalg.norm(normal))-float(profile["plane"][3])
        near=(fraction>0)&(fraction<1)
        fraction[near]=np.clip(threshold+distance[near]/float(profile.get("width_cm",5)),0,1)
    if not ((fraction[faces].min(1)<threshold)&(fraction[faces].max(1)>=threshold)).any():
        # A few authored gloves are disjoint islands with no blended joint
        # vertices. Open the actual glove at its proximal end and close both
        # matching rims. The signed distance uses the rig's own finger axis.
        side=zone[-1]
        child="middle_01_"+side
        own=fraction>=threshold
        if not own.any():raise ValueError("no weighted vertices")
        if child in names and zone.startswith("hand_"):
            endpoint=(inv@poses[names.index(child)])[:3,3]
        else:
            endpoint=positions[own].mean(axis=0)
        if np.linalg.norm(endpoint)<0.001:raise ValueError("no distal axis")
        direction=endpoint/np.linalg.norm(endpoint)
        distance=positions@direction
        own=fraction>=threshold
        border=max(0.0,float(distance[own].min())+0.5)
        distances=distance[own]-border
        fraction[own]=threshold+distances*(0.45/max(abs(distances).max(),1))
    return j,inv,positions,fraction,threshold

def build_zone(zone,skel,mesh,profile=None,lod=4,wide=False):
    names,parents,poses=skel;ss,faces,xyz,norm,uv,bones,weights,tangent,sign=mesh
    cut=cut_coordinates(zone,skel,mesh,profile)
    if cut is None:return None
    j,inv,positions,fraction,threshold=cut
    profile=profile or {}
    normals=norm@poses[j][:3,:3]
    normals/=np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-8)
    tangents=tangent@inv[:3,:3].T
    tangents/=np.maximum(np.linalg.norm(tangents,axis=1,keepdims=True),1e-8)
    attrib=np.column_stack([positions,normals,uv,tangents,sign])
    result=[];triangles=0;edges_by_slot={}
    for _,slot,base,tc,first,nv,_ in ss:
        tris=faces[base//3:base//3+tc];ft=fraction[tris]
        inside=tris[ft.min(1)>=threshold]
        mixed=tris[(ft.min(1)<threshold)&(ft.max(1)>=threshold)]
        if not len(inside) and not len(mixed):continue
        ids,inv_ids=np.unique(inside,return_inverse=True)
        vv=list(attrib[ids]);ff=inv_ids.reshape(-1,3).tolist()
        cuts=[]
        for tri in mixed:
            poly=[];enter=leave=None
            for a,bb in zip(tri,np.roll(tri,-1)):
                va,vb=fraction[a],fraction[bb]
                if va>=threshold:poly.append(attrib[a])
                if (va>=threshold)!=(vb>=threshold):
                    point=attrib[a]+(attrib[bb]-attrib[a])*((threshold-va)/(vb-va))
                    poly.append(point)
                    if va>=threshold:leave=point[:3]
                    else:enter=point[:3]
            offset=len(vv);vv.extend(poly)
            ff.extend([[offset,offset+k,offset+k+1] for k in range(1,len(poly)-1)])
            if enter is not None and leave is not None:cuts.append((leave,enter))
        result.append(packed_section(slot,0,vv,ff,wide));triangles+=len(ff)
        if cuts and slot==profile.get("socket_ring_slot",slot):edges_by_slot[slot]=cuts
    # The same ring may cross a sleeve's UV seam or multiple material slots.
    # Give connected edges a common centre; retain separate cuffs/straps.
    neighbors={}; points={}
    def key(p):return tuple(np.rint(p*100).astype(int))
    for cuts in edges_by_slot.values():
        for a,b in cuts:
            ka,kb=key(a),key(b);points[ka]=a;points[kb]=b
            neighbors.setdefault(ka,set()).add(kb);neighbors.setdefault(kb,set()).add(ka)
    centers={}
    for start in neighbors:
        if start in centers:continue
        group={start};stack=[start]
        while stack:
            pending=neighbors[stack.pop()]-group
            group.update(pending);stack.extend(pending)
        center=np.mean([points[p] for p in sorted(group)],axis=0)
        centers.update(dict.fromkeys(group,center))
    for slot,edge in edges_by_slot.items():
        cv=[];cf=[]
        for a,bb in edge:
            center=centers[key(a)]
            normal=np.cross(a-center,bb-center)
            mag=np.linalg.norm(normal)
            if mag<1e-8:continue
            normal/=mag
            i=len(cv)
            tangent=a-center
            tangent/=np.linalg.norm(tangent)
            for p in (center,bb,a):cv.append([*p,*normal,p[1]*.03,p[2]*.03,*tangent,1])
            cf.append([i,i+1,i+2])
        if cf:result.append(packed_section(slot,1,cv,cf,wide))
    if not triangles:return None
    return (b"GP03" if wide else b"GP02")+struct.pack("<HB",len(result),lod)+b"".join(result)
def process(record):
    name,key,rt,utoc,profile=record
    raw=subprocess.check_output([rt,"get",utoc,key])
    names,b=load_mesh(raw);skel=read_skeleton(names,b);mesh=read_lod(b,len(skel[0]))
    parts={zone:build_zone(zone,skel,mesh,profile.get(zone)) for zone in ZONES}
    sizes={}
    for zone,data in parts.items():
        if data is None:raise ValueError(f"{name}/{zone}: no prepared surface")
        dest=TARGET/(name+"__"+zone+".gpart")
        staging=dest.with_suffix(".tmp")
        staging.write_bytes(encode_geometry(data))
        staging.replace(dest)
        sizes[zone]=len(data)
    return sizes
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("retoc");parser.add_argument("utoc");parser.add_argument("names",nargs="*")
    parser.add_argument("--workers",type=int,default=3)
    parser.add_argument("--profiles",type=Path,help="JSON overrides keyed by source mesh then joint")
    a=parser.parse_args();TARGET.mkdir(parents=True,exist_ok=True)
    listing=subprocess.check_output([a.retoc,"list","--path",a.utoc],encoding="utf-8")
    packages={}
    for line in listing.splitlines():
        fields=line.split(maxsplit=3)
        if len(fields)!=4:continue
        path=Path(fields[-1])
        if path.suffix==".uasset" and "/Humans/Prebaked/" in path.as_posix() and path.stem.casefold()==("SK_"+path.parent.name).casefold():
            packages[path.stem]=fields[1]
    selected = a.names or sorted(packages)
    profiles=json.loads(a.profiles.read_text("utf8")) if a.profiles else {}
    errors=[]
    with concurrent.futures.ProcessPoolExecutor(a.workers) as pool:
        future={pool.submit(process,(name,packages[name],a.retoc,a.utoc,profiles.get(name,{}))):name for name in selected}
        for task in concurrent.futures.as_completed(future):
            try:
                sizes=task.result(); print(f"{future[task]}: {len(sizes)} parts; {sum(sizes.values())} source bytes",flush=True)
            except Exception as exc:
                errors.append(f"{future[task]}: {type(exc).__name__} {exc}")
                print(errors[-1],flush=True)
    if errors:raise SystemExit(f"{len(errors)} stock meshes could not be prepared")
if __name__=="__main__":main()
