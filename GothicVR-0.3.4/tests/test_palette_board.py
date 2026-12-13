"""Validate both bevels, the baked wood triangulation and all contact areas."""
import math
from collections import Counter
from pathlib import Path
import re
from PIL import Image, ImageDraw
from lupa import LuaRuntime

base=Path(__file__).resolve().parents[1]
source=(base/"native/GothicVRBridge/Script/GothicVRPaletteBoard.as").read_text(encoding="utf8")
def bevel(name):
    contour=[(float(x),float(y)) for x,y in re.findall(
        name+r"\.Add\(FVector2D\(([-.\d]+),([-.\d]+)\)\)",source)]
    top=[]
    for k,(x,y) in enumerate(contour):
        ax,ay=contour[k-1]
        bx,by=contour[(k+1)%len(contour)]
        step=.23/math.hypot(bx-ax,by-ay)
        top.append((x-(by-ay)*step,y+(bx-ax)*step))
    return top

rim=bevel("Outline")
hole=bevel("Aperture")
assert len(rim)==64 and len(hole)==32
vertices=rim+hole
cap=[tuple(map(int,t)) for t in re.findall(r"Wood\.Cap\((\d+),(\d+),(\d+)\)",source)]
assert len(cap)==len(vertices)
edges=Counter()
for i,j,k in cap:
    (x,y),(a,b),(c,d)=vertices[i],vertices[j],vertices[k]
    assert (a-x)*(d-y)-(b-y)*(c-x)<-1e-6, (i,j,k)
    edges.update(((i,j),(j,k),(k,i)))
for start,n in ((0,64),(64,32)):
    for i in range(n):
        edges[start+i,start+(i+1)%n]+=1
assert all(count==1 and edges[b,a]==1 for (a,b),count in edges.items())
def raster(x,y):
    return (round((x+6)*35),round((y+13)*35))
mask=Image.new("1",(1200,940))
ImageDraw.Draw(mask).polygon([raster(x,y) for x,y in rim],fill=1)
ImageDraw.Draw(mask).polygon([raster(x,y) for x,y in hole],fill=0)
assert not mask.getpixel(raster(-1.50,-9.60))
vm=LuaRuntime(unpack_returned_tuples=True)
art=vm.execute((base/"scripts/gothic_easel_paint.lua").read_text(encoding="utf8"))
zones=[(*art.swatch(i),1.275,1.4) for i in range(1,19)]
zones.extend((u,.5+5.3/19,rx,ry) for u,rx,ry in ((.15,1.45,1.45),(.5,2.1,4.25),(.85,1.45,1.45)))
zones.extend((.12+i*.19,1,1.2,1.2) for i in range(5))
for u,v,rx,ry in zones:
    x,y=12+(.5-v)*19,(u-.5)*20
    for k in range(360):
        a=math.radians(k)
        assert mask.getpixel(raster(x+rx*math.cos(a), y+ry*math.sin(a))), (u,v,k)
assert abs(rim[32][0])<.25 and abs(rim[32][1])<.01
print(f"PASS: {len(zones)} complete contact areas, {len(cap)} triangles per face, open thumb hole, bevel at pinch {rim[32][0]:.2f} cm")
