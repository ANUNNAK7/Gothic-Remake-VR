from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
runtime = (Path(__file__).resolve().parents[1] /
           'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
guard = runtime.split('bool ExecutionAllowed(', 1)[1].split('int QueueFinisher(', 1)[0]
for condition in ('State_Immortal','State_IgnoreAllDamage','FinishingDamageFilterAllows(Target)','State_UnKillable','State_Invulnerable','GothicVR_Training'):
    assert condition in guard
assert 'Target.IsHuman()' not in guard
filter_rule = runtime.split('bool FinishingDamageFilterAllows(', 1)[1].split('bool ExecutionAllowed(', 1)[0]
assert 'if (!TargetASC.HasGameplayTag(GameplayTag::Filter_Damage)) return true;' in filter_rule
assert 'TargetASC.GetAllChildTags(GameplayTag::Filter_Damage, RequiredTags)' in filter_rule
assert 'if (SourceASC.HasGameplayTag(Required)) return true;' in filter_rule and filter_rule.strip().endswith('return false;\n    }')
assert '!Finishable(Target)' in runtime.split('int QueueFinisher(', 1)[1].split('void FinishTick(', 1)[0]
commit = runtime.split('void FinishTick(', 1)[1].split('void ReportFinishingDeath(', 1)[0]
assert commit.index('!Finishable(P.Target)') < commit.index('TargetASC.AddTag')
assert 'if (!CutOnImpact && !P.ImmediateFinish && !P.Blade.AfterRecovery && P.Target.IsHuman() && !Held.Contains(P.Target)' in commit
assert 'if (CutOnImpact || P.Blade.AfterRecovery || P.Time >=' in commit
for condition in ('P.Blade.Target == P.Target', 'P.Blade.ExactSegment', '!P.Blade.Thrust', 'P.Blade.Speed >= 2.4f',
                  'GothicVRSeveredPart::Distal(P.Blade.Bone) != NAME_None', 'GothicVRPreparedParts::HasPreparedJoint(P.Target, P.Blade.Bone)'):
    assert condition in commit[commit.index('CutOnImpact = P.Blade'):commit.index('ConfirmBladeContact(P.Blade)')]
assert commit.index('FinishCrySounds++') < commit.index('P.Target.IsHuman() ? 0.20f : 0.0f') < commit.index('TargetASC.AddTag')
melee = runtime.split('void MeleeTick()', 1)[1].split('bool Finishable(', 1)[0]
assert melee.count('GothicGAS::ApplyDamageTo') == 1 and melee.index('MeleeHits.Empty()') < melee.index('GothicGAS::ApplyDamageTo')
assert 'Carry.GetEquippedItemDefinition() != Hit.Weapon' in melee and 'Object.CanReceiveImpact()) Object.OnImpact();' in melee
assert 'Door.m_DoorType == EDoorType::Impact' in runtime
for participant in ('Hero', 'P.Target'):
    assert commit.index(f'CanSeeCharacter({participant}.CharacterState)') < commit.index('Witnesses.AddUnique')
    assert commit.index(f'LineOfSightTo({participant})') < commit.index('Witnesses.AddUnique')
assert commit.index('Witnesses.AddUnique') < commit.index('PendingDeathReports.Add(P)') < commit.index('TargetASC.AddTag')
assert 'GetGameTimeSinceCreation() + 2.0f' in commit
delivery = runtime.split('void FinishWitnessTick()', 1)[1].split('\n    }', 1)[0]
assert delivery.index('Now < P.Time') < delivery.index('PendingDeathReports.RemoveAt') < delivery.index('ReportFinishingDeath')
assert delivery.index('if (Dead)') < delivery.index('DeathBreathSounds++') < delivery.index('ReportFinishingDeath')
assert 'ApplyGameplayEffect' not in delivery
assert 'PendingDeathReports.Empty()' in runtime and 'FinishWitnessTick();' in runtime
report = runtime.split('void ReportFinishingDeath(', 1)[1].split('\n    }', 1)[0]
assert report.index('!Victim.IsDead()') < report.index('RegisterGlobalCrimeOnly') < report.index('AI.AssessEvent')
assert 'Crime_Murder' in report and 'AIEvent_Sensed_OtherKilled' in report
assert 'for (auto Observer : Witnesses)' in report and 'Event.Instigator.Character = Killer;' in report
assert 'Event.Origin.Character = Victim;' in report and 'Event.Affected = Event.Origin;' in report
assert 'Event.Sensing.CharacterState = Observer.CharacterState;' in report
for key in ('witness_eligible','witness_delivered','witness_outcome','witness_revision'):
    assert key+'=' in s
print('PASS: finisher witness source contract, pre-death two-person visibility and native murder assessment order')

