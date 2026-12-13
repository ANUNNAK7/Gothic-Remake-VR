"""Portable 377 bridge identity and geometry contracts; runtime round-trip in .qa/easel377."""
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
props = (root / "GothicVRExtraStations.as").read_text(encoding="utf-8-sig")
store = (root / "GothicVRPortablePipe.as").read_text(encoding="utf-8-sig")
assert props.count("GothicVRBambooModel::Build(") == 3
assert props.count('AddPiece(Root,Blocking,"/Game/') == 10
assert 'SetRelativeTransform(FTransform(Orientation,Position-' in props
assert 'Stand.GetActorBounds(true,Center,Extent)' in props
assert 'Row.Location.Z+7.425f-(Center.Z-Extent.Z)' in props
assert 'if (IsValid(Cast<AVRBridgeSketchStand>(Target))) Type=UItMi_VRBridgeEasel::StaticClass()' in props
assert 'UPROPERTY(SaveGame) bool BridgeEasel' in store
assert store.count('GothicVRExtraStations::SpawnPlaced(Row)') == 2
assert 'Store.Data.CollectedEasels.Num()==1 && Store.Data.CollectedEasels[0]==-3' in store
assert 'if (Placement>=0 && Held==0) Store.Data.Placed[Placement].BridgeEasel=true;' in store
assert 'if (Placement<0 && Held==1)' in store
assert 'if (Placement>=0) {Store.Data.EaselVariantsKnown=true;return;}' in store
assert 'if (Container==EInventoryTypes::QuickItems)' in store
assert 'Bag.Multicast_MoveItemTo(NewId,EInventoryTypes::MainContainer,Id,Container,false)' in store
print("377 variant selection, unambiguous legacy recovery, quickslot and relative geometry passed")
