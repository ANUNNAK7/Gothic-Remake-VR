from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.execute("""
local function object() return {} end
live=function(v) return type(v)=='table' end
state={bow_active=true};pickup={};rig={weapon=object()};pawn={Mesh=object()}
point={X=345,Y=72,Z=110};events={Pull=object(),Shoot=object()};sounds={};hooks=0
local cls,fn={},{}
function cls:find_function(n) assert(n=='Received_Notify');return fn end
function fn:get_outer() return cls end
function fn:hook_ptr(f) hooks=hooks+1;notify=f end
rig.owned={[rig.weapon]={}}
pickup.runtime_pawn=pawn
pickup.runtime={VRBowPullEvent=events.Pull,VRBowShootEvent=events.Shoot}
function pickup.runtime:PrepareVRBowAudio(who) assert(who==pawn);return true end
function pickup.runtime:PlayVRBowNote(who,mesh,p,pull)
    assert(who==pawn and mesh==rig.weapon and p==point)
    sounds[#sounds+1]=pull and self.VRBowPullEvent or self.VRBowShootEvent;return true
end
uevr={api={find_uobject=function(_,name)
    if name:find('BlueprintGeneratedClass') then return cls end
    error('Unexpected resource lookup')
end}}
""")
lua.execute(src[src.index('function pickup.prepare_bow_audio('):src.index('function pickup.end_bow(')])
pull = src[src.index('            if b.active and not b.audio_checked'):src.index('            if b.active and rig.weapon and b.visual')]
lua.execute('function frame(b,pawn,a) local bow_mesh_travel=.52\n' + pull + '\nend')
flight = src[src.index('    if not movement:IsActive() then return end', src.index('function pickup.bow_projectile(')):
             src.index("    local hit=StructObject.new", src.index('    b.last_fired_arrow=arrow', src.index('function pickup.bow_projectile(')))]
lua.execute('function sample(b,arrow,movement) local shot=b.shot;if not shot then return end\n' + flight + '\nend')
lua.execute("""
b={active=true,string_stretch=.02}
frame(b,pawn,point);assert(#sounds==0)
b.string_stretch=.23
for i=1,90 do frame(b,pawn,point) end
assert(hooks==1 and #sounds==1 and sounds[1]==events.Pull)
local own={MeshComp=pawn.Mesh}
assert(notify(nil,{Event=events.Pull},own)==false and notify(nil,{Event=events.Shoot},own)==false)
assert(notify(nil,{Event={}},own)==nil and notify(nil,{Event=events.Shoot},{MeshComp={}})==nil)
local move={IsActive=function()return true end,Velocity={X=0,Y=0,Z=0}}
b.shot={audio=true,pawn=pawn,origin=point};sample(b,{},move);assert(b.shot and #sounds==1)
-- A rejected release/timed out arrow is never accompanied by a shoot sound.
b.shot=nil;sample(b,{},move);assert(#sounds==1)
b.shot={audio=true,pawn=pawn,origin=point};move.Velocity.Z=900
for i=1,15 do sample(b,{},move) end
assert(#sounds==2 and sounds[2]==events.Shoot and not b.shot)
state.crossbow_active=true
pickup.bow_note('Shoot',pawn,point);assert(#sounds==2 and notify(nil,{Event=events.Shoot},own)==nil)
""")
assert 'if not b.active then b.pull_note=nil end' in src
bridge = (Path(__file__).resolve().parents[1] / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text('utf8')
assert 'PlayEventAttached(Event,Visual,n"None",Point,EAttachLocation::KeepWorldPosition,true,true,true)' in bridge
print('PASS: one pull on physical travel, one shoot only on flight, no duplicate player notify, stock NPC/crossbow preserved')
