from pathlib import Path
from os.path import relpath

from lupa import LuaRuntime


lua = LuaRuntime()
lua.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
lua.execute("package.path=test_scripts..';'..package.path")
lua.execute("require('gothic_i18n').language=function()return 'ru' end")
lua.execute("""
clock=100;os.time=function() return math.floor(clock) end;os.clock=function() return clock end
disk={};json={load_file=function(k) return disk[k] end,dump_file=function(k,v) disk[k]=v;return true end}
world='Level /Game/Maps/MainMap/MainMap.MainMap.PersistentLevel';pos=123550;hmd=false
level={get_full_name=function() return world end}
pawn={get_outer=function() return level end,K2_GetActorLocation=function() return {X=pos,Y=-87780,Z=-4825} end}
pc={GetControlRotation=function() return {Yaw=90,Pitch=0} end,IsMoveInputIgnored=function() return blocked end}
UEVR_UObjectHook={exists=function(o) return o~=nil end}
cvars={['r.Streaming.PoolSize']=400,['r.Streaming.UseFixedPoolSize']=0}
lib={GetConsoleVariableFloatValue=function(_,k) return cvars[k] end,
ExecuteConsoleCommand=function(_,pc,cmd) local k,v=cmd:match('(%S+) (.+)');cvars[k]=tonumber(v) end}
uevr={api={get_local_pawn=function() return pawn end,get_player_controller=function() return pc end,
get_console_manager=function() return {find_variable=function(_,k) return cvars[k]~=nil end} end,
find_uobject=function() return {get_class_default_object=function() return lib end} end},
params={vr={is_hmd_active=function() return hmd end,get_mod_value=function() return 'false' end},
functions={is_drawing_ui=function() return overlay end}},
sdk={callbacks={on_post_engine_tick=function(f) tick=f end,on_script_reset=function(f) reset=f end,on_draw_ui=function(f) draw=f end}}}
GothicVR_optimizer_vr_enabled=function() return true end
GothicVR_performance_context=function() return context or 'hmd_gameplay' end
GothicVR_hero_bench_adapter={view=function() return {x=pos,y=-87780,z=-4650,yaw=90,pitch=pitch or 0} end}
command='gothic_vr_bridge_benchmark_command.json';report='gothic_vr_bridge_benchmark.json'
function arm(id,profile) disk[command]={id=id,profile=profile,x=123550,y=-87780,z=-4825,hmd_hz=90,expires_unix=clock+720} end
function step(n) for i=1,n do clock=clock+.05;tick(nil,.05) end end
""")
source = Path(__file__).resolve().parents[1] / "scripts/gothic_vr_performance.lua"
lua.execute(source.read_text(encoding="utf-8"))
lua.execute("""
arm('run1','aba');step(610);assert(not disk[report])
hmd=true;world='Level /Game/Maps/MenuMap/MenuMap.MenuMap.PersistentLevel';step(610);assert(not disk[report])
world='Level /Game/Maps/MainMap/MainMap.MainMap.PersistentLevel';pos=130000;step(610);assert(not disk[report])
pos=123550;disk[command].expires_unix=clock-1;step(610);assert(not disk[report])
arm('run2','aba');overlay=true;step(610);assert(not disk[report])
overlay=false;blocked=true;step(610);assert(not disk[report])
blocked=false;step(3100)
local r=disk[report];assert(r.status=='complete',r.status);assert(r.restored and #r.windows==3)
assert(r.windows[1].values['r.Streaming.PoolSize']==400 and r.windows[2].values['r.Streaming.PoolSize']==3072)
assert(r.windows[3].values['r.Streaming.PoolSize']==400 and cvars['r.Streaming.UseFixedPoolSize']==0)
assert(#r.windows[1].frame_intervals_ms==r.windows[1].frames and r.windows[2].over_hmd_budget==r.windows[2].frames)
assert(r.windows[1].seconds>=30 and r.windows[1].end_unix-r.windows[1].start_unix>=29)
step(45);assert(disk[report]==r)
arm('run3','on');step(650);assert(cvars['r.Streaming.PoolSize']==3072)
context='menu';step(5);assert(disk[report].status:match('aborted') and cvars['r.Streaming.PoolSize']==400)
context=nil;arm('run4','on');step(720);pitch=30;step(180)
assert(disk[report].status:match('aborted') and cvars['r.Streaming.PoolSize']==400)
""")
print("PASS: HMD, MainMap and bridge gates, off/on/off readbacks, raw game intervals, restore on UI interruption")
lua.execute("""
pitch=0;context=nil;cheeky=nil;fs={read=function() if not cheeky then error('missing file') end;return cheeky end}
local scale='r.ScreenPercentage';local journal='gothic_vr_scale_restore.json'
cvars[scale]=66.7;cvars['r.DynamicRes.OperationMode']=0;cvars['r.NGX.DLSS.Enable']=1
uevr.params.vr.get_hmd_width=function() return 2300 end;uevr.params.vr.get_hmd_height=function() return 2464 end
for _,v in ipairs({50,58}) do
    arm('scale'..v,'scale_aba');disk[command].scale_percent=v;step(3110)
    local r=disk[report];assert(r.status=='complete',r.status)
    assert(r.windows[1].scale_actual==66.7 and r.windows[2].scale_actual==v and r.windows[3].scale_actual==66.7)
    assert(r.windows[2].profile=='baseline' and r.windows[2].values.hmd_width==2300)
    assert(cvars[scale]==66.7 and r.restored and not next(disk[journal]))
end
arm('cheeky','scale_aba');cheeky='disableMod=0';step(700)
assert(disk[report].status:match('aborted') and cvars[scale]==66.7)
cheeky=nil
local click=50
imgui={text=function(s) status_text=s end,checkbox=function(label,value)
    if click and label:find(tostring(click)..'%%') then click=nil;return true,true end
    return false,value
end}
GothicVR_draw_graphics_profile();step(2);assert(cvars[scale]==50 and disk[journal].before==66.7)
arm('manual','scale_aba');step(650);assert(disk[report].status:match('rejected'))
local saved=pc;pc=nil;step(2);assert(disk[journal].applied==50)
pc=saved;step(2);assert(cvars[scale]==66.7 and not next(disk[journal]))
click=50;GothicVR_draw_graphics_profile();step(2)
click=58;GothicVR_draw_graphics_profile();step(2);assert(cvars[scale]==58 and disk[journal].before==66.7)
cvars[scale]=74;step(25)
assert(cvars[scale]==74 and not next(disk[journal]))
cheeky='disableMod=0';click=58;GothicVR_draw_graphics_profile();step(2);GothicVR_draw_graphics_profile()
assert(cvars[scale]==58 and disk[journal].before==74)
reset();assert(cvars[scale]==74 and not next(disk[journal]))
""")
print("PASS: scale 50/58 isolated with DLSS and fixed output, off/on compatibility, manual reset, controller loss and external conflict")
lua.execute("""
local name='gothic_vr_optimizer_sample.json'
step(410)
assert(not disk[name].samples.baseline.route)
local enable=true
imgui.checkbox=function(label,v)
    if enable and (label:find('Подробности',1,true) or label:find('Записывать',1,true)) then
        return true,true
    end
    return false,v
end
draw();enable=false
step(45)
for i=1,210 do pos=pos+10;step(1) end
local row=disk[name].samples.baseline
local path=row.route
assert(not row.stationary and path.open.scale==74 and path.close.scale==74 and not path.open.optimizer)
assert(path.open.width==2300 and path.close.height==2464)
assert(path.points[1].t==0 and #path.points>=18 and path.points[#path.points].t==row.seconds)
assert(path.points[#path.points].x-path.points[1].x>1900 and path.end_unix-path.start_unix>=9)
overlay=true;step(420)
assert(not disk[name].samples.baseline.route)
""")
print("PASS: dynamic route samples contain actual scale, tracked view and both endpoints only during headset gameplay")

