"""Build optional close faces from the owner's original Build106 models."""
import argparse, concurrent.futures, json, os, struct, subprocess
from pathlib import Path
import numpy as np
from prepare_npc_parts import load_mesh,read_skeleton,read_lod,build_zone
from prepare_close_parts import material_mesh,sections,budget_exterior
from prepare_loose_jaws import transfer,bucket,rigid_dentition
from gpart_storage import load_geometry,store_close

ROOT=Path(__file__).resolve().parents[1]
PARTS=ROOT/'content/GothicVRPreparedParts'
def generate(job):
    key,asset,retoc,pak,out,parts=job
    part=parts/(key+'__head.gpart')
    old=load_geometry(part.read_bytes())
    original=struct.unpack_from('<H',old,4)[0]
    # Preserve the pivot, axis, lever and motion contract of the original .gjaw.
    label=part.stem.lower()
    text=(parts/f'Jaw{bucket(label)}.gjaw').read_text('utf16')
    if '!'+label+'!' not in text:return key,'no jaw'
    entry=text.split('!'+label+'!')[1].split('!')[0]
    src=bytes(ord(s)-256 for s in entry)
    if struct.unpack_from('<H',src,18)[0]!=original:return key,'morph'
    names,b=load_mesh(subprocess.check_output([retoc,'get',pak,asset]))
    sk=read_skeleton(names,b)
    bones,parents,poses=sk
    if 'face_c_jaw' not in bones:return key,'skeleton'
    for level in (0,1,2):
        try:
            detailed=read_lod(b,len(bones),level)
            break
        except (ValueError,AssertionError,IndexError):continue
    else:return key,'skin'
    _,_,xyz,normals,_,indices,weights,_,_=detailed
    moving=np.zeros(len(bones),bool)
    for i,n in enumerate(bones):
        moving[i]=n=='face_c_jaw' or (parents[i]>=0 and moving[parents[i]])
    influence=(moving[indices]*weights).sum(1).clip(0,255).astype('u1')
    if not influence.any():return key,'no motion'
    pose=poses[bones.index('head')]
    inv=np.linalg.inv(pose)
    for lod in (3,2):
        try:
            mesh=material_mesh(b,read_lod(b,len(bones),lod),lod)
            raw=build_zone('head',sk,mesh,lod=lod)
            if not raw:continue
            if len(raw)>550000:
                raw=budget_exterior(raw,550000,True)
            if not raw:continue
            rows=list(sections(raw))
            if not any(cap for _,cap,_,_ in rows):continue
            if not any(250<=tri<=900 and 160<=count<=540 for _,cap,tri,count in rows if not cap):continue
            if not any(2000<=tri<=4000 and count>=1400 for _,cap,tri,count in rows if not cap):continue
        except (ValueError,AssertionError,IndexError):continue
        off=7
        result=bytearray(struct.pack('<HH',original,len(rows)))
        total=0
        for slot,cap,tri,n in rows:
            verts=np.frombuffer(raw,'<i2',count=n*8,offset=off+9).reshape(-1,8)
            off+=9+20*n+6*tri
            w=None
            if not cap:
                p=verts[:,:3].astype(float)/100
                w=transfer(xyz,normals,influence,p@pose[:3,:3].T+pose[:3,3],verts[:,3:6]@inv[:3,:3]/127.,1.3)
                triangles=np.frombuffer(raw,'<u2',3*tri,off-6*tri).reshape(-1,3)
                w=rigid_dentition(verts,triangles,w)
            if w is not None and w.any():
                result.extend(struct.pack('<H',n)+w.tobytes());total+=int((w>0).sum())
            else:result.extend(b'\0\0')
        if not total or len(result)>32000:continue
        high=store_close(raw)
        if high[2:10]!='GV02'.encode('utf-16le'):continue
        header='GF01'+chr(len(result)+256)+''.join(chr(256+x) for x in result)
        final=b'\xff\xfe'+header.encode('utf-16le')+high[2:]
        (out/(key+'.gface')).write_bytes(final)
        return key,lod,len(final),total,len(rows)
    return key,'budget'

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('retoc');parser.add_argument('pak')
    parser.add_argument('--parts',type=Path,default=PARTS)
    parser.add_argument('--out',type=Path)
    parser.add_argument('--workers',type=int,default=4)
    parser.add_argument('--model',action='append')
    args=parser.parse_args()
    args.out=args.out or args.parts/'Faces'
    args.out.mkdir(exist_ok=True,parents=True)
    records=json.loads(Path(__file__).with_name('player_assets_359.json').read_bytes())['models']
    jobs=[]
    for key,spec in records.items():
        path=args.parts/(key+'__head.gpart')
        if spec[1]!='human' or not path.exists():continue
        raw=load_geometry(path.read_bytes())
        if args.model:
            if key not in args.model:continue
        elif raw[6]!=4:continue
        jobs.append((key,spec[0],args.retoc,args.pak,args.out,args.parts))
    with concurrent.futures.ProcessPoolExecutor(args.workers) as pool:
        for record in pool.map(generate,jobs):print(*record,flush=True)
if __name__=='__main__':main()
