"""Confirm the target-specific execution bounty is independent of a knockout."""
from pathlib import Path

base = Path(__file__).resolve().parents[1]
src = (base / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
award = src.split("void AwardExecutionBounty(",1)[1].split("void ReportFinishingDeath(",1)[0]
report = src.split("void ReportFinishingDeath(",1)[1].split("void FinishWitnessTick()",1)[0]
delivery = src.split("void FinishWitnessTick()",1)[1].split("UPhysicsHandleComponent Handle",1)[0]
assert delivery.index("PendingDeathReports.RemoveAt(I)") < delivery.index("if (Dead)") < delivery.index("ReportFinishingDeath(")
assert report.index("AwardExecutionBounty(") < report.index("!Victim.IsHuman()")
assert "Killer != Hero" in award and "!Victim.IsDead()" in award
assert "GetXPExecutedBountyAttribute()" in award and "if (Amount <= 0)" in award
assert award.index("HasGameplayTag(GameplayTag::State_ExecutedBountyGranted)") < award.index("VictimASC.AddTag(")
assert award.index("VictimASC.AddTag(") < award.index("Killer.CharacterState.GiveExperience(Amount)")
assert "XPKillOrDefeatBounty" not in award and "KillBountyGranted" not in award
assert "execution_xp_status=" in (base / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
print("PASS: confirmed death, separate execution bounty, native prior-claim guard, one stock XP grant")
