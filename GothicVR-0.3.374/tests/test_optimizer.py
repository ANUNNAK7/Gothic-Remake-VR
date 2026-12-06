from pathlib import Path
from os.path import relpath
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr_performance.lua').read_text(encoding='utf-8')
l=LuaRuntime(unpack_returned_tuples=True)
l.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
l.execute("package.path=test_scripts..';'..package.path");l.globals().P=l.execute(s)
l.execute('''
values={};writes=0;saves=0;fail_save=false;reject=nil
for _,row in ipairs(P.settings) do values[row[1]]=row[2] end
values['r.Streaming.PoolSize']=400
values['r.Streaming.UseFixedPoolSize']=0
values['r.Shadow.Virtual.ResolutionLodBiasDirectional']=.25
values['r.Lumen.ScreenProbeGather.DownsampleFactor']=16
io={read=function(n) return values[n] end,
write=function(n,v) writes=writes+1;if n~=reject then values[n]=v end end,
save=function(entries) saves=saves+1;return not fail_save end}
r=P.new(io);r:apply()
assert(r.enabled and not next(r.errors))
assert(values['r.Streaming.PoolSize']==3072 and values['r.Streaming.UseFixedPoolSize']==1)
assert(values['r.Shadow.Virtual.ResolutionLodBiasDirectional']==1)
r:restore()
assert(values['r.Streaming.PoolSize']==400 and values['r.Streaming.UseFixedPoolSize']==0)
assert(values['r.Shadow.Virtual.ResolutionLodBiasDirectional']==.25 and not next(r.owned))
-- Restore preserves a newer user/game override, rather than fighting it.
r:apply();values['r.Shadow.Virtual.ResolutionLodBiasDirectional']=2
r:restore();assert(values['r.Shadow.Virtual.ResolutionLodBiasDirectional']==2)
assert(r.conflicts['r.Shadow.Virtual.ResolutionLodBiasDirectional'])
-- Unavailable and rejected CVars cannot prevent other supported changes.
values['r.LensFlareQuality']=nil;reject='r.Lumen.ScreenProbeGather.DownsampleFactor'
r:apply();assert(r.values['r.LensFlareQuality']=='unavailable' and r.errors[reject])
r:restore();reject=nil
-- Automatic/unlimited pools are not overridden. Never grow higher settings downward.
-- A crash on 353 may leave a lens-flare override owned by the old profile.
values['r.LensFlareQuality']=0
r:recover({['r.LensFlareQuality']={before=2,applied=0}})
assert(values['r.LensFlareQuality']==2)
values['r.BloomQuality']=4
values['r.LightShaftQuality']=0
r:apply()
assert(values['r.LensFlareQuality']==2 and values['r.BloomQuality']==4 and values['r.LightShaftQuality']==1)
r:restore()
assert(values['r.LightShaftQuality']==0 and values['r.LensFlareQuality']==2 and values['r.BloomQuality']==4)
assert(P.target({'r.Streaming.PoolSize',3072,'pool'},0)==0)
assert(P.target({'r.Streaming.PoolSize',3072,'pool'},-1)==-1)
assert(P.target({'r.Streaming.PoolSize',3072,'pool'},4096)==4096)
assert(P.target({'x',1,'max'},1.25)==1.25)
values['r.Streaming.PoolSize']=0;r:apply()
assert(values['r.Streaming.UseFixedPoolSize']==0);r:restore();values['r.Streaming.PoolSize']=400
-- Failed backup means absolutely no writes.
fail_save=true;local before=writes;r:apply();assert(writes==before and next(r.errors))
fail_save=false;r:restore()
-- Journal recovery is whitelisted and conditional on the currently applied value.
values['r.MotionBlurQuality']=0
r:recover({['r.MotionBlurQuality']={before=4,applied=0},['evil; command']={before=1,applied=0}})
assert(values['r.MotionBlurQuality']==4 and not next(r.owned))
values['r.MotionBlurQuality']=2
r:recover({['r.MotionBlurQuality']={before=4,applied=0}})
assert(values['r.MotionBlurQuality']==2)
local pool='r.Streaming.PoolSize'
-- An interrupted 348 regular profile and a 349 route using 3072 both recover to 400.
for _,entry in ipairs({{before=400,applied=2048},{before=400,applied=2048,route_pool=3072}}) do
    values[pool]=entry.route_pool or entry.applied
    r:recover({[pool]=entry});assert(values[pool]==400 and not next(r.owned))
    r:apply();assert(values[pool]==3072);r:restore();assert(values[pool]==400)
end
values[pool]=4096
r:recover({[pool]={before=400,applied=2048,route_pool=4096}})
assert(values[pool]==4096)
local stats=P.stats({.01,.02,.03,.04});assert(math.abs(stats.fps-40)<.001 and stats.p95_ms==40)
''')
# Exercise the actual callbacks, not a duplicate of their enable/restore logic.
l2=LuaRuntime(unpack_returned_tuples=True)
l2.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
l2.execute("package.path=test_scripts..';'..package.path")
l2.execute("require('gothic_i18n').language=function()return 'ru' end")
l2.execute('''
callbacks={};uevr={sdk={callbacks={}},api={}};disk={};commands=0;on=false
uevr.sdk.callbacks.on_post_engine_tick=function(f) callbacks.tick=f end
uevr.sdk.callbacks.on_draw_ui=function(f) callbacks.ui=f end
uevr.sdk.callbacks.on_script_reset=function(f) callbacks.reset=f end
scene_x=0;scene_yaw=179
level={get_full_name=function() return 'Test PersistentLevel' end}
pawn={get_outer=function() return level end,K2_GetActorLocation=function() return {X=scene_x,Y=0,Z=0} end}
controller={GetControlRotation=function() return {Yaw=scene_yaw,Pitch=0} end}
UEVR_UObjectHook={exists=function(o) return o~=nil end}
uevr.api.get_player_controller=function() return controller end
uevr.api.get_local_pawn=function() return pawn end
uevr.api.get_console_manager=function() return {find_variable=function(_,n) return values[n]~=nil end} end
library={GetConsoleVariableFloatValue=function(_,n) return values[n] end,
ExecuteConsoleCommand=function(_,pc,cmd) local n,v=cmd:match('^(%S+) (%S+)$');values[n]=tonumber(v);commands=commands+1 end}
uevr.api.find_uobject=function() return {get_class_default_object=function() return library end} end
json={load_file=function(n) return disk[n] end,dump_file=function(n,v) disk[n]=v;return true end}
imgui={checkbox=function(_,v) if toggle~=nil then local t=toggle;toggle=nil;return true,t end return false,v end,
text=function() end}
values={['r.Streaming.UseFixedPoolSize']=0,['r.Streaming.PoolSize']=400,
['r.Shadow.Virtual.ResolutionLodBiasDirectional']=.25,['r.MotionBlurQuality']=4}
GothicVR_optimizer_vr_enabled=function() return on end
GothicVR_performance_context=function() return context or 'hmd_gameplay' end
''')
l2.execute(s)
l2.execute('''
callbacks.tick(nil,.02);assert(commands==0) -- idle: no rendering changes
on=true;callbacks.tick(nil,.02);assert(values['r.MotionBlurQuality']==4) -- paused by user: no autostart
toggle=true;GothicVR_draw_graphics_profile();callbacks.tick(nil,.02);assert(values['r.MotionBlurQuality']==0)
local count=commands
for i=1,800 do callbacks.tick(nil,.02);GothicVR_record_tick_phases({total=2,weapon_contact=.4}) end
assert(commands==count and disk['gothic_vr_optimizer_sample.json'].samples.optimizer)
local sampled=disk['gothic_vr_optimizer_sample.json'].samples.optimizer.lua_phases
assert(sampled.count>0 and sampled.ms.total.p95==2 and sampled.ms.weapon_contact.p95==.4)
assert(sampled.ms.total.count==sampled.count and sampled.ms.weapon_contact.max_ms==.4)
toggle=false;GothicVR_draw_graphics_profile();callbacks.tick(nil,.02)
assert(values['r.MotionBlurQuality']==4)
scene_yaw=-179
for i=1,800 do callbacks.tick(nil,.02) end
local report=disk['gothic_vr_optimizer_sample.json']
assert(report.same_stationary_view and report.samples.baseline.scene.level==level:get_full_name())
assert(report.samples.baseline.frames_over_60hz_budget==report.samples.baseline.frames)
assert(report.last_hmd_gameplay.baseline.scene.context=='hmd_gameplay')
assert(report.samples.optimizer.changed['r.MotionBlurQuality'].before==4)
assert(report.samples.optimizer.values['r.MotionBlurQuality']==0)
assert(report.samples.baseline.values['r.MotionBlurQuality']==4 and not next(report.changes))
scene_x=1000
context='hmd_inactive'
for i=1,800 do callbacks.tick(nil,.02) end
assert(not disk['gothic_vr_optimizer_sample.json'].same_stationary_view)
assert(disk['gothic_vr_optimizer_sample.json'].samples.baseline.scene.context=='hmd_inactive')
assert(disk['gothic_vr_optimizer_sample.json'].last_hmd_gameplay.baseline.scene.context=='hmd_gameplay')
-- No mixed window across a VR pause.
on=false;callbacks.tick(nil,.02);on=true
for i=1,400 do callbacks.tick(nil,.02) end
on=false;callbacks.tick(nil,.02);on=true
for i=1,400 do callbacks.tick(nil,.02) end
assert(disk['gothic_vr_optimizer_sample.json'].samples.optimizer)
for i=1,400 do callbacks.tick(nil,.02) end
assert(not disk['gothic_vr_optimizer_sample.json'].samples.optimizer)
-- manual A/B switch stays off, next VR activation enables it again.
on=false;callbacks.tick(nil,.02);on=true;callbacks.tick(nil,.02)
assert(values['r.MotionBlurQuality']==4)
toggle=true;GothicVR_draw_graphics_profile();callbacks.tick(nil,.02)
callbacks.reset();assert(values['r.MotionBlurQuality']==4)
''')
l2.execute('''
on=false
values['r.Shadow.MaxResolution']=1024
disk['gothic_vr_performance_restore_v2.json']={values={['r.Shadow.MaxResolution']=2048}}
''')
l2.execute(s)
l2.execute('''
callbacks.tick(nil,.02)
assert(values['r.Shadow.MaxResolution']==2048)
assert(not next(disk['gothic_vr_performance_restore_v2.json'].values))
on=true;callbacks.tick(nil,.02);assert(values['r.Shadow.MaxResolution']==2048)
toggle=true;GothicVR_draw_graphics_profile();callbacks.tick(nil,.02);assert(values['r.Shadow.MaxResolution']==1024)
on=false;callbacks.tick(nil,.02);assert(values['r.Shadow.MaxResolution']==2048)
''')
print('PASS: optimizer lifecycle, restore, conflicts, unavailable/rejected CVars, journal, autostart, no tick write loop, A/B stats')

