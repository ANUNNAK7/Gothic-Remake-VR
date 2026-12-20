from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime(unpack_returned_tuples=True)
vm.globals().Core = vm.execute(src)
vm.execute("uevr={params={vr={}}}")
vm.globals().menu_pointer = vm.execute((root / 'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
vm.execute("""
uevr={params={vr={}}};json={dump_file=function()end}
cb={on_xinput_get_state=function(fn)poll=fn end}
cfg={enabled=true,smooth_turn=true,vr_walk=true};state={hmd_active=true,station_candidate=true}
dialogue_input={};wheel={};walk_input={};smooth_turn={};pickup={l={},r={}};attack_trial={}
trial_packet=function()end
function tick(mask,x,y,rt)
    local g={wButtons=mask,sThumbLX=15000,sThumbLY=0,sThumbRX=x or 0,sThumbRY=y or 0,bLeftTrigger=0,bRightTrigger=rt or 0}
    poll(nil,0,{dwPacketNumber=1,Gamepad=g});return g
end
""")
vm.execute(src[src.index('if cb.on_xinput_get_state then'):src.index('local function sample_game_keys(')])
vm.execute("""
tick(0)
assert(tick(0,0,28000).wButtons==1 and not state.vertical_action and walk_input.x==0)
assert(tick(0,-29000,0).wButtons==4)
for i=1,8 do assert(tick(4096).wButtons==4096 and not state.trace_interact) end
assert(tick(16384+4096).wButtons==4096 and not state.wheel_toggle)
state.wheel_toggle=true;wheel.open=true
assert(tick(16384,0,27000).wButtons==1 and not state.wheel_toggle)
assert(tick(4096+256+512,0,29000).wButtons==4097 and state.grip_r and state.grip_l)
pickup.r.menu_def={};pickup.r.menu_edible=true
assert(tick(4096+512,0,0,200).wButtons==4096 and not state.use_held)
tick(0);assert(tick(8192+16384,0,-29000).wButtons==8192 and not state.wheel_toggle)
state.station_candidate=false;wheel.open=false
for i=1,8 do assert(tick(8192+16384).wButtons==0 and not menu_pointer.requested and not state.wheel_toggle) end
tick(0);assert(tick(16384).wButtons==0 and state.wheel_toggle)
state.wheel_toggle=false
tick(0);assert(tick(8192).wButtons==32 and menu_pointer.requested)
""")

# Game-tick wheel/hand ownership on entry. A wheel visual is already in the
# bag; a world pickup must release the same physical actor once without a throw.
def function_src(declaration):
    a = src.index(declaration)
    return src[a:src.index('\nend\n', a)+4]

vm.execute(function_src('function wheel.step('))
vm.execute(function_src('function pickup.step(pawn,side,driver,obj)'))
vm.execute(function_src('function pickup.clear_menu('))
vm.execute(function_src('function pickup.release(h,drop,velocity)'))
vm.execute(function_src('function pickup.cancel_consumption('))
vm.execute("""
live=function(x)return type(x)=='table' end
local hero={}
menu_pointer={};dialogue_input={}
rig={actors={}};pickup.l={};pickup.r={}
local drops,destroys,closes,returns,cancels=0,0,0,0,0
local old_actor={get_full_name=function()return 'WorldApple' end,
    K2_DetachFromActor=function()end,get_class=function()return {find_function=function()return true end}end}
pickup.drop_item=function(actor,v)assert(actor==old_actor and not v);drops=drops+1 end
pickup.end_pouch=function(h,keep)assert(not keep);h.purse=nil;returns=returns+1 end
pickup.clear_ember=function()end
local runtime={CancelVRConsumption=function(self,serial)assert(serial==23);cancels=cancels+1 end}
wheel.close=function()wheel.open=false;closes=closes+1 end
for _,phase in ipairs({'session','montage','tag','dialogue_at_station','panel'}) do
    state={wheel_toggle=true,grip_l=true,grip_r=true}
    dialogue_input.active=phase=='dialogue_at_station'
    if phase=='session' then state.station_session={pawn=hero}
    elseif phase=='montage' then state.station_montage='/game/animlibrary/humanoid/man/actions/crafting/nh_interact_whetstone_montage'
    elseif phase=='tag' or dialogue_input.active then state.station_input_tag=true;state.action_pawn=hero;state.session_pawn=hero
    else menu_pointer.menu_kind='crafting';menu_pointer.blocking=true end
    wheel.open=true
    local visual={K2_DestroyActor=function()destroys=destroys+1 end}
    rig.actors[visual]=true
    pickup.l={menu_visual=visual,menu_def={},menu_origin=6,purse={},consumption={serial=23,runtime=runtime}}
    pickup.r={actor=old_actor,attached=true,throw_motion={velocity={x=900}}}
    for i=1,3 do
        wheel.step(hero)
        pickup.step(hero,'l',nil,nil);pickup.step(hero,'r',nil,nil)
        assert(not wheel.open and not state.wheel_toggle and not pickup.r.actor and not pickup.l.menu_visual)
    end
    assert(not rig.actors[visual] and pickup.r.down and pickup.l.down)
end
assert(drops==5 and destroys==5 and closes==5 and returns==5 and cancels==5)
""")
print('PASS: station B/RT isolated, raw grips, recipe/exit controls, wheel cleanup, stored and world items, fresh B after exit')
