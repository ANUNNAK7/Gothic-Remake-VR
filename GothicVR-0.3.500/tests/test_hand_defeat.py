from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
main = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
runtime = (root / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(main)
lua.execute("""
local function p(x,y,z) return {x=x,y=y,z=z} end
local wall=p(-1,0,0)
local palm={p(0,0,0),p(0,4,6),p(0,-4,6)}
for _,fps in ipairs({30,45,60,90}) do
    local step=325/fps
    assert(Core.hand_strike(false,p(step*fps,0,0),wall,palm)=='slap')
    assert(Core.hand_strike(true,p(step*fps,0,0),wall,palm)=='fist')
end
assert(Core.hand_strike(false,p(325,0,0),wall,{palm[1],palm[3],palm[2]}))
assert(Core.hand_strike(true,p(190,0,0),wall,nil))
assert(not Core.hand_strike(false,p(190,0,0),wall,palm))
assert(not Core.hand_strike(false,p(325,0,0),wall,{p(0,0,0),p(4,0,0),p(0,4,0)}))
assert(not Core.hand_strike(false,p(320,560,0),wall,palm))
assert(not Core.hand_strike(true,p(-350,0,0),wall,palm))
assert(not Core.hand_strike(false,p(1600,0,0),wall,palm))
""")
rest = runtime.split('void StrikeRestingBody(', 1)[1].split('UFUNCTION', 1)[0]
assert rest.index('Hit.StrikeState == 2 || !Finishable(Target)') < rest.index('QueueFinisher(Hero, Target, true)')
assert 'RefreshDownedRecovery(Target,true)' in rest and 'PendingHandImpacts.Add(Hit)' in rest
assert 'ApplyDamageTo' not in rest and 'GiveExperience' not in rest
assert 'HandDefeats[I].Target == Target' in rest
assert 'const int FinalHit = 7;' in rest
assert 'if (Count < FinalHit - 1) Count += 1' in rest and '== 1) Count = FinalHit' in rest
assert 'Hit.StrikeState == 1 && Held.Contains(Target) && Finishable(Target)' in runtime
assert '!HeldFinisher && AirPunchEligible(I,Hit)' in runtime
assert 'if (InAir) LaunchAirPunch(I,Hit,Now)' in runtime
assert 'Hit.StrikeState == HandTargetState(Target)' in runtime
assert 'contact.touching~=touch.actor' in main and 'not touch.persistent' in main
award = runtime.split('void ResolveHandContacts(', 1)[1].split('void StrikeRestingBody(', 1)[0]
assert award.index('!Target.IsDefeated()') < award.index('GetLastAttackerCharacter() != Hero')
assert award.index('AddTag(GameplayTag::State_KillBountyGranted)') < award.index('GiveExperience(Amount)')
slap = runtime.split('bool QueueRestingSlap(', 1)[1].split('UFUNCTION', 1)[0]
assert 'Slaps[Hand]=Hit' in slap and 'QueueFistHit' not in slap and 'FistHits' not in slap
sound_only = runtime.split('void SlapTick(',1)[1].split('void SoundFistAt(',1)[0]
assert sound_only.index('Slaps[I]=Empty') < sound_only.index('PlayContactSound(T,')
assert 'StandingSlapSounds++' in sound_only and 'RestingSlapSounds++' in sound_only
assert 'ApplyDamageTo' not in sound_only and 'StrikeRestingBody' not in sound_only
assert 'SFX_ACTION_Clap_Single' in runtime
live_contact = runtime.split("bool LiveContactRagdoll(", 1)[1].split("bool RequestLiveRagdoll(", 1)[0]
assert live_contact.index("if (!CanOverpower(Target))") < live_contact.index("return RequestLiveRagdoll(")
assert "Hero.CharacterState.GetStrengthAttribute(-1.0f)>=Opponent" in runtime
print('Fist damage, standing palm shove, sound-only resting slap, defeated targets and XP gates passed')
