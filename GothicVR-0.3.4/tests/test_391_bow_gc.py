"""Lifetime of the two reflected FMOD assets and fallback to stock notifies."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text('utf8')
bridge=(root/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text('utf8')
audio=src[src.index('function pickup.prepare_bow_audio('):src.index('function pickup.end_bow(')]
forget=src[src.index('function pickup.forget_bow_session('):src.index('-- Read-only, once per script load with a bow equipped.')]
for name in ['VRBowPullEvent','VRBowShootEvent']:
    assert 'UPROPERTY() UFMODEvent '+name+';' in bridge
    assert name+'=nullptr;' in bridge.split('void SuspendOwner()',1)[1]
for cached in ('audio.Pull','audio.Shoot','audio.lib','PlayEventAttached','FindEventByName'):
    assert cached not in audio
assert 'Visual.GetWorld()!=GetWorld()' in bridge and 'if (!IsValid(Event)) return false;' in bridge
lua=LuaRuntime()
lua.execute("""
state={};pickup={bow={}};rig={owned={}}
local cls,fn={},{}
count=0;ok=true;hooks=0
function live(obj) return obj and not obj.dead end
function cls:find_function(name) assert(name=='Received_Notify');return fn end
function fn:get_outer()return cls end
function fn:hook_ptr(cb)hooks=hooks+1;hook=cb end
uevr={api={find_uobject=function(_,name)assert(name:find('BlueprintGeneratedClass'));return cls end}}
function world()
    pawn={Mesh={}};args={MeshComp=pawn.Mesh};state.bow_active=true
    rig.weapon={};rig.owned={[rig.weapon]={}}
    r={VRBowPullEvent={},VRBowShootEvent={}}
    function r:PrepareVRBowAudio(p)return p==pawn and self==r and ok end
    function r:PlayVRBowNote(p,w,pos,pull)
        assert(self==r and p==pawn and w==rig.weapon and live(rig.owned[w]))
        if throws then error('unavailable') end
        local event=pull and self.VRBowPullEvent or self.VRBowShootEvent
        if not live(event) then return false end
        count=count+1
        return true
    end
    pickup.runtime=r;pickup.runtime_pawn=pawn
end
"""+audio+forget+"""
world()
for i=1,20 do
    assert(pickup.prepare_bow_audio(pawn) and hooks==1)
    local n={Event=r.VRBowPullEvent}
    assert(hook(nil,n,args)==false and hook(nil,{},args)==nil)
    pickup.bow_note('Pull',pawn,{});pickup.bow_note('Shoot',pawn,{})
    assert(count==i*2)
    state.loading=true;pickup.bow_note('Pull',pawn,{});assert(hook(nil,n,args)==nil);state.loading=false
    rig.owned[rig.weapon].dead=true
    pickup.bow_note('Shoot',pawn,{});assert(hook(nil,n,args)==nil)
    rig.owned[rig.weapon].dead=false
    r.dead=true;pickup.bow_note('Pull',pawn,{});assert(hook(nil,n,args)==nil)
    local old=pawn
    world();pickup.bow_note('Shoot',old,{});assert(hook(nil,n,args)==nil and count==i*2)
    pickup.forget_bow_session();assert(not pickup.bow_audio.mesh and not pickup.bow_audio.owner)
    state.bow_active=true
end
ok=false;assert(not pickup.prepare_bow_audio(pawn));ok=true
assert(pickup.prepare_bow_audio(pawn))
local n={Event=r.VRBowPullEvent}
r.VRBowShootEvent=nil;pickup.bow_note('Shoot',pawn,{})
assert(hook(nil,n,args)==nil and count==40)
world();throws=true;assert(pickup.prepare_bow_audio(pawn));pickup.bow_note('Pull',pawn,{})
assert(not pickup.bow_audio.mesh and count==40)
throws=false;assert(pickup.prepare_bow_audio(pawn));pickup.bow_note('Pull',pawn,{})
assert(count==41 and hooks==1 and not pickup.bow_audio.error)
""")
print('PASS: 20 owner changes, one notify hook, stale rig and world, missing asset, stock fallback and recovery')

