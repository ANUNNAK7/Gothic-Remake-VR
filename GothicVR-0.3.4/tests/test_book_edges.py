"""Check outward winding and nondegenerate UVs for all four book edges."""
import math
from pathlib import Path
from lupa import LuaRuntime
base=Path(__file__).resolve().parents[1]
asrc=(base/'native/GothicVRBridge/Script/GothicVRHandDocument.as').read_text('utf8')
lua=(base/'scripts/gothic_paper_map.lua').read_text('utf8')
assert 'Back.Add(Base);Back.Add(Base+(J==0 ? 2 : 1))' in asrc
assert 'Back.Add(Base);Back.Add(Base+(Edge==0 ? 1 : 2))' in asrc
assert 'BackUV.Add(FVector2D(U0,0.98));BackUV.Add(FVector2D(U1,0.98))' in asrc
assert 'BackUV.Add(FVector2D(0.04,0.02));BackUV.Add(FVector2D(0.96,0.02))' in asrc
assert 'BookLeaf.Capture(Surface,V,N,UV,Idx)' in asrc
block=lua[lua.index('            if model.document and model.document.Book then\n                model.document:ApplyBookEdge'):];block=block[:block.index('                pcall(function()')]
vm=LuaRuntime()
vm.execute('local n=0;local node={};local function run(model)\n'+block+' end end\n'+'''
run({});run({document={Book=false}});run({document={Book=true,ApplyBookEdge=function(_,component)assert(component==node);n=n+1 end}});assert(n==1)
''')
# Cross product for a clockwise UE face points opposite the outward normal.
from numpy import array,cross,dot
for axis in (0,1):
 for side in (0,1):
    p=[array([0.,0.,0.]),array([0.,0.,0.]),array([0.,0.,1.]),array([0.,0.,1.])]
    p[1][1-axis]=1;p[3][1-axis]=1
    outward=array([0.,0.,0.]);outward[axis]=2*side-1
    order=(0,1,2,2,1,3) if (axis==1)==(side==0) else (0,2,1,2,3,1)
    for a,b,c in (order[:3],order[3:]):
        assert dot(cross(p[c]-p[a],p[b]-p[a]),outward)<0
print("PASS: four outward walls, separate leaf UVs and book-only material")
