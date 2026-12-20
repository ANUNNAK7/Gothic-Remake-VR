"""Exercise the shipped AS intersection and asset classifier using Lua vector operators."""
from pathlib import Path
import re
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / 'native/GothicVRBridge/Script/GothicVRWood.as').read_text(encoding='utf-8')
body = source.split('FVector&out Surface) const\n    {', 1)[1].split('\n    }', 1)[0]
body = re.sub(r'if \(([^\n]+)\) \{ (.+?); \}', r'if (\1) then \2 end', body)
body = re.sub(r'if \(([^\n]+)\) return false;', r'if (\1) then return false end', body)
body = re.sub(r'(\w+) = \(([^()]+)\) \? ([^:;]+) : ([^;]+);', r'\1 = (\2) and (\3) or (\4);', body)
body = re.sub(r'else if \(Cap\) (.+?);', r'elseif Cap then \1;', body)
body = re.sub(r'\)\n( +)Surface = (.*?);\n *else Surface = (.*?);', r') then\n\1Surface = \2;\nelse Surface = \3; end', body)
body = body.replace('else Surface = (XY + DXY * Enter).GetSafeNormal();', 'else Surface = (XY + DXY * Enter).GetSafeNormal() end')
body = re.sub(r'\)\n *\{', ') then', body)
body = re.sub(r'\}\s*else\s*\{', 'else', body)
body = re.sub(r'\}\s*elseif ', 'elseif ', body)
body = re.sub(r'\}', 'end', body)
body = re.sub(r'\b(FVector|bool|float) ', 'local ', body)
body = re.sub(r'(\d)f\b', r'\1', body)
body = re.sub(r'\.(DotProduct|SizeSquared|Size|GetSafeNormal)\(', r':\1(', body)
body = body.replace('Math::', 'math.').replace('math.Max', 'math.max').replace('math.Min','math.min')
body = body.replace('math.Abs','math.abs').replace('math.Sqrt','math.sqrt').replace('&&',' and ').replace('||',' or ')
body = body.replace('return Delta:DotProduct(Surface) < -0.00001;', 'return Delta:DotProduct(Surface) < -0.00001, When, Surface')
lua = LuaRuntime()
lua.execute("""
local M={};M.__index=M
function v(x,y,z) return setmetatable({x=x,y=y,z=z},M) end
M.__add=function(a,b)return v(a.x+b.x,a.y+b.y,a.z+b.z)end
M.__sub=function(a,b)return v(a.x-b.x,a.y-b.y,a.z-b.z)end
M.__mul=function(a,b)return v(a.x*b,a.y*b,a.z*b)end
M.__unm=function(a)return v(-a.x,-a.y,-a.z)end
function M:DotProduct(b)return self.x*b.x+self.y*b.y+self.z*b.z end
function M:SizeSquared()return self:DotProduct(self)end
function M:Size()return math.sqrt(self:SizeSquared())end
function M:GetSafeNormal()return self*(1/math.max(self:Size(),1e-9))end
Foot=v(0,0,0);Axis=v(0,0,1);Length=35;Width=10
""")
lua.execute('function sweep(From,To,Probe,Limit)\n' + body + '\nend')
surface = source.split('FVector SurfacePoint(FVector Center, FVector Normal) const', 1)[1]
surface = surface.split('\n    }', 1)[0].split('{', 1)[1]
surface = re.sub(r'\b(FVector|float) ', 'local ', surface)
surface = re.sub(r'(\d)f\b', r'\1', surface)
surface = re.sub(r'\.(DotProduct|Size|GetSafeNormal)\(', r':\1(', surface)
surface = surface.replace('Math::Abs','math.abs').replace('Math::Min','math.min').replace('Math::Clamp','clamp')
surface = re.sub(r'if \(([^\n]*)\)\s*\{', r'if \1 then', surface).replace('}', 'end')
surface = surface.replace('AlongNormal > 0.0 ? Length : 0.0','(AlongNormal > 0.0 and Length or 0.0)')
lua.execute('function clamp(x,lo,hi)return math.max(lo,math.min(hi,x))end\nfunction surface(Center,Normal)\n'+surface+'\nend')
lua.execute("""
local side=surface(v(4,0,19),v(1,0,0))
assert(side.x==10 and side.z==19) -- deep overlap: the bark is still at 10
local cap=surface(v(4,0,32),v(0,0,1));assert(cap.x==4 and cap.z==35)
local rim=surface(v(11,0,36),v(0,0,1));assert(rim.x==10 and rim.z==35)
local bottom=surface(v(2,0,-1),v(0,0,-1));assert(bottom.x==2 and bottom.z==0)
""")
assert 'Synth.ImpactPoint = Stem.SurfacePoint(Synth.Location, Normal)' in source
assert 'Synth.PenetrationDepth = Math::Max' in source
lua.execute("""
local ok,t,n=sweep(v(-20,0,10),v(30,0,10),2,1);assert(ok and math.abs(t-.16)<1e-6 and n.x<-.99)
ok,t,n=sweep(v(0,0,45),v(0,0,25),2,1);assert(ok and math.abs(t-.4)<1e-6 and n.z>.99)
assert(not sweep(v(-20,0,10),v(30,0,10),2,.1))
assert(not sweep(v(0,0,45),v(10,0,45),2,1))
assert(not sweep(v(-10,0,10),v(-20,0,10),2,1))
assert(not sweep(v(-12,0,10),v(-12,10,10),2,1))
Foot=v(500,0,0);assert(not sweep(v(-20,0,10),v(30,0,10),2,1))
Axis=v(1,0,0);ok,t,n=sweep(v(550,0,0),v(530,0,0),2,1);assert(ok and n.x>.99)
""")
classifier = source.split('int WoodKind(', 1)[1].split('FString N =', 1)[1].split('\n    }', 1)[0]
classifier = classifier.split(';', 1)[1].replace('||', ' or ')
classifier = re.sub(r'//[^\n]*', '', classifier)
classifier = re.sub(r'N\.Contains\("([^"]+)"\)', r'N:find("\1",1,true)', classifier)
classifier = re.sub(r'N\.StartsWith\("([^"]+)"\)', r'N:find("^\1")', classifier)
classifier = re.sub(r'\) return (\d);', r') then return \1 end', classifier)
lua.execute('function kind(N)\n' + classifier + '\nend')
for name in ('SM_Cutting_Stump', 'SM_SnowyStump_01', 'SM_LOD_Spruce_Cheap_New', 'SM_Tree_Birch_01', 'SM_Sapling_02'):
    assert lua.globals().kind(name.lower()) > 0, name
