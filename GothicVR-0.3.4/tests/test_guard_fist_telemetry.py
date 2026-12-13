"""Check the dedicated ABI and that only finalized GAS fist decisions publish it."""
from pathlib import Path
src=Path(__file__).resolve().parents[1]/'native/GothicVRBridge/Script'
r=(src/'GothicVRRuntime.as').read_text(encoding='utf8')
g=(src/'GothicVRGuard.as').read_text(encoding='utf8')
for name in ('Incoming','Forearm','Palm','Fingers'):
    assert f'UPROPERTY() int GuardHumanFist{name}=0;' in r
    assert g.count(f'R.GuardHumanFist{name}++;')==1
assert 'UPROPERTY() FString GuardLastFistReason;' in r and g.count('GuardLastFistReason=')==1
execution=g.split('void Execute(',1)[1]
assert 'Target == Runtime.Hero' in execution
assert 'bool HumanPunch=Direct && Source.IsHuman() && IsValid(Weapon)' in execution
assert 'Item_Weapon_Fist' in execution and 'Hit.GetActor()==Target' in execution
assert execution.count('RecordFistResult(')==execution.count('if (HumanPunch) RecordFistResult(')==4
claims=execution.index('if (!Runtime.ClaimGuardReaction(Source)) return;')
assert claims < execution.index('Arm ? Part : 3') < execution.index('GothicGAS::SendGameplayEvent(')
print('PASS: fist telemetry ABI, GAS target filtering, dedicated final reasons and reaction deduplication order')
