"""One complete verified clip per edge, randomized across cycles without overlap."""
import hashlib
import json
import re
import wave
from array import array
from pathlib import Path

from lupa import LuaRuntime


base = Path(__file__).resolve().parents[1]
folder = base / 'voice'
clips = json.loads((folder / 'gothic_vr_understood.json').read_text('utf-8'))['clips']
assert {clip['game'] for clip in clips} == {'g1', 'g2', 'g3'}
assert {p.name for p in folder.glob('*.wav')} == {clip['file'] for clip in clips}
assert len(clips) == 11
assert all(re.search(r'_15_\d+\.wav$', clip['id'], re.I) for clip in clips if clip['game'] == 'g2')
assert len({clip['sha256'] for clip in clips}) == len(clips)
for clip in clips:
    path = folder / clip['file']
    assert hashlib.sha256(path.read_bytes()).hexdigest() == clip['sha256']
    with wave.open(str(path)) as sound:
        assert sound.getparams()[:3] == (1, 2, 32000)
        assert abs(sound.getnframes() / sound.getframerate() - clip['seconds']) <= .001
        pcm = array('h', sound.readframes(sound.getnframes()))
        assert max(map(abs, pcm)) > 8000

vm = LuaRuntime()
vm.globals().Voice = vm.execute((base / 'scripts/gothic_understood.lua').read_text('utf-8'))
vm.execute("""
math.randomseed(314)
local api,lib,cls,event,pawn={},{},{},{},{Mesh={}}
function api:find_uobject(path) if path:match('^Class ') then return cls end end
function cls:get_class_default_object() return lib end
function lib:FindEventByName(path) assert(path=='event:/VO/VO_UI'); return event end
local last,now,stops=nil,0,0
local tracker={K2_GetComponentLocation=function() error('HMD position must not affect 2D speech') end}
function lib:PlayEventAttached(ev,mesh,bone,_,_,stop,automatic,destroy)
    assert(ev==event and mesh==pawn.Mesh and bone=='None' and stop and not automatic and destroy)
    last={IsPlaying=function(self) return self.playing end,
        SetProgrammerSoundName=function(self,s) self.name=s end,
        Play=function(self) self.playing=true end,Stop=function(self) self.playing=false;stops=stops+1 end,
        SetVolume=function(self,gain) assert(self.playing and gain==0.5);self.gain=gain end}
    return last
end
json={load_file=function() return {clips={{file='a.wav',seconds=.556},{file='b.wav',seconds=.838},
    {file='c.wav',seconds=1.438}}} end}
local v=Voice.new(api,function(x) return x~=nil end,function() return {} end,function() return now end)
local previous
for round=1,4 do
    local seen={}
    for i=1,3 do
        assert(v:press(pawn,tracker)=='started')
        assert(last.gain==.5 and last.name=='GothicVRVoices/'..v.last and not seen[v.last] and previous~=v.last)
        seen[v.last]=true; previous=v.last
        local count=v.count
        now=now+v.duration-.01
        assert(v:press(pawn,tracker)=='already_playing' and v.count==count)
        now=now+.15
        assert(last.playing)  -- The event still claims playback after its WAV ends.
    end
end
assert(stops==11 and v.count==12)
-- World replacement: never call into the departing component. A paused
-- dialogue clock or the previous utterance must not block this pawn.
local old=last
pawn={Mesh={}}
assert(v:press(pawn,tracker)=='started' and old.playing and stops==11)
v:leave(pawn)
assert(not last.playing and v.owner==nil)
""")
