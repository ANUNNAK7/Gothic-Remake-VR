from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm=LuaRuntime()
vm.globals().core=vm.execute(source)
vm.execute("""
local s,map={},{}
local function poll(raw,held)
    local g={bRightTrigger=raw,bLeftTrigger=0,wButtons=0}
    core.map_pencil_input(g,s,held,true)
    core.play_controls(g,s,true,'world',nil,nil,{l={},r={}})
    return g
end
poll(0,map);poll(200,map);assert(map.pen_toggle and not s.weapon_toggle)
map.pen_toggle=nil;poll(210,map);assert(not map.pen_toggle and not s.weapon_toggle)
poll(160,nil);assert(not s.weapon_toggle)
poll(0,nil);assert(poll(200,nil).bRightTrigger==0 and not s.weapon_toggle)
""")
