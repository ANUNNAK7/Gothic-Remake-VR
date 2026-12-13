from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf8")
lua = LuaRuntime()
lua.execute("""
Core={};pickup={};state={ticks=1}
live=function(o)return o and o.alive end
StructObject={new=function()return {}end};uevr={api={find_uobject=function()return {}end}}
sys={}
function sys:SphereTraceSingle(pawn,a,b,r,channel,complex,ignore,debug,hit)
    assert(channel==0 and complex);hit.Time=exact_time;return exact_time~=nil
end
function sys:LineTraceSingle(pawn,a,b,channel,complex,ignore,debug,hit)
    assert(channel==0 and complex);hit.Time=exact_time;return exact_time~=nil
end
scans=0;sweeps=0;near=1
pawn={};pickup.runtime_pawn=pawn
runtime={alive=true};pickup.runtime=runtime
function runtime:GetVRWoodCount() scans=scans+1;return near end
function runtime:SweepVRWood(a,b,r,limit,hit)
    assert(r>0 and a~=b);sweeps=sweeps+1;last_radius=r;last_limit=limit
    if wood_time and wood_time<=limit then hit.Time=wood_time;hit.Component='stump';return true end
    return false
end
p={};q={};original={};
function sweep(r,h) return Core.world_sweep(pawn,sys,p,q,r,{},h or original,{}) end
""")
lua.execute(source[source.index("function pickup.trunk_hit("):source.index("pickup.world_sweep=Core.world_sweep")])
lua.execute("""
wood_time=.31;local ok,wood=sweep(2);assert(ok and wood~=original and wood.Component=='stump')
exact_time=.2;local _,nearer=sweep(2);assert(nearer==original and nearer.Time==.2 and last_limit==.2)
exact_time=.31;assert(select(2,sweep(2))==original)
exact_time=.8;ok,wood=sweep(nil);assert(ok and wood.Time==.31 and last_radius==.1)
local _,other=sweep(2,wood);assert(other~=wood and scans==1)
exact_time=0;local prev=sweeps;assert(select(2,sweep(2))==original and sweeps==prev)
state.ticks=2;near=0;exact_time=nil;assert(not sweep(2));assert(not sweep(2) and scans==2 and sweeps==prev)
state.ticks=3;runtime.alive=false;assert(not sweep(2) and scans==2)
state.ticks=4;runtime.alive=true;near=1;pickup.runtime_pawn={};assert(not sweep(2) and scans==2)
pickup.runtime_pawn=pawn;exact_time=.45;runtime.SweepVRWood=function()error('unavailable')end
assert(select(2,sweep(2))==original);assert(original.Time==.45)
""")
print("PASS: native wood contacts preserve nearer/equal ordinary hits, reuse typed results and skip empty/stale sessions")
