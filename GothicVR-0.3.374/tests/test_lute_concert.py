from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
concert = (root / "native/GothicVRBridge/Script/GothicVRLuteAudience.as").read_text()
cheers = concert.split("struct FVRLuteCheers", 1)[1].split("struct FVRLuteAudience", 1)[0]
assert "Sound_Voice_Reaction_Concert_Appreciate" in cheers
assert "Sound_Voice_Reaction_Concert_Brawl" in cheers
assert "Sound_Voice_Reaction_Interjection_Happy" in cheers
assert "Sound_Voice_Reaction_WatchFight" not in cheers
assert cheers.count("SayVoicelineWithContext") == 1
assert "if (!Listeners[Index].FacingReady) continue" in cheers
assert "Listeners[Index].Playing" not in cheers
assert "Speaker.CharacterState.IsSpeaking()" in cheers
assert "if (Say(Speaker))" in cheers
assert "if (CheerAudible) Chorus.Tick" in concert and "Chorus.Reset()" in concert

main = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8-sig")
fn = main[main.index("function pickup.lute_totals("):main.index("function pickup.lute_tick(")]
lua = LuaRuntime()
lua.execute("pickup={};state={};function live(o) return o and not o.dead end")
lua.execute(fn)
lua.execute("""
    local pawn, session, calls = {}, {}, {}
    local actor = {SetVRLuteAudience=function(_, target, playing, hold)
        assert(target == pawn); calls[#calls+1] = {playing, hold}
    end}
    pickup.runtime_pawn=pawn; pickup.runtime=actor
    local function step(playing, seconds, paused)
        pickup.lute_audience(pawn, session, playing, seconds, paused)
        return calls[#calls]
    end
    local function status(playing, hold)
        local last=calls[#calls]; assert(last[1]==playing and last[2]==hold)
    end
    step(true,.02,false); status(true,false)
    step(false,.2,true); status(false,true)
    step(true,.1,false); status(true,false)
    step(false,.25,true); status(false,true)
    step(false,.4,true); status(false,false)
    assert(not session.audience_runtime)
    local stopped=#calls; step(false,.3,true); assert(#calls==stopped)
    step(true,.1,false); step(false,0,false); status(false,false)
    step(true,.1,false); state.loading=true; stopped=#calls
    step(false,.1,true); assert(#calls==stopped and not session.audience_runtime)
""")

# FMOD may still report a live source while the performer's hand is stationary.
motion = main[main.index("    s.since_strum=stroke"):main.index("    pickup.lute_shape.advance_chord")]
lua.execute("function test_motion(pawn,s,stroke,dt)\n" + motion + "\nend")
lua.execute("""
    state.loading=false
    local pawn={}; local session={music={audible=true,track='lute'}}; local now=0
    local actor={listeners=2,last_stop=nil}
    function actor:SetVRLuteAudience(p,playing,hold)
        assert(p==pawn)
        self.active=playing or hold
        if not self.active then self.last_stop=now end
    end
    function actor:GetVRLuteListenerCount() return self.listeners end
    function actor:GetVRLuteClapCount() return self.listeners end
    function actor:GetVRLuteReleasedCount() return 2 end
    function actor:GetVRLuteJoinedTotal() return 10 end
    function actor:GetVRLuteClapStartTotal() return 7 end
    function actor:GetVRLuteVoiceAttempts() return 2 end
    function actor:GetVRLuteVoiceMissing() return 0 end
    function actor:GetVRLuteVoiceRejected() return 0 end
    function actor:GetVRLuteVoiceSpoken() return now>0 and 3 or 2 end
    pickup.runtime_pawn=pawn;pickup.runtime=actor
    local report
    json={dump_file=function(_,r) report=r end}
    test_motion(pawn,session,true,.01); assert(actor.active)
    for i=1,45 do now=i*.05;test_motion(pawn,session,false,.05) end
    assert(not actor.active and actor.last_stop>=.9 and actor.last_stop<=1.51)
    assert(pickup.lute_release_sample)
    pickup.check_lute_release(pawn,.5);assert(pickup.lute_release_sample)
    actor.listeners=0
    pickup.check_lute_release(pawn,.5);assert(not pickup.lute_release_sample)
    assert(report.phase=='stopped' and report.released_total==2 and report.outcome.accepted_voice==1)
""")
print("Concert voices, speaker eligibility, musical rests, explicit stop and loading OK")
