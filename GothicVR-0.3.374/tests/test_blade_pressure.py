"""Half-space oracle for slow blade pressure, glancing and nearly parallel faces."""
from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(src)
lua.execute("""
local function v(x,y,z) return {x=x,y=y,z=z} end
local wall,n=v(0,0,0),v(1,0,0)
for _,fps in ipairs({24,45,90,120}) do
    local at=v(.65,0,0)
    for i=1,fps do
        local goal=v(at.x-2/fps,at.y,at.z)
        assert(not Core.blade_leaves_surface(at,goal,wall,n,.65))
        local allowed=Core.weapon_slide(Core.relative(goal,at),n)
        at=v(at.x+allowed.x,at.y+allowed.y,at.z+allowed.z)
    end
    assert(math.abs(at.x-.65)<1e-10)
    assert(Core.blade_leaves_surface(at,v(at.x+2/fps,0,0),wall,n,.65))
    assert(Core.blade_leaves_surface(at,v(at.x,10/fps,0),wall,n,.65))
end
assert(Core.blade_leaves_surface(v(.65,0,0),v(.64,1,0),wall,n,.65))
assert(not Core.blade_leaves_surface(v(.55,0,0),v(.54,1,0),wall,n,.65))
local angle=.003
local second=v(-math.cos(angle),math.sin(angle),0)
local along=Core.weapon_edge_slide(v(0,-2,4),n,second)
assert(math.abs(along.z-4)<1e-10 and math.abs(along.x)+math.abs(along.y)<1e-10)
""")
assert 'Core.blade_leaves_surface(last,goal,result.point,result.normal,.65)' in src
assert 'candidate.sample=i' in src and 'local requested=points[blocked.sample]' in src
assert 'gap>.8 and requested_gap>=-.06' in src
print('PASS: 24/45/90/120 Hz slow pressure, withdrawal and true edge-parallel travel')
