from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.globals().load_module = lambda: lua.execute(
    (root / "scripts/gothic_torch_shadows.lua").read_text(encoding="utf-8")
)
lua.execute("""
local key='r.Shadow.Virtual.SMRT.RayCountLocal'
local sun='r.Shadow.Virtual.SMRT.RayCountDirectional'
local vsm='r.Shadow.Virtual.Enable'
local projection='r.Shadow.Virtual.OnePassProjection'
local journal='gothic_vr_stereo_local_restore.json'
local sun_journal='gothic_vr_stereo_directional_restore.json'
local report='gothic_vr_stereo_lighting.json'
local values={[key]=8,[sun]=4,[vsm]=1,[projection]=1}
local ready,hmd,mode,pc,save=true,true,'0',true,true
local fix,same_pass='true','true'
local data,writes,lookups={},0,0
local reset
local lib={GetConsoleVariableIntValue=function(_,k)return values[k] end,
    GetConsoleVariableFloatValue=function(_,k)return values[k] end,
    ExecuteConsoleCommand=function(_,_,cmd)
        local name,val=cmd:match('^(%S+) (%d+)$')
        local saved=data[name==sun and sun_journal or journal] or {}
        local trial=(data['gothic_vr_torch_shadow_restore.json'] or {}).original
        assert((name==key or name==sun) and (saved.original or trial)>0)
        values[name]=tonumber(val)
        if name==key then writes=writes+1 end
    end}
uevr={params={vr={is_runtime_ready=function()return ready end,is_hmd_active=function()return hmd end,
    get_mod_value=function(_,k)if k=='VR_NativeStereoFix' then return fix end
        if k=='VR_NativeStereoFixSamePass' then return same_pass end
        assert(k=='VR_RenderingMethod');return mode end}},
    sdk={callbacks={on_script_reset=function(fn)reset=fn end}},api={
    get_engine=function()return {get_address=function()return 7 end} end,
    get_console_manager=function()return {find_variable=function(_,k)lookups=lookups+1;return values[k]~=nil end} end,
    get_player_controller=function()return pc and {} end,
    find_uobject=function(_,name)
        assert(name=='Class /Script/Engine.KismetSystemLibrary')
        return {get_class_default_object=function()return lib end}
    end}}
json={load_file=function(f)return data[f] end,dump_file=function(f,value)
    if f==journal and not save then return false end
    data[f]=value;return true
end}
local module=load_module()
local function tick(enabled) module.update_stereo(1,enabled~=false) end
tick(false);hmd=false;tick();hmd=true;mode='2';tick()
mode='0';values[vsm]=0;tick();values[vsm]=1;pc=false;tick();pc=true
save=false;tick();assert(writes==0);save=true
tick();assert(writes==1 and values[key]==0 and values[projection]==1 and values[sun]==0)
assert(data[report].settings[1].actual==0 and data[report].settings[2].actual==0)
assert(data[report].native_stereo_fix==true and data[report].same_stereo_pass==true)
local old=lookups
for _=1,50 do module.update_stereo(.01,true) end
assert(writes==1 and old==lookups)
tick();assert(writes==1)
-- A graphics preset or an operator can change settings later in the session.
-- The periodic report must follow readback without overruling that change.
values[sun]=3;fix='false';same_pass='0'
for _=1,5 do tick() end
assert(data[report].settings[2].actual==3 and values[sun]==3 and writes==1)
assert(data[report].native_stereo_fix==false and data[report].same_stereo_pass==false)
values[sun]=0
hmd=false;pc=false;tick();assert(data[journal].session=='7' and values[key]==0)
pc=true;tick();assert(values[key]==8 and values[sun]==4 and not next(data[journal]))
-- A pre-existing hard shadow setting survives HMD loss and reset.
values[key]=0;hmd=true;tick();hmd=false;tick();reset();assert(values[key]==0 and writes==2)
-- An external write during VR takes precedence on exit.
values[key]=1;hmd=true;tick();values[key]=1;values[sun]=2;tick(false)
assert(writes==3 and values[sun]==2 and not next(data[journal]) and not next(data[sun_journal]))
-- Script reset without a controller can finish restoring in a later instance.
tick();pc=false;reset();assert(data[journal].session=='7')
module=load_module();hmd=false;pc=true;tick()
assert(values[key]==1 and not next(data[journal]))
-- The existing 6s/12s headset comparison still tests soft against hard while
-- the automatic mode is installed. The next gameplay tick returns to hard.
local click=true
imgui={button=function()local pressed=click;click=false;return pressed end,text=function() end}
local world={get_full_name=function()return 'World' end}
local pawn={get_outer=function()return {get_outer=function()return world end} end,
    K2_GetActorLocation=function()return {X=0,Y=0,Z=0} end}
UEVR_UObjectHook={exists=function(o)return o==pawn end}
uevr.api.get_local_pawn=function()return pawn end
hmd=true;values[key]=6;tick();assert(values[key]==0)
module.draw();GothicVR_shadow_trial_tick(.01);tick();assert(values[key]==6 and values[sun]==0)
GothicVR_shadow_trial_tick(6);tick();assert(values[key]==0)
GothicVR_shadow_trial_tick(12);assert(values[key]==6);tick();assert(values[key]==0)
tick(false);assert(values[key]==6 and values[sun]==2 and not next(data[journal]))
""")
print("PASS: hard local VSM in native stereo only, preserving projection, external choices and exact restore")
