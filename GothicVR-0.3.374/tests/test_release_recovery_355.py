"""Verify ownership across a stock death and the lifetime of a released KO hold."""
from pathlib import Path

runtime = (Path(__file__).resolve().parents[1] /
           "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
refresh = runtime.split("void RefreshDownedRecovery(", 1)[1].split("void DownedRecoveryTick(", 1)[0]
assert refresh.index("if (!ActiveGrip && !ConfirmedImpact) return;") < refresh.index("DownedRecovery.Add(Hold)")
assert "Held[H]==Target && GripModes[H]==2" in refresh
release = runtime.split("void StrongBodyTick(", 1)[1].split("for (int I = FaceLaunches", 1)[0]
assert "Held[1-I]!=T && !T.IsDead() && T.IsDefeated()" in release
assert "Math::Min(DownedRecovery[J].Until,Now+5.0f)" in release
assert "RemoveActiveGameplayEffect" not in release
end = runtime.split("void EndDowned(", 1)[1].split("RegisterBodyGetup(P)", 1)[0]
assert end.index("if (Died && H<2 && Ready()") < end.index("ReleaseHand(H)")
assert "Hands[H].Grip && Hands[H].Target==P.Target" in end
detach = runtime.split("void DetachBladePart(", 1)[1].split("void FinishWitnessTick(", 1)[0]
assert detach.index("PhysicalGripAnchor(") < detach.index("Loose.InitializeCut")
assert detach.index("LooseParts.RegisterPiece(Loose)") < detach.index("LooseParts.TransferPiece(")
assert detach.index("ReleaseHand(I)") < detach.index("LooseParts.TransferPiece(")
assert "if (!Transferred &&" in detach
print("PASS: confirmed grip can retain death, transfer removed branch, finite owned hold on release")
