from pathlib import Path

import re

src = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
audience = (src / "GothicVRLuteAudience.as").read_text(encoding="utf8")
runtime = (src / "GothicVRRuntime.as").read_text(encoding="utf8")
setter = runtime.split("void SetVRLuteAudience(", 1)[1].split("UPROPERTY()", 1)[0]
assert "!= Hero" in setter and "LuteAudience.Pulse = Playing || Hold" in setter
assert all(name not in setter for name in ("Invite(", "Montage", "SetActorRotation", "Clear("))
assert "OwnerWorldAvailable() ? Hero : nullptr" in runtime
assert "LuteAudience.Tick(Hero" in runtime.split("void Tick(float DeltaSeconds)", 1)[1]
admit = audience.split("void Invite(", 1)[1].split("void Tick(", 1)[0]
release = audience.split("void Release(", 1)[1].split("void Clear(", 1)[0]
state = audience.split("class UVRLuteApplauseState", 1)[1].split("struct FVRLuteListener", 1)[0]
assert "VRLuteCanInterrupt(N, Hero)" in admit and "District.Refresh(Hero, Now)" in admit
assert "LineOfSightTo" not in audience and "GetVelocity()" not in admit
assert "District.InRange(Hero, N)" in audience and "District.Reset();" in audience
assert "Board.Active.Remove(L.Serial)" in release
assert release.index("Owned.Serial == L.Serial && Owned.Musician == Hero") < release.index("Owned.OnGracefulExitRequested()")
assert "L.OwnsClip && L.Anim.Montage_IsPlaying(L.Performance)" in release
assert "if (OwnClip) L.Anim.Montage_Stop" in release
assert "L.TurnedIdle && SameState && VRLuteCanInterrupt(L.NPC, Hero)" in release
assert "L.NPC.SetActorRotation(L.StartRotation)" in release
assert admit.index("IsDoingInterruptState()) continue;") < admit.index("DoInterruptState(Reaction)")
assert "Reaction.Musician = Hero;" in admit and "Reaction.Serial = L.Serial;" in admit
turn = state.index("AI.TurnToCharacter")
assert state.index("AI.EndAnyOngoingInteraction();") < turn < state.index("Board.Turned.Add(Serial,")
assert "VRLuteInRange(Musician, Self)" in state and "WaitSeconds(0.32f)" in state
assert "TryInteractionWithoutSpot" not in state and "StopWaitingAndContinueTask();" in state
assert "GetGameTimeSinceCreation() < Expires" in audience
assert "Listeners.Num() <" not in audience and "Chorus.Reset()" in audience
assert "if (CheerAudible) Chorus.Tick" in audience
tick = audience.split("void Tick(AGothicCharacter Hero, float Now, float Delta)", 1)[1]
assert tick.index("District.InRange(Hero, N)") < tick.index("Listeners[I].Present(")
assert tick.index("Board.Turned.Find") < tick.index("Listeners[I].FacingReady = true;") < tick.index("Listeners[I].Present(")
assert "if (Listeners[I].Present(Now, LoopSection)) DirectClips++" in tick
# Execute the actual straight-line AngelScript presentation routine against small
# Unreal montage doubles in Lua. The test converts only the syntax used in this method.
from lupa import LuaRuntime
body = audience.split("bool Present(float Now, FName LoopSection)", 1)[1].split("\n    }", 1)[0].strip()
lines = []
for raw in body.splitlines():
    line = raw.strip().rstrip(";").replace("&&", " and ").replace("||", " or ")
    line = re.sub(r'([0-9])f\b', r'\1', line).replace('n"', '"')
    if line == "{":
        continue
    if line == "}":
        lines.append("end")
        continue
    if line.startswith("if ("):
        condition, action = line[4:].rsplit(")", 1) if line.endswith(")") else line[4:].split(") return", 1)
        line = "if " + condition + " then" + (" return" + action + " end" if action else "")
    lines.append(line)
engine = LuaRuntime()
engine.execute("function Present(Now,LoopSection)\n" + "\n".join(lines) + "\nend")
engine.execute("""
    NPC={}; Anim={}; OwnsClip=false; NextClip=0; Playing=false; ClipDeadline=0; Performance='Clap'
    local active=false; local starts=0; local stops=0; local entry,finish; local playable=false
    NPC.PlayAnimMontage=function(p,rate,section)
        assert(p=='Clap' and rate==1 and section=='Entry')
        if not playable then return 0 end
        starts=starts+1; active=true; return 2
    end
    Anim.Montage_IsPlaying=function(p) return active end
    Anim.Montage_SetNextSection=function(a,b,p)
        assert(p=='Clap')
        if a=='Entry' then entry=b else assert(a==entry);finish=b end
    end
    Anim.Montage_Stop=function(blend,p) assert(p=='Clap'); stops=stops+1; active=false end
    assert(not Present(1,'Loop01') and not Playing)
    playable=true
    assert(Present(2,'Loop01') and Playing and entry=='Loop01' and finish=='None')
    assert(not Present(3,'Loop01') and Playing and starts==1)
    active=false
    assert(Present(5,'Idle01') and entry=='Idle01' and finish=='None')
    assert(not Present(11,'Idle01') and not Playing and stops==1)
    assert(not Present(11.1,'Idle01') and starts==2)
    assert(Present(12,'Idle01') and starts==3)
""")
burst = int(re.search(r"Added < (\d+)", audience)[1])
budget = int(re.search(r"Checked < (\d+)", audience)[1])
people = ["blocked"] * 25 + list(range(15))
joined = set()
cursor = 0
for scan in range(15):
    accepted = 0
    for _ in range(min(budget, len(people))):
        candidate = people[cursor % len(people)]
        cursor += 1
        if candidate == "blocked" or candidate in joined:
            continue
        joined.add(candidate)
        accepted += 1
        if accepted == burst:
            break
assert joined == set(range(15))
from lupa import LuaRuntime

lua = LuaRuntime()
game = (src.parents[2] / "scripts/gothic_vr.lua").read_text(encoding="utf-8-sig")
update = "function pickup.lute_audience(" + game.split("function pickup.lute_audience(", 1)[1].split("function pickup.lute_tick(", 1)[0]
lua.execute("pickup={};state={};function live(o) return o~=nil and not o.dead end")
lua.execute(update)
lua.execute("""
local pawn, session, calls = {}, {}, {}
local actor={SetVRLuteAudience=function(_,p,v) assert(p==pawn);calls[#calls+1]=v end}
pickup.runtime_pawn=pawn
pickup.runtime=actor
for i=1,90 do pickup.lute_audience(pawn,session,false,1/90) end
assert(#calls==0)
for i=1,90 do pickup.lute_audience(pawn,session,true,1/90) end
assert(#calls==3 and calls[1] and calls[2] and calls[3])
pickup.lute_audience(pawn,session,false,0)
pickup.lute_audience(pawn,session,false,0)
assert(#calls==4 and calls[4]==false)
pickup.lute_audience(pawn,session,true,0)
state.loading=true
pickup.lute_audience(pawn,session,false,0)
assert(#calls==5 and session.audience_runtime==nil)
""")
print("PASS: district seats, routine interruption and resumption, finite clip fallback, heartbeat and owned release")
