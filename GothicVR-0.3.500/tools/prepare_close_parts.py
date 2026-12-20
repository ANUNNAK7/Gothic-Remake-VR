"""Bake bounded close-up model geometry from earlier Build106 render LODs.

The section table resolves material slots before clipping. Build both sides
from the same source triangles. Retain the proven base part if a closer
surface lacks a usable seam or exceeds the runtime decode budget.
"""
import argparse
import concurrent.futures
import json
import os
from pathlib import Path
import struct
import subprocess
import numpy as np
from prepare_npc_parts import load_mesh,read_skeleton,read_lod,build_zone
from bake_proximal_skin import collar,ZONES
from gpart_storage import load_geometry,encode_geometry

BUILD=Path(__file__).resolve().parents[1]
def material_mesh(export,mesh,lod):
    sections=mesh[0]
    pos=-1
    for _ in range(lod+1):
        pos=export.find(bytes.fromhex("801f0040"),pos+1)
        if pos<0 or pos>280000:raise ValueError("unrecognized LOD settings")
    start=pos-4-4*len(sections)
    if start>=0 and struct.unpack_from("<I",export,start)[0]==len(sections):
        mapping=struct.unpack_from(f"<{len(sections)}i",export,start+4)
    elif export[pos-4:pos]==bytes(4) and bytes.fromhex("802b02") in export[max(0,pos-25):pos-8]:
        mapping=[-1]*len(sections)
    else:raise ValueError("unrecognized cooked material table")
    out=[]
    for section,slot in zip(sections,mapping):
        if not -1<=slot<512:raise ValueError("invalid donor slot")
        out.append((section[0],slot if slot>=0 else section[1],*section[2:]))
    return (out,*mesh[1:])

def sections(data):
    off=7
    for _ in range(struct.unpack_from('<H',data,4)[0]):
        slot,cap,tri,n=struct.unpack_from('<HBIH',data,off)
        end=off+9+n*20+tri*6
        if end>len(data):raise ValueError("truncated geometry")
        yield slot,cap,tri,n
        off=end
    if off!=len(data):raise ValueError("section size")

