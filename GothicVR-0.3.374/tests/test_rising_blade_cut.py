"""All takedowns share the same exclusion during recovery, including immediate requests."""
from pathlib import Path

mod = Path(__file__).resolve().parents[1]
src = mod / "native/GothicVRBridge/Script"
runtime = (src / "GothicVRRuntime.as").read_text(encoding="utf-8")
lua = (mod / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
assert "TryVRRisingCut" not in runtime + lua and "Request.RisingCut" not in runtime
valid = runtime.split("bool Finishable(",1)[1].split("int QueueFinisher(",1)[0]
queue = runtime.split("int QueueFinisher(",1)[1].split("void FinishTick(",1)[0]
tick = runtime.split("void FinishTick(",1)[1].split("void ReportFinishingDeath(",1)[0]
assert "!IsVRRecoveringForBlade(Target)" in valid
assert "if (IsVRRecoveringForBlade(Target)) return 0;" in queue
assert tick.index("!Finishable(P.Target)") < tick.index("TargetASC.AddTag")
assert "const int FinalHit = 7;" in runtime and "QueueFinisher(Hero, Target, true)" in runtime
assert "return runtime:QueueVRMeleeHit(pawn,actor,hit,tag," in lua
print("PASS: recovery excludes immediate and delayed executions; ordinary GAS path retained")
