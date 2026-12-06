from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
pickup={};live=function(o) return type(o)=='table' end
world_class={};uevr={api={find_uobject=function() return world_class end}}
function item(name,world,removable)
    local cls={find_function=function(_,n) return n=='K2_DestroyActor' end}
    local comp={get_class=function() return {find_function=function() if removable then return {} end end} end}
    return {get_full_name=function() return name end,is_a=function(_,c) return world and c==world_class end,
    GetItemDefinition=function() return {} end,GetInteractiveComponent=function() return comp end,
    get_class=function() return cls end}
end
''')
l.execute(s[s.index('function pickup.can_stow'):s.index('function pickup.at_shoulder')])
l.execute('''
for _,name in ipairs({'BP_ItFo_Water_World_C','BP_ItFo_Plants_Berrys_01_World_C','BP_ItFo_Carrot_World_C'}) do
    assert(pickup.can_stow(item(name,true,true)))
end
assert(not pickup.can_stow(item('NPC',false,true)))
assert(not pickup.can_stow(item('NoPersistentRemoval',true,false)))
assert(not pickup.can_stow(nil))
local broken=item('broken',true,true);broken.GetItemDefinition=function() error('stale') end
assert(not pickup.can_stow(broken))
''')
print('PASS: water/plants/legacy food accepted; NPC, missing cleanup and stale objects rejected')
