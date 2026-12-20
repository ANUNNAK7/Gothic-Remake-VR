"""Cross-check repeated, clipped and exactly tangent queries against the 387 implementation."""
from pathlib import Path
import runpy
from lupa.lua54 import LuaRuntime

test = Path(__file__).resolve()
fixture = runpy.run_path(str(test.with_name("test_body_sweep_bounds.py")))
before = test.parents[2] / "GothicVR-0.3.387/scripts/gothic_vr.lua"
current = fixture['NEW']


def tangents(source):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.execute("""
        pickup={}; state={ticks=1}
        live=function(x) return x~=nil end
        diagnostic_vec=function(v) return v end
        json={dump_file=function() end}
    """)
    lua.execute(source[source.index('function pickup.body_socket('):
                       source.index('function pickup.remember_body_surface(')])
    return lua.execute("""
        local calls,reads,traces=0,0,0
        local sweep=Core.capsule_sweep
        Core.capsule_sweep=function(...)
            calls=calls+1
            return sweep(...)
        end
        local pos,parts={},{}
        local body={actor={get_full_name=function()return 'test' end},parts=parts,corpse=true,trace_supported=true}
        local mesh={};body.mesh=mesh
        function mesh:GetSocketLocation(k) reads=reads+1;return pos[k] end
        function mesh:K2_SphereTraceComponent() traces=traces+1;return false end
        function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
        uevr={api={find_uobject=function() return {} end}}
        StructObject={new=function()return {}end}
        for i=1,10 do
            pos[i]={x=175000.1,y=-79000.3,z=i*20}
            parts[i]={i,i,3}
        end
        local hits,results=0,{}
        for tick=1,12 do
            state.ticks=tick
            for _,p in ipairs(pos) do p.x=p.x+0.125 end
            for i=1,24 do
                local p=pos[i%10+1]
                local a={x=p.x-12,y=p.y+4+(i%3-1)*1e-8,z=p.z}
                local b={x=p.x+12,y=a.y,z=a.z}
                local c,t=pickup.body_hit({body},a,b,i%2==0 and .5 or 1,1,true)
                if c then
                    hits=hits+1
                    results[#results+1]=string.format('%d %d %d %a %a %a',tick,i,c.bone,t,c.point.x,c.normal.y)
                end
            end
        end
        return calls,reads,traces,hits,table.concat(results,'|')
    """)


after = tangents(current)
assert after[1:4] == (120, 288, 192), after[:4]
if before.is_file():
    baseline = before.read_text(encoding="utf-8")
    old = tangents(baseline)
    assert old[1:] == after[1:] and old[0] > after[0]
    print('PASS: tangent capsule calls', old[0], '->', after[0], 'with equal socket reads, mesh traces and hits')
    runners = [fixture['make_runner'](s) for s in (baseline, current)]
    for mode in ('hit', 'miss', 'mixed'):
        a, b = [run(84, 24, mode, True) for run in runners]
        assert a == b, mode
        print('PASS:', mode, a[1], 'matching skeletal queries at 24 per tick')
