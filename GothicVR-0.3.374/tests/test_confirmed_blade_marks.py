from pathlib import Path

scripts = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
runtime = (scripts / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
blade_tick = runtime.split("void BladeMarkTick()", 1)[1].split("UFUNCTION", 1)[0]
assert "R.AlreadyCorpse && IsValid(R.Target) && R.Target.IsDead()" in blade_tick
assert "R.AlreadyCorpse=T.IsDead()" in runtime
assert "Pending.Mark=TakeBladeMark(Target,Weapon)" in runtime
assert "R.Time!=GetGameTimeSinceCreation()" in runtime
damage = runtime.split("void MeleeTick()", 1)[1].split("ApplyConfirmedBladeMark(Hit.Mark);", 1)[0]
assert damage.rindex("GothicGAS::ApplyDamageTo") < damage.rindex("Character.GetHealthAttribute()<Before")
death = runtime.split("auto P = PendingDeathReports[I]", 1)[1].split("ApplyConfirmedBladeMark(P.Mark);", 1)[0]
assert "bool Dead = Valid && P.Target.IsDead()" in death and "if (Dead)" in death
assert runtime.count("GothicVRBladeMarks::Apply(") == 1
print("PASS: live damage receipts, stock death, corpse state at contact and one cosmetic emission path")