lua.execute("""
pref_file='gothic_vr_manual_scale.json';scale_file='gothic_vr_scale_restore.json';scale='r.ScreenPercentage'
disk[pref_file]={percent=50};disk[scale_file]={applied=50,before=66.7}
cvars[scale]=50;disk[command]={};overlay=false;context='loading';hmd=false
function select_scale(value,checked)
    imgui.checkbox=function(label,active)
        if label:find('DLSS '..value..'%',1,true) then return true,checked end
        return false,active
    end
    GothicVR_draw_graphics_profile();step(1)
end
""")
source_text = source.read_text(encoding="utf-8")
lua.execute(source_text)
lua.execute("""
step(45);assert(cvars[scale]==66.7 and disk[pref_file].percent==50)
hmd=true;context=nil;step(45)
assert(cvars[scale]==50 and disk[scale_file].before==66.7)
select_scale(58,true);assert(cvars[scale]==58 and disk[pref_file].percent==58)
reset();assert(cvars[scale]==66.7 and disk[pref_file].percent==58)
""")
lua.execute(source_text)
lua.execute("""
step(45);assert(cvars[scale]==58)
cvars[scale]=73;step(50);assert(cvars[scale]==73 and disk[pref_file].percent==0)
select_scale(50,true);assert(disk[scale_file].before==73 and disk[pref_file].percent==50)
select_scale(50,false);step(45);assert(cvars[scale]==73 and disk[pref_file].percent==0)
disk[pref_file].percent=50;cvars[scale]=50
""")
lua.execute(source_text)
lua.execute("""
step(45);assert(not next(disk[scale_file]))
select_scale(50,false);assert(cvars[scale]==50 and disk[pref_file].percent==0)
""")
print("PASS: personal scale survives 347 migration, loading and restart; manual changes and external scale take precedence")

