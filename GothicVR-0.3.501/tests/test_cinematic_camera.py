from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf8')
vm = LuaRuntime()
vm.execute("""
Core={};state={};smooth_turn={};world={};hero={};pc={};zero={R=0}; screen='false';writes=0;clears=0;reports=0
json={dump_file=function(path,report)
    assert(path=='gothic_vr_cinematic.json' and #report.events<=16);reports=reports+1
end}
function pc:GetViewTarget() return self.target end
function live(v) return v~=nil end
function clear_rig() clears=clears+1 end
function restore_meshes(p) assert(p==hero) end
vr={get_mod_value=function()return screen end,set_mod_value=function(_,v)screen=v;writes=writes+1 end}
local lib={}
function lib:get_class_default_object() return self end
function lib:Conv_StringToName(v) return v end
function lib:GetVectorParameterValue(p,_,n) assert(p==hero and n:find('Cinematic Data',1,true));return zero end
uevr={api={find_uobject=function()return lib end}}
function cam(name) return {get_full_name=function()return name..' /Game/Map:Shot' end} end
""")
vm.execute(source[source.index('function Core.cinema_shot'):source.index('function Core.begin_death_view')])
vm.execute("""
pc.target=hero;assert(not Core.cinema_shot(hero,pc,world,.02))
pc.target=cam('ConversationCamera');assert(not Core.cinema_shot(hero,pc,world,.02))
zero.R=1;pc.target=hero;assert(Core.cinema_shot(hero,pc,world,.2)=='intro')
state.session_pawn=hero;Core.enter_cinema(hero,'intro')
for i=1,300 do snapshot={};Core.enter_cinema(hero,'intro');assert(snapshot==nil) end
assert(clears==1 and writes==0 and screen=='false' and reports==1)
zero.R=0;pc.target=cam('CineCameraActor');assert(Core.cinema_shot(hero,pc,world,.2)=='camera-cut')
pc.target=hero;assert(not Core.cinema_shot(hero,pc,world,.02))
assert(Core.cinema_between_shots(.18));Core.enter_cinema(hero,'camera-cut')
assert(Core.cinema_between_shots(.18) and not Core.cinema_between_shots(.08))
Core.end_cinema();assert(screen=='false' and writes==0 and reports==2)
assert(not Core.cinema_between_shots(.01))
screen='true';Core.enter_cinema(hero,'camera-cut');Core.end_cinema('world-transition')
assert(writes==0 and screen=='true' and state.cinema_phase=='world-transition')
for i=1,200 do Core.note_cinema('difficulty') end
assert(reports==5)
Core.note_cinema('world-ready');assert(reports==6)
zero.R=1;assert(Core.cinema_shot(hero,pc,world,.2));zero.R=0;assert(not Core.cinema_shot(hero,pc,{},.01))
""")
tick=source[source.index('cb.on_post_engine_tick'):source.index('cb.on_early_calculate_stereo_view_offset')]
assert tick.index('Core.begin_death_view') < tick.index('pcall(Core.cinema_shot') < tick.index('safe_update_rig(')
poll = source[source.index('cb.on_xinput_get_state(function'):]
cinema = poll[poll.index("if state.cinema then"):poll.index("        if index==0 and packet then")]
assert 'return' in cinema and 'state.weapon_toggle=nil' in cinema
assert '.wButtons=' not in cinema and 'Core.actions.poll' not in cinema
print('PASS: intro camera, cuts, diagnostics and world transitions without changing the VR output mode')