def budget_exterior(data,limit,adaptive=False):
    """Collapse very near interior vertices. All boundaries, UV seams and caps stay intact."""
    if len(data)<=limit:return data
    if len(data)>2500000:return None
    scale=10 if data[:4]==b'GP03' else 100
    rims=set()
    if adaptive:
        pos=7
        for slot,cap,tri,n in sections(data):
            if cap:
                v=np.frombuffer(data,"<i2",n*8,pos+9).reshape(n,8)
                rims.update(map(tuple,v[:,:3]))
            pos+=9+20*n+6*tri
    for cell_cm in ((0.45,0.85,1.4) if adaptive else (0.32,0.65,1.25)):
        offset=7
        output=[data[:7]]
        for slot,cap,tri,n in sections(data):
            size=9+20*n+6*tri
            block=data[offset:offset+size];offset+=size
            if cap or tri<150:output.append(block);continue
            v=np.frombuffer(block,'<i2',n*8,9).reshape(n,8)
            tangent=np.frombuffer(block,'i1',n*4,9+16*n).reshape(n,4)
            faces=np.frombuffer(block,'<u2',tri*3,9+20*n).reshape(-1,3)
            edges=np.concatenate((faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]])).astype(np.int32)
            edges.sort(axis=1)
            code=(edges[:,0].astype(np.int64)<<16)|edges[:,1]
            edges,multiplicity=np.unique(code,return_counts=True)
            borders=edges[multiplicity!=2]
            boundary=np.zeros(n,bool);boundary[borders>>16]=True;boundary[borders&65535]=True
            islands=np.zeros(n,dtype=np.int32)
            if adaptive:
                # Fine alpha cards, teeth and overlapping shells stay separate.
                # Preserve the cut rim exactly; permit small edge collapses only
                # inside the same topologically connected material island.
                islands=np.arange(n)
                for _ in range(64):
                    prior=islands.copy()
                    np.minimum.at(islands,faces[:,0],prior[faces[:,1]])
                    np.minimum.at(islands,faces[:,1],prior[faces[:,2]])
                    np.minimum.at(islands,faces[:,2],prior[faces[:,0]])
                    islands=islands[islands]
                    if np.array_equal(prior,islands):break
                boundary=np.array([tuple(t) in rims for t in v[:,:3]])
            # Distinct normals, tangent signs and UV islands cannot be merged.
            cell=np.rint(v[:,:3].astype(float)/(scale*cell_cm)).astype(np.int32)
            keys=np.column_stack((cell,(v[:,3:6].astype(np.int32)+127)//52,v[:,6:8]//(32 if scale==10 else 256),tangent[:,3],islands,np.where(boundary,np.arange(n)+1,0)))
            _,idx,labels=np.unique(keys,axis=0,return_index=True,return_inverse=True)
            mapped=labels[faces]
            mapped=mapped[(mapped[:,0]!=mapped[:,1])&(mapped[:,1]!=mapped[:,2])&(mapped[:,2]!=mapped[:,0])]
            if not len(mapped):output.append(block);continue
            output.extend((struct.pack('<HBIH',slot,0,len(mapped),len(idx)),v[idx].tobytes(),tangent[idx].tobytes(),mapped.astype('<u2').tobytes()))
        result=b''.join(output)
        if len(result)<=limit:return result
    return None
def replace(path,data):
    tmp=path.with_suffix(".writing")
    tmp.write_bytes(data);os.replace(tmp,path)

def bake(job):
    name,spec,retoc,pack,base,output,only_missing=job
    base=Path(base);output=Path(output)
    names,b=load_mesh(subprocess.check_output([retoc,'get',pack,spec[0]]))
    sk=read_skeleton(names,b)
    human=spec[1]=='human'
    parts=sorted(base.glob(name+"__*.gpart"))
    if not parts:return name,[]
    old=load_geometry(parts[0].read_bytes())[6]
    choices=[i for i in (max(old-2,0),old-1) if 0<=i<old]
    meshes={}
    for lod in dict.fromkeys(choices):
        try:meshes[lod]=material_mesh(b,read_lod(b,len(sk[0]),lod),lod)
        except (ValueError,AssertionError,IndexError):continue
    # Some authored LODs have a custom section table. For these models retain
    # the proven UV/material of the distant mesh and sample shape from LOD0.
    reference=next(iter(meshes.values()),None)
    if reference is None:
        try:reference=read_lod(b,len(sk[0]),0)
        except (ValueError,AssertionError,IndexError):pass
    bands={}
    if human:
        stored=((output if only_missing else base)/'Collars'/(name+'.gcollar')).read_text('utf16')
        raw=(np.fromiter(map(ord,stored[4:]),dtype='<u2')-256).astype('u1').tobytes()
        offs=list(struct.unpack_from('<12I',raw))+[len(raw)]
        bands={z:raw[a:d] for z,a,d in zip(ZONES,offs,offs[1:])}
    rows=[]
    for path in parts:
        zone=path.stem.rsplit('__',1)[1]

        previous=load_geometry(path.read_bytes())
        if only_missing and (output/path.name).read_bytes()!=path.read_bytes():continue
        oldtri=sum(t for _,cap,t,_ in sections(previous) if not cap)
        candidates=[]
        for refine,lod,mesh in [(r,k,m) for r in (0,1,2) for k,m in meshes.items()]:
            profile={"socket_ring_slot":2} if name=="SK_Molerat" else None
            try:
                try:new=build_zone(zone,sk,mesh,profile,lod)
                except ValueError:new=build_zone(zone,sk,mesh,profile,lod,wide=True)
                if not new:continue
                ss=list(sections(new))
                t=sum(x[2] for x in ss if not x[1])
                # Keep the contact-time workload bounded, including cut caps.
                limit=max(len(previous),min(340000,100000+len(previous)*3))
                if len(new)>limit:
                    if not refine:continue
                    new=budget_exterior(new,limit,refine==2)
                    if new is None:continue
                    ss=list(sections(new));t=sum(x[2] for x in ss if not x[1])
                if {x[1] for x in ss}!={0,1} or t<=oldtri:continue
                band=collar(zone,sk,mesh) if zone in bands else None
                if band is not None and len(band)>max(len(bands[zone])*3,32000):continue
                candidates.append((new,lod,t,band))
                break
            except (ValueError,AssertionError,IndexError,OverflowError):continue
        if not candidates and reference is not None:
            from project_close_edges import refine
            detail=refine(previous,reference,sk,zone)
            if detail:
                t=sum(x[2] for x in sections(detail) if not x[1]);candidates.append((detail,old,t,None))
        if not candidates:rows.append((zone,oldtri,oldtri,old,old,len(previous),len(previous)));continue
        new,lod,t,band=candidates[0]
        if band is not None:bands[zone]=band
        replace(output/path.name,encode_geometry(new))
        rows.append((zone,oldtri,t,old,lod,len(previous),len(new)))
    if human and any(z in ZONES and lo!=ln for z,_,_,lo,ln,*_ in rows):
        chunks=[bands[z] for z in ZONES]; off=np.cumsum([48]+[len(c) for c in chunks[:-1]])
        raw=struct.pack('<12I',*off)+b''.join(chunks)
        replace(output/'Collars'/(name+'.gcollar'),b'\xff\xfe'+'GC01'.encode('utf-16le')+(np.frombuffer(raw,'u1').astype('<u2')+256).tobytes())
    return name,rows

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('retoc');parser.add_argument('utoc');parser.add_argument('baseline',type=Path);parser.add_argument('output',type=Path);parser.add_argument('report',type=Path)
    parser.add_argument('--only-missing',action='store_true');parser.add_argument('--model',action='append');parser.add_argument('--workers',type=int,default=5)
    args=parser.parse_args()
    models=json.loads((BUILD/'tools/player_assets_359.json').read_text())['models']
    keys=args.model or sorted(models)
    report={}
    with concurrent.futures.ProcessPoolExecutor(args.workers) as pool:
        futures={pool.submit(bake,(n,models[n],args.retoc,args.utoc,args.baseline,args.output,args.only_missing)):n for n in keys}
        for f in concurrent.futures.as_completed(futures):
            n=futures[f]
            try:_,report[n]=f.result()
            except Exception as e:report[n]={'error':repr(e)}
            if len(report)%50==0:print(len(report),'models',flush=True)
    args.report.write_text(json.dumps(report,separators=(',',':'),sort_keys=True),'utf8')
    print(len(report),'models;',sum(isinstance(r,dict) for r in report.values()),'failed',flush=True)
if __name__=='__main__':main()