lua.execute(source_text)
lua.execute("""
local pool='r.Streaming.PoolSize'
local fixed='r.Streaming.UseFixedPoolSize'
local interval='r.Streaming.FramesForFullUpdate'
local start='Пул 400 МБ на один проход'
local function check(label,value)
    imgui.checkbox=function(name,old) if name:find(label,1,true) then return true,value end return false,old end
end
local function button(label)
    imgui.button=function(name) return name==label end
    draw();step(1)
end
local function profile(enabled)
    check('GothicVR Optimizer',enabled);GothicVR_draw_graphics_profile();step(2)
    check('unused',false)
end
cvars[pool]=400;cvars[fixed]=0;cvars[interval]=5;cvars[scale]=50
disk[command]={};step(2);profile(true)
assert(cvars[pool]==3072 and cvars[fixed]==1 and cvars[interval]==8)
step(2500);assert(cvars[pool]==3072 and cvars[scale]==50)
local pool_text=false
imgui.text=function(s) if s=='Пул текстур: 3072 МБ' then pool_text=true end end
GothicVR_draw_graphics_profile();assert(pool_text)
check('Подробности',true);draw();check('Записывать',true);draw();check('unused',false)
button(start);assert(cvars[pool]==400 and cvars[interval]==8 and cvars[fixed]==1)
step(220)
for i=1,205 do pos=pos+10;step(1) end
local row=disk['gothic_vr_optimizer_sample.json'].samples.optimizer
assert(row.route and not row.stationary and row.route.open.texture_pool==400 and row.route.close.texture_pool==400)
assert(row.route.open.fixed_pool==1 and row.route.open.streaming_frames==8 and row.values[pool]==400)
step(5);assert(cvars[pool]==3072 and cvars[scale]==50)
button(start);assert(cvars[pool]==400)
local saved=pc;pc=nil;step(3);pc=saved;step(30);assert(cvars[pool]==3072)
button(start);assert(cvars[pool]==400);step(2460);assert(cvars[pool]==3072)
button(start);cvars[pool]=1536;step(30);assert(cvars[pool]==1536)
button(start);assert(cvars[pool]==1536)
profile(false);assert(cvars[pool]==1536 and cvars[fixed]==0 and cvars[interval]==5)
cvars[pool]=400;profile(true);button(start);assert(cvars[pool]==400)
profile(false);step(30);assert(cvars[pool]==400 and cvars[fixed]==0 and cvars[interval]==5)
profile(true);button(start);assert(cvars[pool]==400);reset()
assert(cvars[pool]==400 and cvars[fixed]==0 and cvars[interval]==5)
-- Simulate loss of the Lua VM during the previous-profile pool window.
function arm_previous_pool()
    profile(true);check('Подробности',true);draw();check('Записывать',true);draw();check('unused',false)
    button('Пул 2048 МБ на один проход')
end
""")
lua.execute(source_text)
lua.execute("""
step(2);arm_previous_pool()
assert(cvars['r.Streaming.PoolSize']==2048)
local j=disk['gothic_vr_optimizer_restore.json'].values['r.Streaming.PoolSize'];assert(j.route_pool==2048 and j.before==400)
step(220)
for i=1,205 do pos=pos+10;step(1) end
local r=disk['gothic_vr_optimizer_sample.json'].samples.optimizer
assert(r.route.open.texture_pool==2048 and r.route.close.texture_pool==2048 and r.values['r.Streaming.PoolSize']==2048)
step(5);assert(cvars['r.Streaming.PoolSize']==3072 and not j.route_pool)
arm_previous_pool();assert(cvars['r.Streaming.PoolSize']==2048)
""")
lua.execute(source_text)
lua.execute("""
step(2);assert(cvars['r.Streaming.PoolSize']==400 and cvars['r.Streaming.UseFixedPoolSize']==0)
arm_previous_pool();assert(cvars['r.Streaming.PoolSize']==2048);cvars['r.Streaming.PoolSize']=4096
step(30);reset();assert(cvars['r.Streaming.PoolSize']==4096)
""")
print("PASS: route-only pool control, actual 400 MB at both ends, 3072 MB after movement, timeout, controller loss, external change, disable and reset")
# Real queued commands against the same game-tick/CVar and restore-journal fixture.
lua.execute("disk={};context=nil;hmd=true;blocked=false;overlay=false;GothicVR_optimizer_vr_enabled=function()return true end")
lua.globals().perf_source=source_text
lua.execute("""
local env=setmetatable({},{__index=function(_,k)if k~='uevr' then return _G[k] end end})
local defaults=assert(load(perf_source,nil,'t',env))()
for _,row in ipairs(defaults.settings)do cvars[row[1]]=row[2] end
cvars['r.Streaming.PoolSize']=400;cvars['r.Streaming.UseFixedPoolSize']=0
cvars['r.ScreenPercentage']=74;cvars['r.DynamicRes.OperationMode']=0;cvars['r.NGX.DLSS.Enable']=1
""")
lua.execute(source_text)
lua.execute("""
step(2)
local p=GothicVR_graphics_profiles
assert(p.get()==1)
for _,i in ipairs({2,3,4,1})do
    assert(p.select(i));step(2)
    local actual,status=p.get();assert(actual==i and status=='ready',tostring(actual)..' '..status)
    assert(cvars['r.Streaming.PoolSize']==(i==1 and 400 or 3072))
    assert(cvars['r.ScreenPercentage']==(i==3 and 58 or i==4 and 50 or 74))
    assert(disk['gothic_vr_manual_scale.json'].optimizer==(i~=1))
end
cvars['r.NGX.DLSS.Enable']=0;p.select(4);step(2)
local id,status=p.get();assert(id==1 and status=='error' and cvars['r.ScreenPercentage']==74)
reset();disk['gothic_vr_manual_scale.json']={percent=50};cvars['r.NGX.DLSS.Enable']=1
""")
lua.execute(source_text)
lua.execute("step(25);assert(GothicVR_graphics_profiles.get()==nil and cvars['r.ScreenPercentage']==50);reset()")
print("PASS: four graphics profiles, actual CVar transitions, baseline restoration, DLSS rejection and previous mixed preference")

