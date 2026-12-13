"""Invariants for ownership, persistence and precise Build106 station selection."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
scripts = root / 'native/GothicVRBridge/Script'
extras = (scripts / 'GothicVRExtraStations.as').read_text(encoding='utf-8-sig')
portable = (scripts / 'GothicVRPortablePipe.as').read_text(encoding='utf-8-sig')
assert 'class UItMi_VRPan : UItemDefinition' in extras
assert 'class UItMi_VREasel : UItemDefinition' in extras
assert extras.count('SM_Easle.SM_Easle') == 3
assert 'class AVRBridgeSketchStand : AVRPlacedEasel' in extras
assert 'IsBeingUsed()' in extras and 'IsUnclaimed()' in extras and 'CanBeClaimedBy(' in extras
assert 'S.ActorToInteractWith!=Pan' in extras and 'ScheduledPan(S.SpotName)' in extras
scheduled = extras.split('bool ScheduledPan(',1)[1].split('bool PanFree(',1)[0]
assert 'IO_OC_CAMPFIRE_PAN_03' in scheduled and 'IO_OC_CAMPFIRE_PAN_05' not in scheduled
hide = extras.split('void HideOriginal(',1)[1].split('void RestoreEasels',1)[0]
assert 'HideBoneByName(n"pan"' in hide and 'Skillet.SetVisibility(false)' not in hide
assert 'GothicVRPortablePipe::RemovePlaced(Store,Id,Pan)' in extras
assert 'GothicVRPaintings::Harvest(Hero,CanvasKey(Target))' in extras
assert 'Store.Data.CollectedEasels.Contains(Id)' in extras
assert 'class UVREaselWorld : UScriptWorldSubsystem' in extras
assert 'if (Store.HasEaselPatch==0) return;' in extras
assert 'SM_CuttingBoard_04.SM_CuttingBoard_04' in extras
assert 'Cast<AVRPlacedEasel>(Hit.GetActor())' in extras and 'Verification.GetActor()==Candidate' in extras
assert 'FVector(0,9.7,125.6)' in extras
assert 'Hero=Cast<AGothicCharacter>(Gameplay::GetPlayerCharacter(0))' in extras
assert 'UPROPERTY(SaveGame) TArray<int> CollectedEasels' in portable
assert 'GetVRPipeFocus' not in extras
print("Portable station definitions, scheduled NPC reservations, per-pan bone, isolation and save semantics passed")
