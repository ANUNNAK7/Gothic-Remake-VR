"""Replay blade obstruction on limb, weapon, surface, corpse and empty sweeps."""
import sys
from pathlib import Path
from statistics import median
from time import perf_counter

from lupa import LuaRuntime


build = Path(__file__).resolve().parents[1]


def replay(folder):
    src = (folder / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(src)
    body = src[src.index("local function obstruction(from,to,swept)"):].split("local span=obstruction", 1)[0]
    return lua.execute("""
    local pickup, rig, cfg, state = {}, {}, {}, {ticks=1}
    local function v(x,y,z) return {x=x,y=y,z=z} end
    local function e(x,y,z) return {X=x,Y=y,Z=z} end
    local sh={box_active=true,box_tick=1,box_wrist=v(0,0,0),box_center=v(0,4,0),
        box_index=v(-1,5,0),box_pinky=v(2,5,0),forearm={active=true,tick=1,a=v(0,0,0),b=v(0,-15,0)}}
    pickup.l=sh
    local from,to,copies,traces,body_queries,inputs,impacts,mode
    local function diagnostic_vec(p)
        if p==from or p==to then copies=copies+1 end
        return v(p.X,p.Y,p.Z)
    end
    local pawn,sys,ignored,color,character,hit={},{},{},{},{},{}
    local weapons={{a=v(0,16,0),b=v(0,30,0),actor='enemy'}}
    local bodies,corpse_bodies={},{}
    local fast,was_blocked,submitted_body,dt=false,false,false,.02
    local function live(x) return x~=nil end
    local function hit_actor() return {is_a=function() return false end} end
    pickup.runtime={QueueEnvironmentImpact=function() impacts=impacts+1 return true end}
    function pickup.world_sweep(_,_,p,q)
        assert(p==from and q==to)
        traces=traces+1
        return mode==1,{Time=.1,ImpactPoint=e(0,0,0),ImpactNormal=e(-1,0,0)}
    end
    function pickup.body_hit(list)
        body_queries=body_queries+1
        assert(list==(fast and corpse_bodies or bodies))
        if mode==2 or mode==3 then return {normal=v(-1,0,0),point=v(0,0,0)},.2 end
    end
    function pickup.body_input() inputs=inputs+1 end
    """ + body + """
    return function(frames)
        copies,traces,body_queries,inputs,impacts=0,0,0,0,0
        local sum, enemy, count=0,0,0
        for frame=1,frames do
            submitted_body=false;rig.impact_sent=false
            for i=1,12 do
                mode=(frame+i)%6;fast=mode==1 or mode==3
                local y=(i%5)*9-12
                from=e(-20,y,0);to=e(20,y,0)
                local r=obstruction(from,to,true)
                if r then
                    sum=sum+r.time+r.point.x+r.normal.x
                    count=count+1
                    if r.opponent then enemy=enemy+1 end
                end
            end
        end
        return copies,traces,body_queries,inputs,impacts,sum,count,enemy
    end
    """)


frames = 90
source = (build / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
helper = source[source.index("function pickup.blade_trace_types()"):].split("local function update_contact", 1)[0]
cache_test = LuaRuntime()
cache_test.execute("""
pickup, contact = {}, {}
local finds=0
local available=false
local cls={get_class_default_object=function(self) return self end}
uevr={api={find_uobject=function(self,name)
    finds=finds+1
    if name:find('GothicCharacter') and not available then return nil end
    return cls
end}}
""" + helper + """
assert(not pickup.blade_trace_types().character and not contact.trace_types)
available=true
local t=pickup.blade_trace_types()
assert(t.character and finds==10)
for i=1,90 do assert(pickup.blade_trace_types()==t) end
assert(finds==10)
""")
run = replay(build)
actual = run(frames)
assert actual[:3] == (frames * 24, frames * 12, frames * 12)
assert actual[3] == frames and actual[4] == frames and actual[7] > 0
baseline = build.parent / "GothicVR-0.3.270"
if baseline.exists():
    old = replay(baseline)
    for hz in (24, 45, 90):
        a, b = old(hz), run(hz)
        assert a[1:] == b[1:] and a[0] > b[0]
    print(f"90 frames, endpoints copied {old(frames)[0]} -> {actual[0]}, {actual[1]} world sweeps")
    if "--bench" in sys.argv:
        times = [[], []]
        for cycle in range(10):
            for idx in ((0, 1) if cycle%2 == 0 else (1, 0)):
                start = perf_counter()
                (old,run)[idx](1000)
                times[idx].append((perf_counter()-start)*1000)
        print("12,000 synthetic obstructions, paired median ms:", *(round(median(t), 2) for t in times))
print("PASS: one coordinate pair per obstruction, matching world, body, clash and impact results")
