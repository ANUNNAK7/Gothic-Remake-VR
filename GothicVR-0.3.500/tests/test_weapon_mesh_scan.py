from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm=LuaRuntime()
vm.execute("""
pickup={};rig={originals={}};scans=0;lookups=0
uevr={api={find_uobject=function(_,n) lookups=lookups+1;return n:match('%.([^%.]+)$') end}}
function mesh(kind)
 return {is_a=function(_,c)return kind==c end,StaticMesh=kind..'Asset',SkeletalMesh=kind..'Asset',bVisible=true}
end
actor={K2_GetComponentsByClass=function(_,c)assert(c=='MeshComponent');scans=scans+1;return parts end}
""")
vm.execute(source[source.index('function pickup.weapon_mesh('):source.index('local function update_weapon(')])
vm.execute("""
local a,b,c=mesh('StaticMeshComponent'),mesh('SkeletalMeshComponent'),mesh('OtherMeshComponent')
parts={c,b};local s,n=pickup.weapon_mesh(actor);assert(n==1 and s.obj==b and s.asset==b.SkeletalMesh)
parts={a,c,b};s,n=pickup.weapon_mesh(actor);assert(n==2)
b.bHiddenInGame=true;s,n=pickup.weapon_mesh(actor);assert(n==1 and s.obj==a)
rig.originals[b]=false;s,n=pickup.weapon_mesh(actor);assert(n==2)
a.StaticMesh=nil;s,n=pickup.weapon_mesh(actor);assert(n==1 and s.obj==b)
b.bVisible=false;s,n=pickup.weapon_mesh(actor);assert(n==0)
assert(scans==6 and lookups==3)
""")
print('PASS: live equipment changes detected in one scan, hidden source and ambiguity preserved')