for name in ('SM_Skeleton_01', 'SM_Skeleton_LegR_04', 'SM_Hangmantree', 'SM_Gibbet_01', 'SM_Cage_06', 'SM_MERGED_SM_OldWoodBoards_894_Balcony_HangingTree_HangedMan_02', 'SM_Sawmill_Log_01', 'SM_Firewood_02', 'SM_Wagon_01'):
    assert lua.globals().kind(name.lower()) == 4, name
# A fallback for a spruce with authored trunk capsules must not use the much wider crown.
assert 'for (const FKSphylElem& E : Body.AggGeom.SphylElems)' in source
assert 'if (HasTrunk) return;' in source
assert 'Stem.Width=Rad; Stem.SearchWidth=Rad+3.0f' in source
assert 'H.SetActor(P.Source.GetOwner()); H.SetComponent(P.Source)' in source
assert 'NewQuery.SetVisibility(false)' in source and 'NewQuery.SetCastShadow(false)' in source
for name in ('SM_NCMages_TreePot', 'SM_Street_01', 'SM_Spine', 'SM_Pineapple', 'SM_PineCones_03', 'SM_Tree_Leaves',
             'SM_StairsTreeB_01', 'SM_BookShelf_Oak', 'SM_Oak_Chest', 'SM_Cloak', 'SM_Bowl_Pine'):
    assert lua.globals().kind(name.lower()) == 0, name
print("PASS: stem side and stump top, earlier wall, tangential escape, displaced/rotated instance and cooked asset names")