l2.execute("""
on=true;context='hmd_gameplay';gpu_time=300;gpu_dt=0
local original_time=os.time
os.time=function() return math.floor(gpu_time) end
flags={VR_DisableHZBOcclusion=true,VR_DisableInstanceCulling=true}
uevr.params={vr={get_mod_value=function(_,k)return tostring(flags[k]) end,
    set_mod_value=function(k,v) flags[k]=(v=='true') end}}
values['r.HZBOcclusion']=0;values['r.AllowOcclusionQueries']=1;values['r.InstanceCulling.OcclusionCull']=0
library.GetConsoleVariableIntValue=function(_,name)
    if name=='r.AllowOcclusionQueries' and bad_queries then
        bad_sequence=(bad_sequence or 0)+1
        return 177707632+bad_sequence
    end
    return values[name]
end
library.GetConsoleVariableBoolValue=function(_,name)
    if name=='r.AllowOcclusionQueries' and disagree_bool then return false end
    return values[name]~=0
end
local command=library.ExecuteConsoleCommand
library.ExecuteConsoleCommand=function(self,pc,cmd)
    local name=cmd:match('^(%S+)')
    if name~=reject_oc then command(self,pc,cmd) end
end
uevr.api.get_console_manager=function() return {find_variable=function(_,name)
    if values[name]==nil then return nil end
    return {get_int=function()error('unsafe raw UEVR getter invoked')end,set_int=function()error('unsafe raw UEVR setter invoked')end}
end} end
imgui.button=function(label) if press==label then press=nil;return true end return false end
function ticks(n)
    for i=1,n do gpu_time=gpu_time+.02
        disk['gothic_vr_metrics.json']={timestamp=os.time(),gothic_scene=true,scene_pre_gpu_ms=13,scene_post_gpu_ms=1,hmd_hz=120}
        callbacks.tick(nil,.02)
    end
end
function ab(key) press=key;callbacks.ui();ticks(1) end
hz='A/B/A: HZB (оба глаза)';inst='A/B/A: окклюзия экземпляров'
journal='gothic_vr_occlusion_restore.json';report='gothic_vr_occlusion_ab.json'
""")
l2.execute(s)
l2.execute("""
ticks(1);toggle=true;callbacks.ui()
ab(hz);ticks(700)
assert(values['r.HZBOcclusion']==1 and not flags.VR_DisableHZBOcclusion)
assert(values['r.InstanceCulling.OcclusionCull']==0 and flags.VR_DisableInstanceCulling)
ticks(1300)
local w=disk[report].windows
assert(w.A1.occlusion.hz==0 and w.B.occlusion.hz==1 and w.A2.occlusion.hz==0)
assert(w.B.steamvr_mean.pre_ms==13 and w.B.steamvr_mean.count>=7)
assert(flags.VR_DisableHZBOcclusion and not next(disk[journal]))
ab(inst);ticks(700);assert(values['r.InstanceCulling.OcclusionCull']==1)
context='loading';ticks(1)
assert(values['r.InstanceCulling.OcclusionCull']==0 and flags.VR_DisableInstanceCulling)
context='hmd_gameplay'
ab(hz);ticks(700);assert(values['r.HZBOcclusion']==1)
callbacks.reset()
assert(values['r.HZBOcclusion']==0 and flags.VR_DisableHZBOcclusion)
""")
l2.execute(s)
l2.execute("""
ticks(1);toggle=true;callbacks.ui();reject_oc='r.HZBOcclusion';ab(hz);ticks(700)
assert(not disk[report].windows.B and flags.VR_DisableHZBOcclusion and not next(disk[journal]))
reject_oc=nil;ab(inst);ticks(700)
assert(not flags.VR_DisableInstanceCulling and values['r.InstanceCulling.OcclusionCull']==1)
""")
# Simulate the next launch following an interrupted B window without a reset callback.
l2.execute(s)
l2.execute("""
ticks(1);assert(values['r.InstanceCulling.OcclusionCull']==0 and flags.VR_DisableInstanceCulling)
assert(not next(disk[journal]))
""")
l2.execute("""
toggle=true;callbacks.ui()
bad_queries=true
local writes=commands
ab(hz);ticks(720)
assert(values['r.HZBOcclusion']==0 and flags.VR_DisableHZBOcclusion and writes==commands)
ab(inst);ticks(2050)
local r=disk[report];assert(r.mode=='instances' and r.windows.A2 and r.query_read_incomplete)
assert(r.windows.B.occlusion.queries=='unknown' and r.windows.B.occlusion.kismet.queries.int>177707632)
assert(r.windows.B.occlusion.instances==1 and r.windows.A2.occlusion.instances==0)
bad_queries=false;disagree_bool=true
writes=commands;ab(hz);ticks(720);assert(writes==commands)
disagree_bool=false;ab(hz);ticks(700)
assert(values['r.HZBOcclusion']==1)
bad_queries=true;ticks(65)
assert(values['r.HZBOcclusion']==0 and flags.VR_DisableHZBOcclusion and not disk[report].windows.B)
bad_queries=false;ab(inst);ticks(700)
assert(values['r.InstanceCulling.OcclusionCull']==1)
values['r.AllowOcclusionQueries']=0;ticks(65)
assert(values['r.InstanceCulling.OcclusionCull']==0 and flags.VR_DisableInstanceCulling)
values['r.AllowOcclusionQueries']=1;ab(hz);ticks(700);assert(values['r.HZBOcclusion']==1)
local getter=uevr.api.get_player_controller
uevr.api.get_player_controller=function()return nil end
ticks(1)
assert(flags.VR_DisableHZBOcclusion and disk[journal].mode=='HZB')
uevr.api.get_player_controller=getter
-- Reset retries the journal immediately when the controller returns.
callbacks.reset();assert(values['r.HZBOcclusion']==0 and not next(disk[journal]))
""")
print('PASS: isolated HZB/instance A/B/A, real readback, timestamped GPU samples, loading/reset/reload and rejected writes')

l2.execute(s)
l2.execute('''
local i18n=require('gothic_i18n')
local words=require('gothic_ui_strings')
local function capture(lang)
    local seen={}
    i18n.language=function()return lang end
    imgui.text=function(s)seen[s]=true end
    imgui.checkbox=function(s,v)seen[s]=true;return false,v end
    imgui.button=function(s)seen[s]=true;return false end
    GothicVR_draw_graphics_profile()
    callbacks.ui()
    return seen
end
-- Render a retained numeric status after several consecutive locale changes.
for i=1,40 do
    local name=debug.getupvalue(GothicVR_draw_graphics_profile,i)
    if name=='scale_status' then debug.setupvalue(GothicVR_draw_graphics_profile,i,'Масштаб 58.0%');break end
end
for _,lang in ipairs({'en','ru','de','pl','es'}) do
    local seen=capture(lang)
    assert(seen[string.format(words.opt_scale_percent[lang],58)])
    assert(seen[words.opt_profile_label[lang]] and seen[words.opt_details[lang]])
    if lang~='ru' then
        for line in pairs(seen) do assert(not line:find('Настройки',1,true) and not line:find('Масштаб',1,true),line) end
    end
end
''')

