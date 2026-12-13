"""Read the optional high detail model, bind its jaw to the existing articulation and verify eye/mouth islands."""
from pathlib import Path
import struct
import sys
import numpy as np

BUILD=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BUILD/"tools"))
from gpart_storage import load_geometry
from prepare_close_parts import sections
from prepare_loose_jaws import bucket

parts=BUILD/"content"/"GothicVRPreparedParts"
def verify(file):
    content=file.read_bytes()
    text=content.decode("utf16")
    assert text[:4]=="GF01"
    length=ord(text[4])-256
    assert 4<length<=32000
    weights=bytes(ord(s)-256 for s in text[5:5+length])
    original,count=struct.unpack_from("<HH",weights)
    model=file.stem+"__head"
    raw=load_geometry((parts/(model+".gpart")).read_bytes())
    assert raw[6]==4 and len(list(sections(raw)))==original
    key=model.lower()
    source=(parts/f"Jaw{bucket(key)}.gjaw").read_text("utf16").split("!"+key+"!")[1].split("!")[0]
    assert struct.unpack_from("<H",bytes(ord(s)-256 for s in source[:20]),18)[0]==original
    current=load_geometry(content[:2]+content[(6+length)*2:])
    assert current[:4]==b"GP02" and 2<=current[6]<4 and len(current)<=550000
    rows=list(sections(current))
    assert len(rows)==count and any(c for slot,c,t,n in rows)
    pos=7
    off=4
    eyes=teeth=False
    for slot,cap,tri,n in rows:
        xyz=np.frombuffer(current,"<i2",n*8,pos+9).reshape(-1,8)[:,:3].astype(float)/100
        uv=np.frombuffer(current,"<i2",n*8,pos+9).reshape(-1,8)[:,6:].astype(float)/2048
        indices=np.frombuffer(current,"<u2",3*tri,pos+9+20*n)
        assert indices.max()<n and np.isfinite(uv).all()
        pos+=9+20*n+tri*6
        size=struct.unpack_from("<H",weights,off)[0];off+=2
        w=np.frombuffer(weights,"u1",size,off);off+=size
        assert size in (0,n) and not (cap and size)
        if cap:continue
        if 160<=n<=540 and 250<=tri<=900 and xyz[:,0].min()>3.5 and xyz[:,1].max()<-5 and abs(xyz[:,2]).max()<6:
            assert not size and xyz[:,2].min()<-2 and xyz[:,2].max()>2
            eyes=True
        if tri>=2000 and n>=1400 and abs(xyz[:,2]).max()<5 and np.ptp(uv,axis=0).min()>.93:
            assert size and (w==0).sum()>150 and (w>230).sum()>150
            teeth=True
    assert off==len(weights) and pos==len(current)
    assert eyes and teeth,(file.name,eyes,teeth)
    return sum(t for _,c,t,n in rows if not c)

if __name__=="__main__":
    runtime=(BUILD/"native/GothicVRBridge/Script/GothicVRPreparedParts.as").read_text("utf8")
    assert "!Supports(Target) || !Target.IsDead()) return false;" in runtime
    assert 'FPaths::ProjectContentDir()+"GothicVRPreparedParts/Faces/"' in runtime
    assert 'if (Human && Source==Target.Mesh && Bone==n"head" && Lod==4)' in runtime
    assert runtime.index("Jaw.Load(Path,Sections)")<runtime.index("LoadFaceDetail(Source,R,Jaw")
    files=sorted((parts/"Faces").glob("*.gface"))
    assert files
    total=[verify(file) for file in files]
    print(f"PASS: {len(total)} closer human heads, stationary eye pairs and independently articulated teeth, {min(total)}..{max(total)} exterior triangles")
