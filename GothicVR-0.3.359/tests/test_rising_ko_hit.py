from pathlib import Path

root=Path(__file__).resolve().parents[1]
src=root/"native/GothicVRBridge/Script"
mod=(src/"GothicVRRisingHit.as").read_text(encoding="utf-8-sig")
runtime=(src/"GothicVRRuntime.as").read_text(encoding="utf-8-sig")
bridge=(src/"GothicVRInventoryBridge.as").read_text(encoding="utf-8-sig")
lua=(root/"scripts/gothic_vr.lua").read_text(encoding="utf-8-sig")
assert '"/Hits/Defeated/"' in mod and '"_Out_"' in mod and 'Montage_IsPlaying(Clip)' in mod
assert "IsVRFinishingTarget(actor)" in lua and "!Runtime.IsVRRecoveringForBlade(Target)" in bridge
for k in ("State_Immortal","State_UnKillable","State_Invulnerable","State_IgnoreAllDamage",
          "State_PartOfCinematic","Character_StayDefeated","FinishingDamageFilterAllows"):
    assert k in mod
queue=runtime.split("bool QueueVRMeleeHit(",1)[1].split("void MeleeTick()",1)[0]
tick=runtime.split("void MeleeTick()",1)[1].split("bool FinishingDamageFilterAllows",1)[0]
assert "MeleeHits[I].Target == Target" in queue and "Pending.RisingClip=Rising" in queue.replace(" ","")
assert "GothicVRRisingHit::Disposition" in tick and tick.count("GothicGAS::ApplyDamageTo(")==1
assert "Now-Hit.Time>6.0f" in mod and "Now-Hit.RisingSeen>0.75f" in mod
assert "if (T.GetHealthAttribute()<=0 || T.IsDefeated()) return 2;" in mod
assert "return T.GetHealthAttribute()>0 ? 1 : 2" in mod
for name in ("RemoveActiveGameplayEffect","SetHealth","ApplyDamageTo"):
    assert name not in mod
assert mod.count("ApplyGameplayEffectSpecToSelf(")==2
assert "Finished && W.Depleted && !T.IsDead() && !T.IsDefeated() && T.GetHealthAttribute()<=0" in mod
assert "A==UGA_Defeated_NPC.GetDefaultObject()" in mod and "A.GetAvatarActorFromActorInfo()!=T" in mod
assert "S.ActiveCount>0" in mod and "A.m_StandUpEffect.Get()!=UGE_StandUp::StaticClass()" in mod
assert "ASC.MakeOutgoingSpec(UGE_StandUp::StaticClass()" in mod
assert "A.m_StandUpEffect=UGE_GothicVRSpentWake::StaticClass()" in mod
consume=mod.split("bool Consume(",1)[1].split("bool Advance(",1)[0]
assert "Spent++" in consume and "A.m_StandUpEffect=UGE_StandUp" not in consume
assert "RisingWake.MarkHit(Character,Before,RisingHPAfter)" in tick
assert "RisingWake.LeaveRuntime(" in runtime and "Owner.Ledger.Paid=Paid;Paid.Empty()" in mod
print("Rising KO exit: single regular GAS call, bounded wait, finisher separation and stock protection gates passed")
