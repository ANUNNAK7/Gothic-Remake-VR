from pathlib import Path
from os.path import relpath
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr_performance.lua').read_text('utf8')
vm=LuaRuntime()
vm.globals().path=relpath(root/'scripts/?.lua')
vm.execute("""
package.path=path..';'..package.path
disks={}; exports=0
json={load_file=function() end, dump_file=function(k,v)
    if k=='gothic_vr_hitches.json' then exports=exports+1 end
    disks[k]=v;return true
end}
level={get_full_name=function()return 'MainMap' end}
pc={GetControlRotation=function()return {Pitch=0,Yaw=90}end}
pawn={get_outer=function() return level end,K2_GetActorLocation=function()return {X=14,Y=20,Z=15}end}
UEVR_UObjectHook={exists=function(o)return o~=nil end}
uevr={api={get_local_pawn=function()return pawn end,get_player_controller=function()return pc end,
    get_console_manager=function()return {find_variable=function()return false end}end},
    params={vr={is_openxr=function()return xr end,is_openvr=function()return not xr end,
        get_hmd_width=function()return 2112 end,get_hmd_height=function()return 2304 end,
        get_mod_value=function()return '0' end}},
    sdk={callbacks={on_post_engine_tick=function(f) tick=f end,on_script_reset=function(f) reset=f end,on_draw_ui=function()end}}}
GothicVR_optimizer_vr_enabled=function() return true end
GothicVR_performance_context=function()return context end
context='hmd_gameplay'
""")
vm.execute(src)
vm.execute("""
local function frame(i,dt)
    local t=GothicVR_perf_begin()
    t.total=6;t.hands_fingers_colliders=2;t.weapon_contact=3
    if i==301 then GothicVR_perf_event('effect',2) end
    GothicVR_record_tick_phases(t,dt,i,true,context)
    tick(nil,dt)
end
xr=true
for i=1,610 do frame(i,i==302 and .078 or .02) end
local function last()return disks['gothic_vr_optimizer_sample.json'].samples.baseline end
local function trace()return disks['gothic_vr_hitches.json'] end
assert(last().xr.api=='OpenXR' and last().xr.width==2112 and last().over_50ms==1)
assert(last().lua_phases.count>=69 and last().lua_phases.count<=73)
assert(exports==1 and trace().worst_combat.context[2].effect==2 and trace().over_50ms==1)
assert(trace().combat_frames>480 and trace().combat_frames<510)
xr=false
for i=611,1120 do frame(i,.02) end
assert(last().xr.api=='OpenVR' and last().over_50ms==0 and exports==1)
context='menu'
for i=1121,1300 do frame(i,.14) end
reset()
assert(trace().over_100ms==0 and exports==2 and not GothicVR_perf_event and not GothicVR_perf_begin)
""")
print("PASS: live callbacks with mocked HMD states, sparse phase compatibility, menu isolation and reset")
