"""Scoped crossbow notify timing and stock-release regression."""
import math
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
native = (root / "native/GothicVRBridge/Script/GothicVRCrossbow.as").read_text(encoding="utf-8")
lua = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
advance = native.split("void AdvanceMontage(", 1)[1].split("void Close(", 1)[0]
tick = native.split("void Tick(AGothicCharacter", 1)[1].split("auto Bolt = Current.Bolt;", 1)[0]

assert advance.index("Phase == 0 && !IsValid(FastMontage)") < advance.index("Hero.GetCurrentMontage()")
assert "FastSerial == Serial" in advance and "Montage_GetPosition(Montage) > 0.15f" in advance
assert "Montage_GetPlayRate(Montage) - OriginalRate" in advance
assert 'Clip.Contains("_Aim_Shoot_") || Clip.Contains("_QuickShoot_Shoot_")' in advance
assert "if (!Reload && !Shoot) return;" in advance and "if (!IsValid(Anim) || !Anim.Montage_IsPlaying(Montage)) return;" in advance
assert "Anim.Montage_SetPlayRate(Montage, FastRate)" in advance
assert "ShootClipMs = -1;" in native and "shoot_clip_ms=result.ShootClipMs" in lua
assert "Phase == 2 && ShootClipMs < 0" in advance
assert tick.index("IssuedSerial = Serial;") < tick.index("Component.OnReleaseBowStringOrCrossbow();")
assert tick.count("Component.OnQuickReleaseBowString();") == tick.count("Component.OnReleaseBowStringOrCrossbow();") == 1
dispatch = tick.split("Phase = 2; Deadline", 1)[1].split("if (Phase == 2 && Equipped", 1)[0]
assert re.search(r"if \(Component.IsAiming\(\)\) Component.OnReleaseBowStringOrCrossbow\(\);\s+"
                 r"else if \(StateAtTrigger == int\(EArcheryState::BowInHandNotchedRelaxed\) && Arrow == NockedAtTrigger && Now - PressedAt <= 0.12f &&\s+"
                 r"\(Parent == Hero \|\| Parent == Visual\) && !Component.IsWaitingToFinishRelease\(\)\)", dispatch)
assert re.search(r"UsedReadyQuickState = true;\s+Component.ChangeState\(EArcheryState::QuickReleaseBowString\);\s+"
                 r"\}\s+else Component.OnQuickReleaseBowString\(\);", dispatch)
assert tick.count("Component.ChangeState(EArcheryState::QuickReleaseBowString)") == 1
assert 'if (Phase == 3) { Close("primed"); return; }' in tick.split("Phase = 2; Deadline", 1)[0]
assert "ready_quick_state=result.UsedReadyQuickState==true" in lua
assert tick.index("else Component.OnQuickReleaseBowString();") < tick.index("if (Phase == 2 && Equipped(Hero)) AdvanceMontage(Hero, Now);")
assert all(x not in advance for x in ("ChangeState(", "OnQuickRelease", "Spawn", "ApplyDamage", "Montage_SetPosition", "Montage_Jump"))

# Synthetic notify crossing, not a prediction for Gothic. For the immediate
# branch, advance all animation intervals in order, including the first frame.
m = re.search(r"float ShootRate = Phase == 2 \? ([0-9.]+)f : ([0-9.]+)f;", advance)
new_rate, old_rate = map(float, m.groups())
assert new_rate == 7 and old_rate == 5 and "Reload ? 8.0f : ShootRate" in advance
for fps in (24, 45, 90):
    frame = 1 / fps
    for notify in (0.015, 0.05, 0.12, 0.32, 0.80):
        old_last_frame = 1 + math.ceil(max(0, notify-frame)/(old_rate*frame))
        new_last_frame = math.ceil(notify/(new_rate*frame))
        assert new_last_frame <= old_last_frame
        crossings = [i for i in range(1, new_last_frame+1)
                     if (i-1)*new_rate*frame < notify <= i*new_rate*frame]
        assert len(crossings) == 1
print("PASS: same-tick shoot clip, authored notifies preserved, reload rate unchanged, bounded same-asset restart")
