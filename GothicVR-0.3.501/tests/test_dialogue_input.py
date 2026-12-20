from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
core=lua.execute(s)
latch=lua.table_from(dict(direction=0))
def packet(y,buttons=4096):
    return lua.table_from(dict(sThumbLX=30000,sThumbLY=-30000,sThumbRX=20000,sThumbRY=y,wButtons=buttons))
for y,expected in [(32767,1),(15000,1),(0,0),(-32768,2),(-14000,2),(0,0)]:
    g=packet(y);core.dialogue_packet(g,latch)
    assert g.wButtons==4096+expected
    assert all(g[k]==0 for k in ['sThumbLX','sThumbLY','sThumbRX','sThumbRY'])
g=packet(32767,4097);core.dialogue_packet(g,latch);assert g.wButtons==4097
lua.globals().Core=core
start=s.index('function menu_pointer.native_dialogue(')
end=s.index('\n-- UEVR temporarily extends package.path',start)
lua.execute("""
menu_pointer={dialogue_center=function() end}
json={dump_file=function() end}
cfg={enabled=true};state={};dialogue_input={active=false,elapsed=0};walk_input={};smooth_turn={}
release_attack_key=function() released=true end
local asc={get_class=function() return {find_function=function() return true end} end,
 HasGameplayTag=function() return conversation end}
uevr={api={find_uobject=function(_,name)
 if name:find('GothicGASLibrary') then return {get_class_default_object=function() return {GetAbilitySystemComponent=function() return asc end} end} end
 if name:find('KismetStringLibrary') then return {get_class_default_object=function() return {Conv_StringToName=function(_,s) assert(s=='State.Conversation');return s end} end} end
 return {}
end}}
StructObject={new=function() return {} end}
"""+s[start:end]+"""
local pawn={}
conversation=false;update_dialogue_input(pawn,.1);assert(not dialogue_input.active)
conversation=true;update_dialogue_input(pawn,.1);assert(dialogue_input.active and released)
assert(walk_input.x==0 and smooth_turn.axis==0)
conversation=false;update_dialogue_input(pawn,.1);assert(not dialogue_input.active)
local time=os.clock();os.clock=function()return time end
for i=1,12 do
    conversation=true;time=time+.11;update_dialogue_input(pawn,0)
    assert(dialogue_input.confirmed and dialogue_input.active)
    menu_pointer.blocking=true;state.understood_pending=true;update_dialogue_input(pawn,0)
    assert(not dialogue_input.confirmed and not dialogue_input.active and not state.understood_pending)
    menu_pointer.blocking=false;conversation=false;time=time+.11;update_dialogue_input(pawn,0)
    assert(not dialogue_input.active)
end
""")
print('PASS: dialogue detection, movement/turn reset, D-pad directions, hysteresis, A preservation.')
