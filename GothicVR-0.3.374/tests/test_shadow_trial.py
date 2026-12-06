from pathlib import Path
from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
source = (root / 'scripts/gothic_torch_shadows.lua').read_text(encoding='utf8')
vm = LuaRuntime()
vm.globals().module = vm.execute(source)
vm.globals().load_module = lambda: vm.execute(source)
vm.execute('''
local rays='r.Shadow.Virtual.SMRT.RayCountLocal'
local journal='gothic_vr_torch_shadow_restore.json'
local report='gothic_vr_shadow_trial.json'
local data,commands={},{}
local values={[rays]=8,['r.Shadow.Virtual.Enable']=1,['r.Shadow.Virtual.OnePassProjection']=1}
local click,headset,pc,engine=false,true,true,7
local save=true
json={load_file=function(f)return data[f] end,dump_file=function(f,row)
    if f==journal and not save then return nil end
    data[f]=row;return true
end}
imgui={button=function()local old=click;click=false;return old end,text=function()end}
local vr={is_runtime_ready=function()return true end,is_hmd_active=function()return headset end,get_mod_value=function()return '0' end}
local lib={GetConsoleVariableIntValue=function(_,k)return values[k] end,GetConsoleVariableFloatValue=function(_,k)return values[k] end,
    ExecuteConsoleCommand=function(_,_,s)
        assert(data[journal].kind=='local_smrt')
        local name,n=s:match('^([%w%.]+) (%d+)$');assert(name==rays)
        values[name]=tonumber(n);commands[#commands+1]=tonumber(n)
    end}
local world={get_full_name=function()return 'test/MainMap' end}
local pawn={get_outer=function()return {get_outer=function()return world end} end,
    K2_GetActorLocation=function()return {X=1,Y=2,Z=3} end}
UEVR_UObjectHook={exists=function(v)return v~=nil end}
uevr={params={vr=vr},sdk={callbacks={on_script_reset=function(fn)reset=fn end}},api={
    get_console_manager=function()return {find_variable=function(_,k)return values[k]~=nil end} end,
    find_uobject=function()return {get_class_default_object=function()return lib end} end,
    get_player_controller=function()return pc and pawn or nil end,get_local_pawn=function()return pawn end,
    get_engine=function()return engine and {get_address=function()return engine end} end}}
module.install();assert(not GothicVR_shadow_trial_tick)
local function begin()
    click=true;module.draw();GothicVR_shadow_trial_tick(.02)
end
local function enter_hard()
    begin()
    GothicVR_shadow_trial_tick(5);assert(values[rays]>0)
    GothicVR_shadow_trial_tick(1);assert(values[rays]==0 and data[journal].kind=='local_smrt')
end
enter_hard();GothicVR_shadow_trial_tick(11.95);assert(values[rays]==0)
GothicVR_shadow_trial_tick(.05)
assert(not GothicVR_shadow_trial_tick and values[rays]==8 and #commands==2)
assert(data[report].result=='completed' and data[report].applied==0 and data[report].restored_value==8)
assert(data[report].world=='test/MainMap' and data[report].position_cm.z==3 and data[report].baseline.frames==2)
enter_hard();headset=false;GothicVR_shadow_trial_tick(.1);headset=true
assert(values[rays]==8 and data[report].result=='headset_or_world_changed')
enter_hard();values[rays]=3;click=true;module.draw();GothicVR_shadow_trial_tick(.1)
assert(values[rays]==3 and data[report].result=='changed_externally')
enter_hard();pc=false;reset()
assert(values[rays]==0 and data[journal].original==3)
engine=nil;module=load_module();module.install();pc=true;GothicVR_shadow_trial_tick(.1)
assert(values[rays]==0 and GothicVR_shadow_trial_tick)
engine=7;GothicVR_shadow_trial_tick(.1)
assert(values[rays]==3 and not next(data[journal]) and not GothicVR_shadow_trial_tick)
values[rays]=0;begin();assert(not GothicVR_shadow_trial_tick and data[report].result=='soft_local_vsm_unavailable')
values[rays]=8;enter_hard();world={get_full_name=function()return 'other' end};GothicVR_shadow_trial_tick(.1)
assert(values[rays]==8 and data[report].result=='headset_or_world_changed')
begin();click=true;module.draw();GothicVR_shadow_trial_tick(.01)
assert(values[rays]==8 and not GothicVR_shadow_trial_tick and data[report].result=='cancelled')
save=false;begin();GothicVR_shadow_trial_tick(6);assert(values[rays]==8 and not GothicVR_shadow_trial_tick)
assert(data[report].result=='cannot_save_restore_record')
''')
print('PASS: shadow baseline and hard-shadow interval, exact restore, HMD/world loss, external override and Lua reload recovery')
