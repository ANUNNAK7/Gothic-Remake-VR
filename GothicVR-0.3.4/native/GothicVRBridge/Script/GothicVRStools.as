// The numeric item suffix pins the model even when several stools are in the bag.
// The soft visual is resolved only on demand. No additional world tick or sensor.
class UItMi_VRStool1 : UItemDefinition
{
    default m_UniqueName=n"ItMi_VRStool1";
    default m_Name="Stool";
    default m_Icon="/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Smith_Ironwood.T_ItemIcon_ItMi_Smith_Ironwood";
    default m_MaxStack=1;
    default m_CanBeSpawned=true;
    default m_Weight=2.0f;
    default SetItemType(GameplayTag::Item_Junk);
    default AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
    default m_ItemVisual=n"Class'/Script/Angelscript.VRStoolVisual1'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedStool1'";
}
class AVRStoolVisual1 : AItemVisual
{
    UPROPERTY(DefaultComponent) UStaticMeshComponent Model;
    int Variant=1;
    UFUNCTION(BlueprintOverride) void BeginPlay() { GothicVRStools::Preview(Model,Variant); }
}
class AVRPackedStool1 : AItemVisualWorld
{
    default m_WorldItemDefinition=UItMi_VRStool1::StaticClass();
    UPROPERTY(DefaultComponent) UStaticMeshComponent Model;
    int Variant=1;
    UFUNCTION(BlueprintOverride) void BeginPlay() { GothicVRStools::Preview(Model,Variant); }
}
class UItMi_VRStool2 : UItMi_VRStool1
{
    default m_UniqueName=n"ItMi_VRStool2";
    default m_ItemVisual=n"Class'/Script/Angelscript.VRStoolVisual2'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedStool2'";
}
class AVRStoolVisual2 : AVRStoolVisual1
{
    default Variant=2;
}
class AVRPackedStool2 : AVRPackedStool1
{
    default m_WorldItemDefinition=UItMi_VRStool2::StaticClass();
    default Variant=2;
}
class UItMi_VRStool3 : UItMi_VRStool1
{
    default m_UniqueName=n"ItMi_VRStool3";
    default m_ItemVisual=n"Class'/Script/Angelscript.VRStoolVisual3'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedStool3'";
}
class AVRStoolVisual3 : AVRStoolVisual1
{
    default Variant=3;
}
class AVRPackedStool3 : AVRPackedStool1
{
    default m_WorldItemDefinition=UItMi_VRStool3::StaticClass();
    default Variant=3;
}
class UItMi_VRStool4 : UItMi_VRStool1
{
    default m_UniqueName=n"ItMi_VRStool4";
    default m_ItemVisual=n"Class'/Script/Angelscript.VRStoolVisual4'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedStool4'";
}
class AVRStoolVisual4 : AVRStoolVisual1
{
    default Variant=4;
}
class AVRPackedStool4 : AVRPackedStool1
{
    default m_WorldItemDefinition=UItMi_VRStool4::StaticClass();
    default Variant=4;
}
namespace GothicVRStools
{
    // Values 1..7 of PortablePipe.Mode already belong to other actions.
    bool IsKind(int Kind) { return Kind>=8 && Kind<=11; }

    int Style(FName Name)
    {
        if (Name==n"Interactive_Chair_Stool_C") return 1;
        if (Name==n"Interactive_Chair_Stool2_C") return 2;
        if (Name==n"Interactive_Chair_Stool3_C") return 3;
        if (Name==n"Interactive_Chair_RoundStool_C") return 4;

        return 0;
    }

    FString Path(int Variant)
    {
        if (Variant==1) return "/Game/InteractiveObjects/Chairs/Interactive_Chair_Stool.Interactive_Chair_Stool_C";
        if (Variant==2) return "/Game/InteractiveObjects/Chairs/Interactive_Chair_Stool2.Interactive_Chair_Stool2_C";
        if (Variant==3) return "/Game/InteractiveObjects/Chairs/Interactive_Chair_Stool3.Interactive_Chair_Stool3_C";
        if (Variant==4) return "/Game/InteractiveObjects/Chairs/Interactive_Chair_RoundStool.Interactive_Chair_RoundStool_C";

        return "";
    }

    TSubclassOf<UItemDefinition> Definition(int Variant)
    {
        if (Variant==1) return UItMi_VRStool1::StaticClass();
        if (Variant==2) return UItMi_VRStool2::StaticClass();
        if (Variant==3) return UItMi_VRStool3::StaticClass();
        if (Variant==4) return UItMi_VRStool4::StaticClass();

        return nullptr;
    }
    bool IsDefinition(TSubclassOf<UItemDefinition> Item)
    {
        return Item==UItMi_VRStool1::StaticClass() ||
            Item==UItMi_VRStool2::StaticClass() ||
            Item==UItMi_VRStool3::StaticClass() ||
            Item==UItMi_VRStool4::StaticClass();

    }

