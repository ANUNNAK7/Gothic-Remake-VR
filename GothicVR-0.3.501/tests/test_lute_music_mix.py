"""The music fader belongs to audible independent lute playback, across item lifetimes."""
from pathlib import Path

from lupa import LuaRuntime


base = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().Music = vm.execute((base / 'scripts/gothic_lute_music.lua').read_text(encoding='utf-8-sig'))
vm.execute("""
local bus_path='FMODBus /Game/FMOD/Buses/bySNAP_NONDIEGETIC/byVCA_MUSIC.byVCA_MUSIC'
local bus, lib, writes, mesh = {}, {}, {}, {}
local vca, gain, voice, sfx = .8, 1, .7, .3
local resolves, failures, broken, cache, available = 0,0,false,true,true
local playing = true
local function live(o) return type(o)=='table' and not o.dead end
uevr={api={find_uobject=function(_,name)
    if name==bus_path then resolves=resolves+1;return bus end
    if name=='Class /Script/FMODStudio.FMODBlueprintStatics' then
        return {get_class_default_object=function() return lib end}
    end
    if name:match('^FMODEvent ') then return {} end
    error('unexpected lookup '..name)
end}}
function lib:BusSetVolume(b,value)
    assert(b==bus)
    if broken then failures=failures+1;error('FMOD temporarily rebuilding') end
    assert(value>=0 and value<=1)
    writes[#writes+1]=value;gain=value
end
function lib:PlayEventAttached(_,_,_,_,_,_,autoplay)
    if not available then return nil end
    return {SetProgrammerSoundName=function() end,Play=function() end,
        SetVolume=function(_,v) assert(not autoplay and v==2) end,
        Stop=function() end, SetPaused=function() end,IsPlaying=function() return playing or autoplay end}
end
json={load_file=function() return cache and {schema=2,tracks={
    {name='oldCampGomez_day_LUTE',sha256=string.rep('0',64)},
    {name='newCampTavern_LUTE',sha256=string.rep('1',64)}}} end}
local function create() return Music.new(live,function() return {} end) end
local function tick(n,interrupted)
    for i=1,n do Music.tick_mix(1/90,interrupted) end
end
local s=create();s:update(mesh,false,.1);tick(60);assert(gain==1 and resolves==0)
s:update(mesh,true,.01);tick(5)
assert(gain>0 and gain<1);tick(30)
assert(gain==0 and vca*gain==0 and voice==.7 and sfx==.3)
local held=#writes
for i=1,600 do s:update(mesh,i%9==0,1/90);Music.tick_mix(1/90) end
assert(#writes==held and resolves==1)
vca=.4
s:update(mesh,false,.91);tick(7);assert(gain>0 and gain<1)
tick(50);assert(gain==1 and vca==.4)
s:update(mesh,true,.01);tick(24);assert(gain==0 and resolves==1 and vca*gain==0)
s:stop();tick(9);assert(gain>0 and gain<1)
local other=create();other:update(mesh,true,.01);tick(25);s:stop();tick(36)
assert(gain==0 and Music.mix.owner==other)
Music.tick_mix(.02,true)
assert(gain==1 and not Music.mix.active and voice==.7 and sfx==.3)
other:stop()
s=create();s:update(mesh,true,.02);tick(24);assert(gain==0)
broken=true;Music.tick_mix(.01,true);local f=failures
tick(45,true);assert(f==1 and failures==f)
broken=false;tick(59,true);assert(gain==1 and not Music.mix.active)
s:stop()
s=create();s:update(mesh,true,.02);tick(24);assert(gain==0)
Music.reset_mix();assert(gain==1 and not Music.mix.active)
local written=#writes
cache=false;s=create();s:update(mesh,true,.01);tick(100)
assert(s.source=='npc_event' and #writes==written)
s:stop();cache=true;available=false
s=create();s:update(mesh,true,.01);tick(100)
assert(#writes==written)
available=true;playing=false
s=create();s:update(mesh,true,.01);tick(40)
assert(#writes==written)
playing=true;s=create();s:update(mesh,true,.01);tick(30);assert(gain==0)
for i=1,25 do s:update(mesh,true,.1) end
playing=false;s:update(mesh,false,.51);tick(4);assert(gain>0 and gain<1)
tick(40);assert(gain==1 and vca==.4) -- natural end of an established performance
""")
main = (base / 'scripts/gothic_vr.lua').read_text(encoding='utf-8-sig')
tick = main.split('cb.on_post_engine_tick(function(_,dt)', 1)[1]
assert tick.index('audio.tick_mix(dt,state.loading') < tick.index('if not live(world) or not live(controller_now) then')
reset = main.split('cb.on_script_reset(function()', 1)[1]
assert reset.index('pickup.lute_audio.reset_mix()') < reset.index('if state.loading then Core.player_camera_aim')
print('PASS isolated music mix, VCA slider, attack/release, ownership, travel and reset')
