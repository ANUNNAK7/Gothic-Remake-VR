"""Compare skeletal contact with the pre-bounds implementation. Pass --bench for timings."""

from pathlib import Path
from statistics import median
import sys
from time import perf_counter

from lupa import LuaRuntime


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = Path("scripts/gothic_vr.lua")
NEW = (ROOT / SCRIPT).read_text(encoding="utf-8")
PREVIOUS = ROOT.parent / "GothicVR-0.3.240" / SCRIPT
GUARD = " and pickup.body_in_sweep(body,last,goal,radius)"
assert NEW.count(GUARD) == 1
# Standalone release archives do not normally include the adjacent old build.
OLD = PREVIOUS.read_text(encoding="utf-8") if PREVIOUS.exists() else NEW.replace(GUARD, "")


def make_runner(source):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.execute("""
        state={ticks=0}; pickup={}
        live=function(o) return o~=nil end
        diagnostic_vec=function(p) return p end
        json={dump_file=function() end}
    """)
    lua.execute(source[source.index("function pickup.body_socket("):
                       source.index("function pickup.remember_body_surface(")])
    return lua.execute("""
        local function point(x,y,z) return {x=x,y=y,z=z} end
        return function(frames,reuse,scenario,record)
            local bodies,results={},{}
            for id=1,4 do
                local positions,parts={},{}
                for j=1,13 do
                    positions[j]=point((id-1)*85+(j%3)*4, (j%4)*3,j*8)
                    if j>1 then parts[#parts+1]={j-1,j,3+j%4} end
                end
                local actor={id=id,get_full_name=function() return "test" end}
                local mesh={GetSocketLocation=function(_,name) return positions[name] end}
                bodies[id]={actor=actor,mesh=mesh,parts=parts,trace_error=true,
                            positions=positions,corpse=id==3}
            end
            -- Empty skeletons bypass bounds; a native trace is still legal there.
            bodies[5]={actor=bodies[1].actor,mesh=bodies[1].mesh,parts={},trace_error=true}
            local hits,total=0,0
            for tick=1,frames do
                state.ticks=tick
                for _,p in ipairs(bodies[2].positions) do p.y=(tick%2)*60 end
                for sample=1,reuse do
                    local i=(tick-1)*reuse+sample
                    local target=bodies[1+(i%4)]
                    local p=target.positions[2+i%11]
                    local x,y,z=p.x,p.y,p.z
                    local limit=({0,.45,1})[1+i%3]
                    local radius=i%6
                    local mode=scenario=='miss' and 0 or scenario=='hit' and 1 or i%7
                    local a,b
                    if mode==0 then a=point(x,y+160,z);b=point(x+40,y+125,z)
                    elseif mode==1 then a=point(x,y,z);b=point(x,y,z)
                    elseif mode==2 then a=point(x-75,y,z);b=point(x+75,y,z)
                    elseif mode==3 then a=point(x,y,z+30);b=point(x,y,z-10)
                    elseif mode==4 then a=point(x,y+6+radius,z);b=a
                    elseif mode==5 then a=point(x+60,y+50,z+30);b=point(x,y,z)
                    else a=point(x-250,y,z);b=point(x+250,y,z) end
                    -- Replace the parts list mid-tick, adding a previously unused socket.
                    if record and tick==4 and sample==2 then
                        target.positions[14]=point(x,y+320,z)
                        target.parts={{14,14,2}}
                        a=target.positions[14];b=a
                    end
                    local c,t=pickup.body_hit(bodies,a,b,limit,radius,i%2==0,i%2==1)
                    total=total+1
                    if c then hits=hits+1 end
                    if record then
                        results[i]=c and string.format("%d/%d/%.17g/%.17g/%.17g/%.17g/%.17g/%.17g/%.17g",
                            c.actor.id,c.bone,t,c.point.x,c.point.y,c.point.z,
                            c.normal.x,c.normal.y,c.normal.z) or "-"
                    end
                end
            end
            return hits,total,table.concat(results,"|")
        end
    """)


def main():
    runners = [make_runner(OLD), make_runner(NEW)]
    for scenario in ("mixed", "miss", "hit"):
        previous, current = [run(84, 12, scenario, True) for run in runners]
        assert previous == current, scenario
        hits, total, _ = current
        print(f"{scenario}: {total} equivalent contacts/misses ({hits} hits)")
    if "--bench" not in sys.argv:
        return
    for scenario, reuse in (("miss", 12), ("mixed", 12), ("hit", 12), ("mixed", 1)):
        samples = [[], []]
        for run in runners:
            run(60, reuse, scenario, False)
        for repeat in range(7):
            counts = []
            for index in ((0, 1) if repeat % 2 == 0 else (1, 0)):
                start = perf_counter()
                hits, total, _ = runners[index](1200 // reuse, reuse, scenario, False)
                samples[index].append((perf_counter() - start) * 1e6 / total)
                counts.append(hits)
            assert counts[0] == counts[1]
        old, new = map(median, samples)
        print(f"{scenario}, {reuse}/tick: {old:.2f} -> {new:.2f} us/query "
              f"({(new/old-1)*100:+.1f}%)")


if __name__ == "__main__":
    main()