    void Localize()
    {
        auto Desc=GothicVRPortablePipe::PortableText("stool.hint",
            "Use a quick slot to set it beside you. Tap A to sit, hold A to pack.",
            "Поставьте рядом из быстрого слота. Нажмите A, чтобы сесть. Удерживайте A, чтобы забрать.",
            "Im Schnellslot aufstellen. A zum Sitzen drücken, zum Einpacken halten.",
            "Postaw ze skrótu. Naciśnij A, by usiąść. Przytrzymaj A, by spakować.",
            "Coloca desde un acceso rápido. Pulsa A para sentarte o mantén A para recoger.");
        UItMi_VRStool1.GetDefaultObject().m_Name=GothicVRPortablePipe::PortableText("stool.plank","Plank stool","Дощатый табурет","Bretthocker","Taboret z desek","Taburete de tablas");
        UItMi_VRStool2.GetDefaultObject().m_Name=GothicVRPortablePipe::PortableText("stool.small","Small wooden stool","Малый деревянный табурет","Kleiner Holzhocker","Mały drewniany taboret","Taburete pequeño de madera");
        UItMi_VRStool3.GetDefaultObject().m_Name=GothicVRPortablePipe::PortableText("stool.simple","Simple stool","Простой табурет","Einfacher Hocker","Prosty taboret","Taburete sencillo");
        UItMi_VRStool4.GetDefaultObject().m_Name=GothicVRPortablePipe::PortableText("stool.round","Round stool","Круглый табурет","Rundhocker","Okrągły taboret","Taburete redondo");
        for (int I=1;I<=4;++I) {
            auto Item=Cast<UItemDefinition>(Definition(I).Get().GetDefaultObject());
            Item.m_Description=Desc;
        }
    }

    // Generated from Build106 InteractionSpots and NPC/story references.
    // Unknown or reserved points fail closed. Only inspect the selected seat.
    bool FreeOrigin(FName Name)
    {
        return Name==n"IO_BC_CHAIR_10" || Name==n"IO_BC_CHAIR_17" || Name==n"IO_FM_CHAIR_1" ||
            Name==n"IO_FM_CHAIR_2" || Name==n"IO_FM_CHAIR_5" || Name==n"IO_FM_CHAIR_7" ||
            Name==n"IO_FM_CHAIR_8" || Name==n"IO_FT_CHAIR_01" || Name==n"IO_NC_CHAIR_01" ||
            Name==n"IO_NC_CHAIR_02" || Name==n"IO_NC_CHAIR_03" || Name==n"IO_NC_CHAIR_06" ||
            Name==n"IO_NC_CHAIR_07" || Name==n"IO_NC_CHAIR_09" || Name==n"IO_NC_CHAIR_19" ||
            Name==n"IO_NC_CHAIR_21" || Name==n"IO_NC_CHAIR_33" || Name==n"IO_NC_CHAIR_51" ||
            Name==n"IO_NC_CHAIR_58" || Name==n"IO_OC_CHAIR_05" || Name==n"IO_OC_CHAIR_06" ||
            Name==n"IO_OC_CHAIR_07" || Name==n"IO_OC_CHAIR_08" || Name==n"IO_OC_CHAIR_09" ||
            Name==n"IO_OC_CHAIR_102" || Name==n"IO_OC_CHAIR_109" || Name==n"IO_OC_CHAIR_110" ||
            Name==n"IO_OC_CHAIR_111" || Name==n"IO_OC_CHAIR_112" || Name==n"IO_OC_CHAIR_113" ||
            Name==n"IO_OC_CHAIR_114" || Name==n"IO_OC_CHAIR_116" || Name==n"IO_OC_CHAIR_117" ||
            Name==n"IO_OC_CHAIR_118" || Name==n"IO_OC_CHAIR_12" || Name==n"IO_OC_CHAIR_120" ||
            Name==n"IO_OC_CHAIR_122" || Name==n"IO_OC_CHAIR_124" || Name==n"IO_OC_CHAIR_125" ||
            Name==n"IO_OC_CHAIR_127" || Name==n"IO_OC_CHAIR_129" || Name==n"IO_OC_CHAIR_130" ||
            Name==n"IO_OC_CHAIR_135" || Name==n"IO_OC_CHAIR_16" || Name==n"IO_OC_CHAIR_17" ||
            Name==n"IO_OC_CHAIR_18" || Name==n"IO_OC_CHAIR_19" || Name==n"IO_OC_CHAIR_20" ||
            Name==n"IO_OC_CHAIR_21" || Name==n"IO_OC_CHAIR_22" || Name==n"IO_OC_CHAIR_23" ||
            Name==n"IO_OC_CHAIR_24" || Name==n"IO_OC_CHAIR_25" || Name==n"IO_OC_CHAIR_27" ||
            Name==n"IO_OC_CHAIR_29" || Name==n"IO_OC_CHAIR_31" || Name==n"IO_OC_CHAIR_34" ||
            Name==n"IO_OC_CHAIR_35" || Name==n"IO_OC_CHAIR_36" || Name==n"IO_OC_CHAIR_37" ||
            Name==n"IO_OC_CHAIR_56" || Name==n"IO_OC_CHAIR_62" || Name==n"IO_OC_CHAIR_63" ||
            Name==n"IO_OC_CHAIR_67" || Name==n"IO_OC_CHAIR_68" || Name==n"IO_OC_CHAIR_69" ||
            Name==n"IO_OC_CHAIR_70" || Name==n"IO_OC_CHAIR_71" || Name==n"IO_OC_CHAIR_72" ||
            Name==n"IO_OC_CHAIR_73" || Name==n"IO_OC_CHAIR_81" || Name==n"IO_OC_CHAIR_82" ||
            Name==n"IO_OC_CHAIR_84" || Name==n"IO_OC_CHAIR_85" || Name==n"IO_OC_CHAIR_87" ||
            Name==n"IO_OM_CHAIR_02" || Name==n"IO_OM_CHAIR_04" || Name==n"IO_SC_CHAIR_11" ||
            Name==n"IO_SC_CHAIR_14" || Name==n"IO_SC_CHAIR_17" || Name==n"IO_SC_CHAIR_26" ||
            Name==n"IO_SC_CHAIR_27" || Name==n"IO_SC_CHAIR_31" || Name==n"IO_SC_CHAIR_7" ||
            Name==n"IO_SC_CHAIR_9" || Name==n"IO_UL_CHAIR_01" || Name==n"Interactive_Chair_RoundStool811859" ||
            Name==n"Interactive_Chair_RoundStool811860" || Name==n"Interactive_Chair_Stool7" || Name==n"Interactive_Chair_Stool8";
    }