lua.execute("disk={};blocked=false;cvars['r.ViewDistanceScale']=1;cvars['r.ScreenPercentage']=74")
lua.execute(source_text)
lua.execute("""
step(2)
local p=GothicVR_graphics_profiles
assert(p.select(5));step(2)
assert(p.get()==5 and cvars['r.ViewDistanceScale']==1.25 and cvars['r.ScreenPercentage']==66.667)
assert(disk['gothic_vr_manual_scale.json'].profile==5)
step(600)
local reduced=cvars['r.ScreenPercentage']
assert(reduced<66.667)
for i=1,2700 do clock=clock+.015;tick(nil,.015) end
assert(cvars['r.ScreenPercentage']>reduced)
assert(p.select(3));step(2)
assert(p.get()==3 and cvars['r.ViewDistanceScale']==1 and cvars['r.ScreenPercentage']==58)
assert(p.select(5));step(2);reset()
assert(cvars['r.ViewDistanceScale']==1 and cvars['r.ScreenPercentage']==74)
""")
lua.execute(source_text)
lua.execute("""
step(2);assert(GothicVR_graphics_profiles.get()==5)
cvars['r.ScreenPercentage']=63;step(650);reset()
assert(cvars['r.ScreenPercentage']==63)
""")
print("PASS: adaptive VD preset, sustained slow windows, manual scale handoff, external override and restart")

# A 386 shutdown can leave the old profile selected and a live ownership journal.
lua.execute("""
disk={};blocked=false
local scale='r.ScreenPercentage'
cvars[scale]=100;cvars['sg.ShadowQuality']=4;cvars['r.NGX.DLSS.Enable']=1
disk['gothic_vr_manual_scale.json']={percent=0,optimizer=false,profile=6}
disk['gothic_vr_optimizer_restore.json']={values={
    [scale]={before=66.67,applied=100},['sg.ShadowQuality']={before=2,applied=4},
    ['r.NGX.DLSS.Enable']={before=2,applied=0}
}}
""")
lua.execute(source_text)
lua.execute("""
step(2)
local api=GothicVR_graphics_profiles
assert(api.get()==1 and not api.select(6))
local pref=disk['gothic_vr_manual_scale.json']
assert(pref.profile==1 and pref.percent==0 and not pref.optimizer)
assert(cvars['r.ScreenPercentage']==66.67 and cvars['sg.ShadowQuality']==2)
assert(cvars['r.NGX.DLSS.Enable']==1) -- Changed outside the old preset.
for _,id in ipairs({2,3,4,5,1}) do
    assert(api.select(id));step(2);local actual,status=api.get()
    assert(actual==id and status=='ready',tostring(actual)..' '..status)
end
reset()
""")
print('PASS: migrate retired profile, restore owned settings, keep external overrides and select all five remaining modes')
