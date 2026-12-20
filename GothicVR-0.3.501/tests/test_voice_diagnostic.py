from pathlib import Path

from lupa import LuaRuntime


script = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
start = script.index("function pickup.voice_diagnostic(")
end = script.index("function pickup.finishing_tick(", start)
lua = LuaRuntime()
lua.execute("""
pickup={}
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
diagnostic_read=function(fn) local ok,result=pcall(fn);return ok and result or 'unavailable' end
state={ticks=1}
dialogue_input={active=false}
pawn={K2_GetActorLocation=function() return engine_vec(0,0,100) end}
r={ProvocationVoices=0,ProvocationVoiceFailures=0,ProvocationVoiceStatus='idle',ProvocationVoiceTarget=''}
local statics={GetClosestListenerLocation=function(self,hero,p,range,allow,out)
    assert(hero==pawn and p.Z==100 and range>0)
    out.X=allow and 5 or 2
    return true
end}
uevr={api={get_player_controller=function() return {} end,
          find_uobject=function() return {get_class_default_object=function() return statics end} end}}
json={dump_file=function(name,data) assert(name=='gothic_vr_voice.json');report=data end}
""" + script[start:end] + """
pickup.voice_diagnostic(pawn,r)
assert(not report)
r.ProvocationVoices=1
pickup.voice_diagnostic(pawn,r)
assert(#report.samples==1 and report.samples[1].ue_listener.x==2)
assert(report.samples[1].ue_attenuation_listener.x==5)
dialogue_input.active=true
for i=1,30 do state.ticks=i;pickup.voice_diagnostic(pawn,r) end
assert(#report.samples==16 and report.samples[16].tick==30)
pawn={K2_GetActorLocation=pawn.K2_GetActorLocation}
pickup.voice_diagnostic(pawn,r)
assert(#report.samples==1)
dialogue_input.active=false
r.CombatVoiceWindow=true
r.VoiceObservations=2
r.NearbySpeaking=1
r.LastNearbySpeaker='Guard'
r.LastSpeakerPosition=engine_vec(10,20,30)
r.ProvocationVoices=0
pickup.voice_diagnostic(pawn,r)
local sample=report.samples[#report.samples]
assert(sample.combat_or_contact and sample.voice_requests==0 and sample.last_nearby_speaker=='Guard')
assert(sample.last_speaker_position.x==10 and sample.speaking_on_last_probe==1)
""")
print("PASS: voice diagnostics distinguish UE listener overrides and bound history per pawn")