    FString MeshPath(int Variant)
    {
        FString Name;
        if (Variant==1) Name="SM_Stool_01_MedievalProps2";
        else if (Variant==2) Name="SM_WoodenStool_01";
        else if (Variant==3) Name="SM_Stool_01";
        else if (Variant==4) Name="SM_RoundStool_01";
        else return "";
        return "/Game/Assets/Environment/General/Furniture/"+Name+"."+Name;
    }

    void Preview(UStaticMeshComponent Model,int Variant)
    {
        auto Asset=Cast<UStaticMesh>(FSoftObjectPath(MeshPath(Variant)).TryLoad());
        if (IsValid(Asset)) Model.SetStaticMesh(Asset);
    }

    bool SmallModel(AInteractiveObjectActor Seat,int Variant)
    {
        TArray<UStaticMeshComponent> Models;
        Seat.GetComponentsByClass(UStaticMeshComponent::StaticClass(),Models);
        for (auto M : Models) {
            if (!IsValid(M) || !IsValid(M.StaticMesh) || M.StaticMesh.GetPathName()!=MeshPath(Variant)) continue;
            FVector Low,High;
            M.GetLocalBounds(Low,High);
            FVector Size=(High-Low)*M.WorldTransform.Scale3D;
            return Size.X>0 && Size.X<=52 && Size.Y>0 && Size.Y<=52 && Size.Z>=28 && Size.Z<=48;
        }
        return false;
    }

    // One rule for the pickup prompt and the commit. The input callback never
    // needs to interpret actor names or query the world.
    FString CheckSeat(UVRPortablePipeStorage Store,AGothicCharacter Player,AInteractiveObjectActor Seat,int Variant,int&out PlacedIndex)
    {
        PlacedIndex=-1;
        if (Seat.Class.GetPathName()!=Path(Variant) || !SmallModel(Seat,Variant) ||
            !IsValid(Player.Inventory) || Seat.ActorLocation.Distance(Player.ActorLocation)>280 ||
            Seat.GetAttachParentActor()!=nullptr) return "not_portable";
        auto Ownership=UOwnershipSubsystem::Get();
        if (!IsValid(Ownership) || !IsValid(Player.CharacterState)) return "ownership_unknown";
        int Flags=int(Ownership.GetOwnershipRelationOfInteractiveObjectInWorld(Player.CharacterState,Seat));
        if ((Flags & (int(EOwnershipRelationFlags::PersonalSpecific) | int(EOwnershipRelationFlags::Other)))!=0)
            return "owned";
        for (int I=0;I<Store.Data.Placed.Num();I++) {
            auto Row=Store.Data.Placed[I];
            AInteractiveObjectActor Existing;
            if (Row.ExtraKind==7+Variant && Store.Actors.Find(Row.Id,Existing) && Existing==Seat) {
                PlacedIndex=I;break;
            }
        }
        bool Allowed=PlacedIndex>=0;
        bool Open=false;
        for (auto Spot : InteractionSpots::FindSpotsInRadius(Seat.ActorLocation,320)) {
            if (Spot.ActorToInteractWith!=Seat) continue;
            if (!Spot.IsUnclaimed()) return "occupied";
            if (!Spot.IsActionPossibleHere(GameplayTag::Action_Interact_Sit_Chair)) continue;
            if (!Allowed && FreeOrigin(Spot.SpotName)) Allowed=true;
            if (Spot.CanBeClaimedBy(Player.CharacterState,GameplayTag::Action_Interact_Sit_Chair)) Open=true;
        }
        if (!Allowed || !Open) return "reserved";
        return "";
    }

