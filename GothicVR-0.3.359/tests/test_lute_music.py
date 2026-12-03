"""Exercise the game-tick FMOD interface, including track breaks and fallback."""
from pathlib import Path

from lupa import LuaRuntime


here = Path(__file__).resolve().parent
module = here / 'gothic_lute_music.lua'
if not module.is_file():
    module = here.parent / 'scripts' / module.name
vm = LuaRuntime(unpack_returned_tuples=True)
vm.globals().Music = vm.execute(module.read_text(encoding='utf-8-sig'))
vm.execute("""
local cache = {schema=2,tracks={
    {name='oldCampGomez_day_LUTE',sha256=string.rep('a',64)},
    {name='newCampTavern_LUTE',sha256=string.rep('b',64)}
}}
local available = true
json = {load_file=function() return available and cache end}
local opened, lib, fail = {}, {}, false
function lib:FindEventByName(path) return {path=path} end
function lib:PlayEventAttached(event, parent, name, pos, relative, stop, autoplay, destroy)
    assert(parent and name=='None' and relative==0 and stop and destroy)
    local c = {parent=parent,playing=autoplay,path=event.path}
    function c:SetProgrammerSoundName(file)
        assert(not self.playing)
        if fail then error('programmer source missing') end
        self.file=file
    end
    function c:Play() assert(self.file);self.playing=true end
    function c:SetVolume(v) assert(self.playing and self.file and not self.gain);self.gain=v end
    function c:Stop() self.playing=false;self.stopped=true end
    function c:K2_DestroyComponent() self.destroyed=true end
    function c:GetOwner() return self.parent end
    function c:SetPaused(p) self.paused=p end
    function c:IsPlaying() return self.playing end
    opened[#opened+1]=c
    return c
end
uevr = {api={find_uobject=function(_,name)
    if name:match('^Class ') then return {get_class_default_object=function() return lib end} end
end}}
local function new()
    return Music.new(function(o) return o~=nil and o~=false and not o.destroyed end,function() return {} end)
end
local a,b={},{}
local s=new()
s:update(a,false,.1);assert(#opened==0)
s:update(a,true,.02);local c=opened[1]
assert(s.track=='oldCampGomez_day_LUTE' and s.source=='local_stem')
assert(c.file=='GothicVRLuteCache/oldCampGomez_day_LUTE.wav' and c.playing and c.parent==a and c.gain==2)
for i=1,15 do s:update(a,i%3==0,.1) end
assert(#opened==1 and not c.paused)
s:update(a,false,.9);assert(c.paused)
s:update(a,true,.1);assert(not c.paused and #opened==1)
s:update(a,false,5.5);assert(c.stopped and s.source=='idle')
s=new();s:update(a,true,.01);assert(s.track=='newCampTavern_LUTE' and opened[2].gain==2)
s:update(b,false,.02);assert(opened[2].stopped)
s:update(b,true,.02);assert(s.track=='oldCampGomez_day_LUTE')
s:update(nil,false,.02);assert(opened[3].stopped)
s:stop()
available=false;s=new();s:update(a,true,.1)
assert(s.source=='npc_event' and opened[4].path:match('LutePlay_Loop$') and opened[4].playing and not opened[4].gain)
s:update(a,false,1.0);assert(opened[4].stopped)
available=true;fail=true;s=new();s:update(a,true,.02)
assert(s.source=='npc_event' and s.cache_error and opened[5].destroyed and opened[6].playing)
s:stop()
fail=false;s=new();s:update(a,true,.02);opened[7].destroyed=true
s:update(a,true,.1);assert(s.source=='npc_event' and s.cache_error)
s:stop();s:stop()

local info={schema=1,tracks={['VistaPoint.wav']=string.rep('c',64),['HerrMannelig.wav']=string.rep('d',64)}}
json.load_file=function(name)
    if name=='gothic_vr_lute_repertoire.json' then return info end
    return cache
end
local names={}
for i=1,4 do
    s=new();s:update(a,true,.02)
    names[s.track]=(names[s.track] or 0)+1
    if s.track=='Vista Point' then
        assert(opened[#opened].file=='GothicVRLuteCache/VistaPoint.wav')
        assert(opened[#opened].gain==1.75)
    elseif s.track=='Herr Mannelig' then
        assert(opened[#opened].file=='GothicVRLuteCache/HerrMannelig.wav')
    end
    s:stop()
end
assert(names['Vista Point']==1 and names['Herr Mannelig']==1 and names['oldCampGomez_day_LUTE']==1 and names['newCampTavern_LUTE']==1)
cache.tracks[3]={name='oldCampRing_night_LUTE',sha256=string.rep('e',64)}
cache.tracks[4]={name='oldCampRing_day_LUTE',sha256=string.rep('f',64)}
cache.tracks[5]={name='unlisted_file',sha256=string.rep('a',64)}
names={}
for i=1,6 do
    s=new();s:update(a,true,.02)
    assert(s.source=='local_stem' and not names[s.track])
    names[s.track]=opened[#opened].file;s:stop()
end
for _, name in ipairs({'oldCampRing_day_LUTE','oldCampRing_night_LUTE'}) do
    assert(names[name]=='GothicVRLuteCache/'..name..'.wav')
end
cache.tracks[3].sha256=string.rep('z',64)
names={}
for i=1,5 do s=new();s:update(a,true,.02);names[s.track]=true;s:stop() end
assert(names.oldCampRing_day_LUTE and not names.oldCampRing_night_LUTE and not names.unlisted_file)
info.tracks['HerrMannelig.wav']=nil
json.load_file=function(name) if name=='gothic_vr_lute_repertoire.json' then return info end end
names={}
for i=1,2 do
    s=new();s:update(a,true,.02);names[s.source]=s.track;s:stop()
end
assert(names.local_stem=='Vista Point' and names.npc_event:match('LutePlay_Loop$'))
info.tracks['VistaPoint.wav']='../other';s=new();s:update(a,true,.02);assert(s.source=='npc_event');s:stop()
""")
print('Lute music: strum continuity, short pause, alternate stems, cleanup, NPC fallbacks OK')
