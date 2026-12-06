"""Fit the folded sheet to the printable area shared by Build106's nine charts."""
from pathlib import Path
import argparse
import re
import struct
import numpy as np
from PIL import Image, ImageDraw

build = Path(__file__).resolve().parents[1]
bridge = build / 'native/GothicVRBridge/Script'
src = bridge / 'GothicVRPaperInk.as'
dst = bridge / 'GothicVRChartOutline.as'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('atlases', type=Path, help='Directory containing the extracted Build106 map textures')
parser.add_argument('--write', action='store_true', help='Update the generated AngelScript geometry')
args = parser.parse_args()
width, height, step = 3840, 2160, 24
assets = args.atlases
names = 'Overworld Overworld_Complete Overworld_Both Overworld_Cliff OldMineOCSC OldMineSC Overworld_OldMine Focus FocusComplete'.split()
opaque = np.ones((height,width),bool)
for name in names:
    data = next(assets.rglob('T_Map_'+name+'.uexp')).read_bytes()
    assert b'PF_DXT5' in data[:120]
    img = Image.frombytes('RGBA',(width,height),data[120:120+width*height],'bcn',3)
    opaque &= np.asarray(img)[:,:,3] >= 240

def intervals(bits):
    borders = np.flatnonzero(np.diff(np.r_[False,bits,False]))
    return [(a+3,b-3) for a,b in borders.reshape(-1,2) if b-a>16]

# Each trapezoid stays inside one fully opaque horizontal interval across its
# entire height. At tears where a span splits, keep the separate solid pieces.
edges = [intervals(np.all(opaque[max(0,y-step-3):min(height,y+step+3)],axis=0)) for y in range(0,height+1,step)]
spans=[]
for i,(top,bot) in enumerate(zip(edges,edges[1:])):
    y = i*step
    for l,r in intervals(np.all(opaque[max(0,y-3):min(height,y+step+3)],axis=0)):
        upper=[(a,b) for a,b in top if l<=a<b<=r]
        lower=[(a,b) for a,b in bot if l<=a<b<=r]
        for a,b in upper:
            for c,d in lower:
                if min(b,d)<=max(a,c): continue
                if len(upper)>1 or len(lower)>1:
                    u,v=max(a,c),min(b,d)
                    spans.append((y,y+step,u,v,u,v))
                else: spans.append((y,y+step,a,b,c,d))

# Intersect every fold triangle with its strip. Preserving the original plane
# makes PaperUVAt and PaperPoint exact at folds and on the printable outline.
source=src.read_text('utf8')
old=np.array([[float(x) for x in line.split(',')] for line in re.findall(r'default AddPaperVertex\(([^)]+)\)',source)])
faces=np.array([[int(x) for x in line.split(',')] for line in re.findall(r'default AddPaperTriangle\(([^)]+)\)',source)])
coords=old[:,3:]*[width,height]
def cross(a,b): return a[0]*b[1]-a[1]*b[0]
def clip(poly,a,b):
    result=[]; prev=poly[-1]; h=cross(b-a,prev-a)
    for point in poly:
        k=cross(b-a,point-a)
        if (h>=0)!=(k>=0): result.append(prev+(point-prev)*(h/(h-k)))
        if k>=0: result.append(point)
        prev,h=point,k
    return result
verts=[]; idx={}; tris=[]; coverage=Image.new('1',(width,height)); draw=ImageDraw.Draw(coverage)
for y0,y1,l0,r0,l1,r1 in spans:
    q=np.array([(l0,y0),(r0,y0),(r1,y1),(l1,y1)])
    draw.polygon([tuple(map(int,v)) for v in q],fill=1)
    for face in faces:
        xy=coords[face]
        if np.any(xy.max(axis=0)<q.min(axis=0)) or np.any(xy.min(axis=0)>q.max(axis=0)): continue
        poly=list(xy)
        for a,b in zip(q,np.roll(q,-1,axis=0)):
            poly=clip(poly,a,b)
            if len(poly)<3: break
        if len(poly)<3: continue
        row=[]
        for point in poly:
            key=tuple(np.round(point,5))
            if key not in idx:
                w=np.linalg.solve((xy[1:]-xy[0]).T,point-xy[0])
                pos=old[face[0],:3]+w@(old[face[1:],:3]-old[face[0],:3])
                idx[key]=len(verts);verts.append([*pos,*(point/[width,height])])
            row.append(idx[key])
        for j in range(1,len(row)-1):
            if abs(cross(poly[j]-poly[0],poly[j+1]-poly[0]))>1e-5:tris.append((row[0],row[j],row[j+1]))
visible=np.asarray(coverage)
print('vertices',len(verts),'triangles',len(tris),'spans',len(spans),'min coverage',visible.sum()/opaque.sum(),'exposed',np.count_nonzero(visible & ~opaque))
assert not (visible & ~opaque).any() and visible.sum()/opaque.sum()>.94

# Positions are signed millimetre fractions (0.001 cm), UVs are unsigned
# normalized words. Reuse the game's existing hex geometry reader on first use.
# Plain string storage avoids thousands of reflected default initializer calls.
vertex_data=b''.join(struct.pack('<hhhHH',*(round(v*1000) for v in p[:3]),*(round(v*65535) for v in p[3:])) for p in verts)
index_data=b''.join(struct.pack('<3H',*f) for f in tris)
lines=['// Generated from the nine shipped chart silhouettes by chart_outline.py.',
       'namespace GothicVRChartOutline','{']
for name,data in [('Vertices',vertex_data),('Indices',index_data)]:
    raw=data.hex()
    lines += ['    FString '+name+'()','    {','        FString Data;']
    lines += ['        Data+="'+raw[i:i+1024]+'";' for i in range(0,len(raw),1024)]
    lines += ['        return Data;','    }']
lines += ['    void GetSpans(TArray<int>& Values)','    {']
for y0,y1,l0,r0,l1,r1 in spans:
    lines.append('        '+''.join(f'Values.Add({v});' for v in (y0,l0,r0,l1,r1)))
lines += ['    }','}']
out='\n'.join(lines)+'\n'
if args.write:dst.write_text(out,'utf8')
else:assert dst.read_text('utf8')==out