    bool Offer(AGothicCharacter Player,AInteractiveObjectActor Seat,int Variant)
    {
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading) return false;
        float Now=Player.GetGameTimeSinceCreation();
        if (Store.PreviewSeat.Get()==Seat && Now<Store.PreviewUntil) return Store.PreviewAllowed;
        int Index;
        Store.PreviewSeat=Seat;
        Store.PreviewAllowed=CheckSeat(Store,Player,Seat,Variant,Index).IsEmpty();
        Store.PreviewUntil=Now+0.35f;
        return Store.PreviewAllowed;
    }

    FString Pack(UVRPortablePipeStorage Store,AGothicCharacter Player,AInteractiveObjectActor Seat,int Variant)
    {
        // A claim may have changed during the hold. Never commit from the cache.
        Store.PreviewUntil=-1;
        int PlacedIndex;
        FString Reason=CheckSeat(Store,Player,Seat,Variant,PlacedIndex);
        if (!Reason.IsEmpty()) return Reason;
        auto Bridge=UGothicVRInventoryBridge.GetDefaultObject();
        auto Item=Definition(Variant);
        int Before=Bridge.CountVRItem(Player,Item);
        Player.Inventory.AddItemOfClass(Item,1);
        if (Bridge.CountVRItem(Player,Item)!=Before+1) return "inventory_declined";
        if (PlacedIndex>=0) {
            GothicVRPortablePipe::RemovePlaced(Store,Store.Data.Placed[PlacedIndex].Id,Seat);
            Store.Data.Placed.RemoveAt(PlacedIndex);
        } else {
            Store.Data.Originals.Add(Seat.GetPathName());
            Seat.GetInteractiveComponent().RemoveForever();
            if (IsValid(Seat)) Seat.DestroyActor();
        }
        return "collected";
    }

    AInteractiveObjectActor Spawn(UVRPortablePipeStorage Store,FVRPipePlacement Row)
    {
        int Variant=Row.ExtraKind-7;
        auto BP=System::LoadClassAsset_Blocking(TSoftClassPtr<UObject>(FSoftObjectPath(Path(Variant))));
        if (!IsValid(BP)) return nullptr;
        auto Seat=Cast<AInteractiveObjectActor>(SpawnActor(BP,Row.Location,Row.Rotation));
        if (!IsValid(Seat)) return nullptr;
        if (!SmallModel(Seat,Variant) || !IsValid(Seat.GetInteractiveComponent())) { Seat.DestroyActor();return nullptr; }
        Seat.m_InheritOwnershipFromArea=false;
        auto Action=GameplayTag::Action_Interact_Sit_Chair;
        for (auto Spot : InteractionSpots::FindSpotsInRadius(Row.Location,180)) {
            if (Spot.ActorToInteractWith==Seat && Spot.IsActionPossibleHere(Action)) {
                Store.Actors.Add(Row.Id,Seat); return Seat;
            }
        }
        FInteractionSpot Added;
        Added.Name=FName(f"VR_Stool_{Row.Id}");
        Added.Location=Seat.ActorTransform.TransformPosition(FVector(45,0,0.096));
        Added.Rotation=Row.Rotation;
        Added.PossibleActions.AddTag(Action);
        Added.EntryDirection=EInteractionSpotEntryDirection::Front;
        Added.bAllowChainingActions=true;
        Added.NumAllowedUsers=1;Added.AreaRadius=40;Added.Priority=1;
        Added.ActorToInteractWith=TSoftObjectPtr<AActor>(Seat);
        auto Handle=UInteractionSubsystem::GetInteractionSpots().AddSpot(Added);
        if (Handle.ActorToInteractWith!=Seat) {Seat.DestroyActor();return nullptr;}
        Store.Actors.Add(Row.Id,Seat);Store.AddedSpots.Add(Row.Id,Handle);
        return Seat;
    }
}
