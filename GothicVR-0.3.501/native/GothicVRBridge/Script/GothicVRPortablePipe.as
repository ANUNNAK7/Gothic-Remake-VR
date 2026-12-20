// Packed inventory item and the stock interactive station have separate lifetimes.
class UItMi_VRWaterPipe : UItemDefinition
{
    default m_Name = "WaterPipe";
    default m_UniqueName = n"ItMi_VRWaterPipe";
    default m_Description = "WaterPipe";
    default m_Icon = "/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Stuff_Pipe_01.T_ItemIcon_ItMi_Stuff_Pipe_01";
    default m_ItemVisual = n"Class'/Script/Angelscript.VRWaterPipeVisual'";
    default m_ItemVisualWorld = n"Class'/Script/Angelscript.VRWaterPipeWorldItem'";
    default m_MaxStack = 1;
    default m_Value = 10;
    default m_Weight = 2.0f;
    default m_CanBeSpawned = true;
    default SetItemType(GameplayTag::Item_Junk);
    default AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
}

class UItMi_VRBedroll : UItemDefinition
{
    default m_Name = "Bed";
    default m_UniqueName = n"ItMi_VRBedroll";
    default m_Description = "Bed";
    default m_Icon = "/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Smith_Leatherstraps.T_ItemIcon_ItMi_Smith_Leatherstraps";
    default m_ItemVisual = n"Class'/Script/Angelscript.VRBedrollVisual'";
    default m_ItemVisualWorld = n"Class'/Script/Angelscript.VRBedrollWorldItem'";
    default m_MaxStack=1;
    default m_Weight=2.0f;
    default m_Value=10;
    default m_CanBeSpawned=true;
    default SetItemType(GameplayTag::Item_Junk);
    default AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
}
class AVRBedrollVisual : AItemVisual
{
    UPROPERTY(DefaultComponent) UStaticMeshComponent RollMesh;
    default RollMesh.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/General/Furniture/SM_BedrollClosed_01.SM_BedrollClosed_01").TryLoad());
}
class AVRBedrollWorldItem : AItemVisualWorld
{
    default m_WorldItemDefinition=UItMi_VRBedroll::StaticClass();
    UPROPERTY(DefaultComponent) UStaticMeshComponent RollMesh;
    default RollMesh.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/General/Furniture/SM_BedrollClosed_01.SM_BedrollClosed_01").TryLoad());
}
// Build106 resolves definition defaults through AlkimiaLocalization at startup.
// The modded item has no entry in that stock table. Set its actual FText before a row is built.
class UVRBedrollText : UScriptWorldSubsystem
{
    UFUNCTION(BlueprintOverride) void OnWorldBeginPlay() { GothicVRPortablePipe::SetBedrollText(); }
}
class AVRWaterPipeVisual : AItemVisual
{
    UPROPERTY(DefaultComponent) USkeletalMeshComponent PipeMesh;
    default PipeMesh.SkeletalMesh = Cast<USkeletalMesh>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Swamp_Camp/General/SK_waterpipe.SK_waterpipe").TryLoad());
}

class AVRWaterPipeWorldItem : AItemVisualWorld
{
    default m_WorldItemDefinition = UItMi_VRWaterPipe::StaticClass();
    UPROPERTY(DefaultComponent) USkeletalMeshComponent PipeMesh;
    default PipeMesh.SkeletalMesh = Cast<USkeletalMesh>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Swamp_Camp/General/SK_waterpipe.SK_waterpipe").TryLoad());
}

struct FVRBedrollShape
{
    UPROPERTY(SaveGame) FString MeshPath;
    UPROPERTY(SaveGame) FTransform MeshOffset;
    UPROPERTY(SaveGame) FVector SeatOffset;
    UPROPERTY(SaveGame) float SeatYaw=0;
}

struct FVRPipePlacement
{
    UPROPERTY(SaveGame) FVector Location;
    UPROPERTY(SaveGame) FRotator Rotation;
    UPROPERTY(SaveGame) FName Map;
    UPROPERTY(SaveGame) int Id;
    UPROPERTY(SaveGame) FVRBedrollShape Bedroll;
    UPROPERTY(SaveGame) int ExtraKind;
    UPROPERTY(SaveGame) bool BridgeEasel;
    UPROPERTY(SaveGame) FVector PanSeat;
    UPROPERTY(SaveGame) float PanYaw;
}

struct FVRPipeArchive
{
    UPROPERTY(SaveGame) int NextId=1;
    UPROPERTY(SaveGame) bool EaselVariantsKnown;
    UPROPERTY(SaveGame) TArray<FVRPipePlacement> Placed;
    UPROPERTY(SaveGame) TArray<FString> Originals;
    UPROPERTY(SaveGame) TArray<FString> CollectedExtras;
    UPROPERTY(SaveGame) TArray<int> CollectedEasels;
    UPROPERTY(SaveGame) FVector PanSeat;
    UPROPERTY(SaveGame) float PanYaw;
    UPROPERTY(SaveGame) bool HasPanSeat;
    UPROPERTY(SaveGame) FVector SeatOffset;
    UPROPERTY(SaveGame) float SeatYaw=0;
    UPROPERTY(SaveGame) bool HasSeat=false;
    UPROPERTY(SaveGame) TArray<FVRBedrollShape> PackedBedrolls;
}

class UVRPortablePipeStorage : UPersistentDataBaseSubsystem
{
    UPROPERTY() FVRPipeArchive Data;
    UPROPERTY() TMap<int,AInteractiveObjectActor> Actors;
    UPROPERTY() TMap<int,AVRPlacedEasel> Easels;
    UPROPERTY() TMap<FString,USceneComponent> Anchors;
    int HasEaselPatch=-1;
    UPROPERTY() TMap<int,FInteractionSpotHandle> AddedSpots;
    // Transient preview of one focused seat. Never retain a streamed actor.
    TWeakObjectPtr<AInteractiveObjectActor> PreviewSeat;
    float PreviewUntil=-1;
    bool PreviewAllowed=false;
    bool Loading=false;
    int Generation=1;
    UFUNCTION(BlueprintOverride) void OnPreSaveMessage(UGothicPersistentDataGame Slot)
    {
        if (IsValid(Slot) && !Loading) Slot.AddGenericData("GothicVR.PortablePipe.v1",FInstancedStruct::Make(Data));
    }
    void Clear()
    {
        PreviewUntil=-1;
        for (auto Pair : Actors) {
            if (!IsValid(Pair.Value)) continue;
            FInteractionSpotHandle Spot;
            if (AddedSpots.Find(Pair.Key,Spot)) UInteractionSubsystem::GetInteractionSpots().RemoveSpot(Spot);
            Pair.Value.DestroyActor();
        }
        for (auto Pair : Easels) { if (IsValid(Pair.Value)) Pair.Value.DestroyActor(); }
        for (auto Path : Data.CollectedExtras) {GothicVRExtraStations::RestoreOriginalPan(Path);}
        for (auto Pair : Anchors) {if (IsValid(Pair.Value)) {Pair.Value.SetVisibility(false,true);Pair.Value.DestroyComponent(Pair.Value.Owner);}}
        Anchors.Empty();
        Easels.Empty(); Actors.Empty(); AddedSpots.Empty();
        FVRPipeArchive Empty; Data=Empty; Generation++;
    }
    UFUNCTION(BlueprintOverride) void OnPreLoadMessage() { Clear(); Loading=true; }
    UFUNCTION(BlueprintOverride) void OnPostLoadMessage(UGothicPersistentDataGame Slot)
    {
        Clear(); FInstancedStruct Value;
        if (IsValid(Slot) && Slot.GetGenericData("GothicVR.PortablePipe.v1",Value)) Value.Get(Data);
        Loading=false;
        for (auto Path : Data.CollectedExtras) {
            auto Pan=Cast<AActor>(FSoftObjectPath(Path).ResolveObject());
            if (IsValid(Pan)) GothicVRExtraStations::HideOriginal(Pan);
        }
    }
    UFUNCTION(BlueprintOverride) void OnCleanMessage() { Clear(); Loading=false; }
}

struct FVRPortablePipeState
{
    UPROPERTY() AGothicCharacter Player;
    UPROPERTY() AActor Station;
    FVector Point;
    FString TargetKey;
    int Mode=0;
    int Slot=-1;
    int Generation=0;
    UPROPERTY() int Serial=0;
    UPROPERTY() FString Result;
    float NextRestore=0;
}

namespace GothicVRPortablePipe
{
    FText PortableText(FString Key,FString English,FString Russian,FString German,FString Polish,FString Spanish)
    {
        FPolyglotTextData Entry;
        Entry.NativeCulture="en";
        Entry.Namespace="GothicVR.PortableItems";
        Entry.Key=Key;Entry.NativeString=English;
        Entry.LocalizedStrings.Add("ru",Russian);Entry.LocalizedStrings.Add("de",German);
        Entry.LocalizedStrings.Add("pl",Polish);Entry.LocalizedStrings.Add("es",Spanish);
        return Text::PolyglotDataToText(Entry);
    }

    void SetBedrollText()
    {
        GothicVRExtraStations::Localize();
        GothicVRStools::Localize();
        auto Bed=UItMi_VRBedroll.GetDefaultObject();
        Bed.m_Name=PortableText("bedroll.name","Sleeping bag","Спальный мешок","Schlafsack","Śpiwór","Saco de dormir");
        Bed.m_Description=PortableText("bedroll.description",
            "Select the sleeping bag in a quick slot to spread it on the ground.",
            "Выберите мешок в быстром слоте, чтобы расстелить его на земле.",
            "Wähle den Schlafsack in einem Schnellslot, um ihn auf dem Boden auszubreiten.",
            "Wybierz śpiwór w polu szybkiego dostępu, aby rozłożyć go na ziemi.",
            "Selecciona el saco de dormir en una ranura de acceso rápido para extenderlo en el suelo.");
        auto Pipe=UItMi_VRWaterPipe.GetDefaultObject();
        // Build106 populates "waterpipe" in its string table in the current
        // language. Keep those stock spellings in a culture-aware display
        // string so an already created inventory row can switch languages.
        FPolyglotTextData Name;
        Name.NativeCulture="en";Name.Namespace="GothicVR.PortableItems";Name.Key="waterpipe.name";
        Name.NativeString="Waterpipe";
        Name.LocalizedStrings.Add("ru","Кальян");Name.LocalizedStrings.Add("de","Wasserpfeife");
        Name.LocalizedStrings.Add("pl","Fajka wodna");Name.LocalizedStrings.Add("es","Pipa de agua");
        Name.LocalizedStrings.Add("pt-BR","Narguilé");Name.LocalizedStrings.Add("fr","Pipe à eau");
        Name.LocalizedStrings.Add("it","Narghilè");Name.LocalizedStrings.Add("ja","ウォーターパイプ");
        Name.LocalizedStrings.Add("zh-Hans","水管");
        Pipe.m_Name=Text::PolyglotDataToText(Name);
        Pipe.m_Description=PortableText("waterpipe.description",
            "Select the waterpipe in a quick slot to set it on the ground.",
            "Выберите кальян в быстром слоте, чтобы поставить его на землю.",
            "Wähle die Wasserpfeife in einem Schnellslot, um sie auf den Boden zu stellen.",
            "Wybierz fajkę wodną w polu szybkiego dostępu, aby postawić ją na ziemi.",
            "Selecciona la pipa de agua en una ranura de acceso rápido para colocarla en el suelo.");
    }

    bool BedrollPath(FString Path)
    {
        FString Prefix="/Game/Assets/Environment/General/Furniture/SM_BedrollOpen_";
        return Path==Prefix+"01.SM_BedrollOpen_01" || Path==Prefix+"02.SM_BedrollOpen_02" ||
            Path==Prefix+"03.SM_BedrollOpen_03";
    }

    UStaticMeshComponent BedrollMesh(AInteractiveObjectActor Station)
    {
        if (!IsValid(Station) || Station.Class.GetPathName()!="/Game/InteractiveObjects/Beds/Interactive_Bed.Interactive_Bed_C" ||
            !IsValid(Cast<UIoBedDefault>(Station.GetInteractiveObjectDefinition()))) return nullptr;
        TArray<UStaticMeshComponent> Meshes; Station.GetComponentsByClass(UStaticMeshComponent::StaticClass(),Meshes);
        for (auto Mesh : Meshes) {
            if (IsValid(Mesh) && Mesh.IsVisible() && IsValid(Mesh.StaticMesh) && BedrollPath(Mesh.StaticMesh.GetPathName())) return Mesh;
        }
        return nullptr;
    }

    bool BedrollOwnedByOther(AInteractiveObjectActor Station,AGothicCharacter Player)
    {
        auto Ownership=UOwnershipSubsystem::Get();
        if (!IsValid(Ownership) || !IsValid(Player.CharacterState)) return true;
        int Flags=int(Ownership.GetOwnershipRelationOfInteractiveObjectInWorld(Player.CharacterState,Station));
        return (Flags & int(EOwnershipRelationFlags::Other))!=0 && (Flags & int(EOwnershipRelationFlags::Myself))==0;
    }

    bool Usable(AInteractiveObjectActor Station,AGothicCharacter Player,bool Preview=true)
    {
        if (!IsValid(Station) || !IsValid(Player) || Station.GetWorld()!=Player.GetWorld()) return false;
        int Style=GothicVRStools::Style(Station.Class.Name);
        if (Style!=0) {
            auto Use=Station.GetInteractiveComponent();
            return IsValid(Use) && !Use.GetForceDisableInteraction() && Use.IsUsable() &&
                !Use.IsBeingUsed() && !Use.GetIsBeingUsed() &&
                (!Preview || GothicVRStools::Offer(Player,Station,Style));
        }
        bool Bed=IsValid(BedrollMesh(Station));
        if (Bed && BedrollOwnedByOther(Station,Player)) return false;
        if (!Bed && !IsValid(Cast<UIO_WaterPipe>(Station.GetInteractiveObjectDefinition()))) return false;
        auto Action=Bed ? GameplayTag::Action_Bed_Ground : GameplayTag::Action_Ambient_SmokeWeed_Ground;
        auto Interaction=Station.GetInteractiveComponent();
        if (!IsValid(Interaction) || Interaction.GetForceDisableInteraction() || !Interaction.IsUsable() ||
            Interaction.IsBeingUsed() || Interaction.GetIsBeingUsed()) return false;
        auto Spots=InteractionSpots::FindSpotsInRadius(Station.ActorLocation,320);
        bool CanUse=false;
        for (auto Spot : Spots) {
            if (Spot.ActorToInteractWith!=Station || !Spot.IsActionPossibleHere(Action)) continue;
            if (!Spot.IsUnclaimed()) return false;
            if (Spot.CanBeClaimedBy(Player.CharacterState,Action)) CanUse=true;
        }
        return CanUse;
    }

    AActor Focus(AGothicCharacter Player)
    {
        if (!IsValid(Player) || Player.IsDead() || Player.IsDefeated() || Player.IsInConversation()) return nullptr;
        auto Sensor=UInteractSensor::Get(Player);
        if (!IsValid(Sensor) || !Sensor.CanInteract()) return nullptr;
        auto Station=Cast<AInteractiveObjectActor>(Sensor.GetNearestInteraction());
        return Usable(Station,Player) ? Station : nullptr;
    }

    int EaselItemId(AGothicCharacter Hero,EInventoryTypes Container,TSubclassOf<UItemDefinition> Definition)
    {
        auto Bag=DataModule::GetContainerDataModule(Hero);
        const auto& Rows=Bag.GetItemsInConst(Container);
        for (int I=0;I<Rows.Num();++I) {
            if (Rows[I].m_SlotData.m_ItemDefinition==Definition) return Rows[I].m_Id;
        }
        return -1;
    }
    void MigrateEasel(UVRPortablePipeStorage Store,AGothicCharacter Hero)
    {
        if (Store.Data.EaselVariantsKnown || Store.Loading || !IsValid(Hero.Inventory)) return;
        auto Bag=DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Bag)) return;
        // Only this combination proves which appearance an untyped 376 copy had.
        if (Store.Data.CollectedEasels.Num()==1 && Store.Data.CollectedEasels[0]==-3) {
            int Placement=-1;
            for (int I=0;I<Store.Data.Placed.Num();++I) {
                if (Store.Data.Placed[I].ExtraKind!=5) continue;
                if (Placement>=0) {Store.Data.EaselVariantsKnown=true;return;}
                Placement=I;
            }
            auto Bridge=UGothicVRInventoryBridge.GetDefaultObject();
            auto Old=UItMi_VREasel::StaticClass();
            int Held=Bridge.CountVRItem(Hero,Old);
            if (Placement>=0 && Held==0) Store.Data.Placed[Placement].BridgeEasel=true;
            if (Placement<0 && Held==1) {
                EInventoryTypes Container=EInventoryTypes::MainContainer;
                int Id=EaselItemId(Hero,Container,Old);
                if (Id<0) {
                    Container=EInventoryTypes::QuickItems;
                    Id=EaselItemId(Hero,Container,Old);
                }
                if (Id<0) return;
                auto NewType=UItMi_VRBridgeEasel::StaticClass();
                if (Bridge.CountVRItem(Hero,NewType)!=0) {Store.Data.EaselVariantsKnown=true;return;}
                Hero.Inventory.AddItemOfClass(NewType,1);
                int NewId=EaselItemId(Hero,EInventoryTypes::MainContainer,NewType);
                if (NewId<0) return;
                Bag.Multicast_ConsumeItem(Container,uint(Id),1,false);
                if (Bridge.CountVRItem(Hero,Old)!=0) {
                    Bag.Multicast_ConsumeItem(EInventoryTypes::MainContainer,uint(NewId),1,false);
                    return;
                }
                if (Container==EInventoryTypes::QuickItems)
                    Bag.Multicast_MoveItemTo(NewId,EInventoryTypes::MainContainer,Id,Container,false);
            }
            // The container may still be restoring after OnPostLoad.
            if (Placement<0 && Held==0) return;
        }
        Store.Data.EaselVariantsKnown=true;
    }

    int Quantity(AGothicCharacter Player,int Slot,bool Bed=false,int Kind=0)
    {
        auto Container=DataModule::GetContainerDataModule(Player);
        if (!IsValid(Container) || Slot<0 || Slot>7) return 0;
        for (auto Row : Container.GetItemsInConst(EInventoryTypes::QuickItems)) {
            if (Row.m_Id!=Slot) continue;
            auto Expected=Bed ? UItMi_VRBedroll::StaticClass() : UItMi_VRWaterPipe::StaticClass();
            if (GothicVRStools::IsKind(Kind)) Expected=GothicVRStools::Definition(Kind-7);
            if (Kind==4) Expected=UItMi_VRPan::StaticClass();
            if (Kind==5) {
                Expected=UItMi_VREasel::StaticClass();
                if (Row.m_SlotData.m_ItemDefinition==UItMi_VRBridgeEasel::StaticClass()) Expected=UItMi_VRBridgeEasel::StaticClass();
            }
            if (Row.m_SlotData.m_ItemDefinition==Expected) return Row.m_SlotData.m_ItemCount;
        }
        return 0;
    }

    bool Begin(AGothicVRRuntime VR,AGothicCharacter Player,int Mode)
    {
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(VR) || !VR.Ready() || !IsValid(Player) || Gameplay::GetPlayerCharacter(0)!=Player ||
            Player!=VR.Hero || !IsValid(Store) || Store.Loading || VR.PortablePipe.Mode!=0) return false;
        VR.PortablePipe.Player=Player; VR.PortablePipe.Mode=Mode; VR.PortablePipe.Generation=Store.Generation;
        VR.PortablePipe.Serial++; VR.PortablePipe.Result="queued";
        return true;
    }

    bool Collect(AGothicVRRuntime VR,AGothicCharacter Player,AActor Station)
    {
        if (!IsValid(Station) || Focus(Player)!=Station || !Begin(VR,Player,1)) return false;
        VR.PortablePipe.Station=Station; return true;
    }

    bool Place(AGothicVRRuntime VR,AGothicCharacter Player,int Slot,FVector RequestedPoint)
    {
        if (!IsValid(Player) || Quantity(Player,Slot)!=1 || !Begin(VR,Player,2)) return false;
        VR.PortablePipe.Slot=Slot; VR.PortablePipe.Point=RequestedPoint; return true;
    }

    void Suspend(AGothicVRRuntime VR)
    {
        VR.PortablePipe.Mode=0; VR.PortablePipe.Player=nullptr; VR.PortablePipe.Station=nullptr;
        VR.PortablePipe.NextRestore=0;
    }

    bool PlaceBedroll(AGothicVRRuntime VR,AGothicCharacter Player,int Slot,FVector RequestedPoint)
    {
        if (!IsValid(Player) || Quantity(Player,Slot,true)!=1 || !Begin(VR,Player,3)) return false;
        VR.PortablePipe.Slot=Slot; VR.PortablePipe.Point=RequestedPoint; return true;
    }

    bool PlaceExtra(AGothicVRRuntime VR,AGothicCharacter Player,int Slot,FVector RequestedPoint,int Kind)
    {
        if ((Kind!=4 && Kind!=5 && !GothicVRStools::IsKind(Kind)) || !IsValid(Player) || Quantity(Player,Slot,false,Kind)!=1 || !Begin(VR,Player,Kind)) return false;
        VR.PortablePipe.Slot=Slot; VR.PortablePipe.Point=RequestedPoint; return true;
    }

    AInteractiveObjectActor SpawnStation(UVRPortablePipeStorage Store,FVRPipePlacement Row)
    {
        if (GothicVRStools::IsKind(Row.ExtraKind)) return GothicVRStools::Spawn(Store,Row);
        bool Bed=!Row.Bedroll.MeshPath.IsEmpty();
        if (Bed && !BedrollPath(Row.Bedroll.MeshPath)) return nullptr;
        FString Path=Bed ? "/Game/InteractiveObjects/Beds/Interactive_Bed.Interactive_Bed_C" :
            "/Game/InteractiveObjects/Interactive_WaterPipe.Interactive_WaterPipe_C";
        if (Row.ExtraKind==4) Path="/Game/InteractiveObjects/Food/Interactive_Pan.Interactive_Pan_C";
        auto BP=System::LoadClassAsset_Blocking(TSoftClassPtr<UObject>(FSoftObjectPath(Path)));
        if (!IsValid(BP)) return nullptr;
        auto Station=Cast<AInteractiveObjectActor>(SpawnActor(BP,Row.Location,Row.Rotation));
        if (!IsValid(Station)) return nullptr;
        if (Row.ExtraKind==4 && !GothicVRExtraStations::LightPlacedPan(Station)) {
            Station.DestroyActor();return nullptr;
        }
        if (Bed) {
            auto Model=Cast<UStaticMesh>(FSoftObjectPath(Row.Bedroll.MeshPath).TryLoad());
            auto Mesh=BedrollMesh(Station);
            if (!IsValid(Model) || !IsValid(Mesh)) {Station.DestroyActor();return nullptr;}
            Station.m_InheritOwnershipFromArea=false;
            Mesh.SetMobility(EComponentMobility::Movable);
            Mesh.SetStaticMesh(Model);
            Mesh.SetWorldTransform(Row.Bedroll.MeshOffset * Station.ActorTransform);
        }
        auto Action=Bed ? GameplayTag::Action_Bed_Ground : GameplayTag::Action_Ambient_SmokeWeed_Ground;
        if (Row.ExtraKind==4) {Action=GameplayTag::Action_Crafting_Cook_Pan;Station.m_InheritOwnershipFromArea=false;}
        auto ExistingSpots=InteractionSpots::FindSpotsInRadius(Row.Location,320);
        for (auto Spot : ExistingSpots) {
            if (Spot.ActorToInteractWith==Station && Spot.IsActionPossibleHere(Action)) {
                Store.Actors.Add(Row.Id,Station); return Station;
            }
        }
        if (!Bed && Row.ExtraKind!=4 && !Store.Data.HasSeat) { Station.DestroyActor(); return nullptr; }
        FInteractionSpot NewSpot;
        NewSpot.Name=Bed ? FName(f"VR_Bedroll_{Row.Id}") : FName(f"VR_WaterPipe_{Row.Id}");
        NewSpot.Location=Station.ActorTransform.TransformPosition(Bed ? Row.Bedroll.SeatOffset : Store.Data.SeatOffset);
        NewSpot.Rotation=FRotator(0,Row.Rotation.Yaw+(Bed ? Row.Bedroll.SeatYaw : Store.Data.SeatYaw),0);
        if (Row.ExtraKind==4) {
            NewSpot.Name=FName(f"VR_CookingPan_{Row.Id}");
            NewSpot.Location=Station.ActorTransform.TransformPosition(Row.PanSeat);
            NewSpot.Rotation=FRotator(0,Row.Rotation.Yaw+Row.PanYaw,0);
        }
        NewSpot.PossibleActions.AddTag(Action);
        if (Bed) { NewSpot.PossibleActions.AddTag(GameplayTag::Action_Ambient_Sleep);NewSpot.EntryDirection=EInteractionSpotEntryDirection::Left; }
        NewSpot.bAllowChainingActions=true; NewSpot.NumAllowedUsers=1; NewSpot.AreaRadius=40; NewSpot.Priority=1;
        NewSpot.ActorToInteractWith=TSoftObjectPtr<AActor>(Station);
        auto Manager=UInteractionSubsystem::GetInteractionSpots();
        auto Handle=Manager.AddSpot(NewSpot);
        if (Handle.ActorToInteractWith!=Station) { Station.DestroyActor(); return nullptr; }
        Store.Actors.Add(Row.Id,Station); Store.AddedSpots.Add(Row.Id,Handle); return Station;
    }

    void RemovePlaced(UVRPortablePipeStorage Store,int Id,AInteractiveObjectActor Station)
    {
        FInteractionSpotHandle Spot;
        if (Store.AddedSpots.Find(Id,Spot)) UInteractionSubsystem::GetInteractionSpots().RemoveSpot(Spot);
        Store.AddedSpots.Remove(Id); Store.Actors.Remove(Id);
        Station.DestroyActor();
    }

    FString Pack(UVRPortablePipeStorage Store,AGothicCharacter Player,AInteractiveObjectActor Station)
    {
        if (!Usable(Station,Player,false) || Store.Data.Originals.Contains(Station.GetPathName())) return "unavailable";
        int Style=GothicVRStools::Style(Station.Class.Name);
        if (Style!=0) return GothicVRStools::Pack(Store,Player,Station,Style);
        auto Bridge=UGothicVRInventoryBridge.GetDefaultObject();
        auto Mesh=BedrollMesh(Station);bool Bed=IsValid(Mesh);
        auto Type=Bed ? UItMi_VRBedroll::StaticClass() : UItMi_VRWaterPipe::StaticClass();
        int Count=Bridge.CountVRItem(Player,Type);
        Player.Inventory.AddItemOfClass(Type,1);
        if (Bridge.CountVRItem(Player,Type)!=Count+1) return "inventory_declined";
        for (int I=0; I<Store.Data.Placed.Num(); ++I) {
            auto Row=Store.Data.Placed[I]; AInteractiveObjectActor Placed;
            if (Store.Actors.Find(Row.Id,Placed) && Placed==Station) {
                if (Bed) Store.Data.PackedBedrolls.Add(Row.Bedroll);
                RemovePlaced(Store,Row.Id,Station); Store.Data.Placed.RemoveAt(I); return "collected";
            }
        }
        auto Seats=InteractionSpots::FindSpotsInRadius(Station.ActorLocation,320);
        for (auto Spot : Seats) {
            if (Bed && Spot.ActorToInteractWith==Station && Spot.IsActionPossibleHere(GameplayTag::Action_Bed_Ground)) {
                FVRBedrollShape Shape;
                Shape.MeshPath=Mesh.StaticMesh.GetPathName();
                Shape.MeshOffset=Mesh.GetWorldTransform().GetRelativeTransform(Station.ActorTransform);
                Shape.SeatOffset=Station.ActorTransform.InverseTransformPosition(Spot.Location);
                Shape.SeatYaw=Spot.GetForwardDirection().Rotation().Yaw-Station.ActorRotation.Yaw;
                Store.Data.PackedBedrolls.Add(Shape); break;
            }
            if (!Bed && Spot.ActorToInteractWith==Station && Spot.IsActionPossibleHere(GameplayTag::Action_Ambient_SmokeWeed_Ground)) {
                Store.Data.SeatOffset=Station.ActorTransform.InverseTransformPosition(Spot.Location);
                Store.Data.SeatYaw=Spot.GetForwardDirection().Rotation().Yaw-Station.ActorRotation.Yaw; Store.Data.HasSeat=true; break;
            }
        }
        Store.Data.Originals.Add(Station.GetPathName());
        Station.GetInteractiveComponent().RemoveForever();
        if (IsValid(Station)) Station.DestroyActor();
        return "collected";
    }

    FString Deploy(UVRPortablePipeStorage Store,AGothicCharacter Player,int Slot,FVector Point,bool Bed=false,int Kind=0)
    {
        if (Quantity(Player,Slot,Bed,Kind)!=1 || (Kind==4 && !Store.Data.HasPanSeat) || (Kind==0 && (Bed ? Store.Data.PackedBedrolls.IsEmpty() : !Store.Data.HasSeat))) return "slot_changed";
        if (!(Point.Distance(Player.ActorLocation)<=220)) return "out_of_reach";
        if (!IsValid(Player.CapsuleComponent)) return "no_floor";
        FVector Feet(Point.X,Point.Y,Player.ActorLocation.Z-Player.CapsuleComponent.GetScaledCapsuleHalfHeight());
        TArray<AActor> Ignore; Ignore.Add(Player); FHitResult Floor;
        TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Feet+FVector(0,0,45),Feet-FVector(0,0,65),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        bool Ground=false;
        for (auto Hit : Hits) {
            auto C=Hit.Component;
            if (!IsValid(C) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.76 ||
                IsValid(Cast<AVolume>(Hit.GetActor())) || IsValid(Cast<APawn>(Hit.GetActor())) ||
                IsValid(Cast<AInteractiveObjectActor>(Hit.GetActor())) ||
                C.GetCollisionResponseToChannel(Player.CapsuleComponent.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            Floor=Hit; Ground=true; break;
        }
        if (!Ground) return "no_floor";
        FHitResult Block;
        if (System::SphereTraceSingle(Floor.ImpactPoint+FVector(0,0,22),Floor.ImpactPoint+FVector(0,0,55),18,ETraceTypeQuery::Visibility,false,Ignore,EDrawDebugTrace::None,Block,true)) return "blocked";
        FVRPipePlacement Row; Row.Location=Floor.ImpactPoint; Row.Rotation=FRotator(0,Player.ActorRotation.Yaw,0);
        Row.Id=Store.Data.NextId; Row.Map=Player.World.Name;
        if (Bed) Row.Bedroll=Store.Data.PackedBedrolls[0];
        Row.ExtraKind=Kind;
        if (GothicVRStools::IsKind(Kind)) {
            if (Floor.ImpactNormal.Z<0.92 || (Feet-Player.ActorLocation).Size2D()<60) return "unsafe_floor";
            Row.Rotation.Yaw=(Player.ActorLocation-Feet).Rotation().Yaw;
        }
        if (Kind==5) Row.BridgeEasel=UGothicVRInventoryBridge.GetDefaultObject().GetSlotItem(Player,5,Slot)==UItMi_VRBridgeEasel::StaticClass();
        if (Kind==5) {Row.Rotation.Yaw+=90;Row.Location.Z-=7.425f;}
        Row.PanSeat=Store.Data.PanSeat; Row.PanYaw=Store.Data.PanYaw;
        AVRPlacedEasel Easel;
        AInteractiveObjectActor Station;
        if (Kind==5) {
            Easel=GothicVRExtraStations::SpawnPlaced(Row);
            if (!IsValid(Easel)) return "spawn_failed";
            Easel.PlacementId=Row.Id;
        } else {
            Station=SpawnStation(Store,Row);
            if (!IsValid(Station)) return "spawn_failed";
        }
        DataModule::GetContainerDataModule(Player).Multicast_ConsumeItem(EInventoryTypes::QuickItems,uint(Slot),1,false);
        if (Quantity(Player,Slot,Bed,Kind)!=0) {
            if (IsValid(Easel)) Easel.DestroyActor(); else RemovePlaced(Store,Row.Id,Station);
            return "debit_failed";
        }
        if (IsValid(Easel)) Store.Easels.Add(Row.Id,Easel);
        if (Bed) Store.Data.PackedBedrolls.RemoveAt(0);
        Store.Data.Placed.Add(Row); Store.Data.NextId++; return "placed";
    }

    void Tick(AGothicVRRuntime VR)
    {
        if (!IsValid(VR.Hero)) return;
        if (VR.PortablePipe.Mode==0 && VR.GetGameTimeSinceCreation()<VR.PortablePipe.NextRestore) return;
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading) return;
        MigrateEasel(Store,VR.Hero);
        if (VR.PortablePipe.Mode!=0) {
            auto Request=VR.PortablePipe; Suspend(VR);
            VR.PortablePipe.Result="cancelled";
            if (Request.Generation==Store.Generation && Request.Player==VR.Hero && VR.Ready()) {
                if (Request.Mode==1 && IsValid(Request.Station) && Focus(VR.Hero)==Request.Station)
                    VR.PortablePipe.Result=Pack(Store,VR.Hero,Cast<AInteractiveObjectActor>(Request.Station));
                if (Request.Mode==2) VR.PortablePipe.Result=Deploy(Store,VR.Hero,Request.Slot,Request.Point);
                if (Request.Mode==4 || Request.Mode==5 || GothicVRStools::IsKind(Request.Mode))
                    VR.PortablePipe.Result=Deploy(Store,VR.Hero,Request.Slot,Request.Point,false,Request.Mode);
                if (Request.Mode==6 && IsValid(Request.Station) && GothicVRExtraStations::TargetFocused(VR.Hero,Request.Station) && GothicVRExtraStations::CanvasKey(Request.Station)==Request.TargetKey)
                    VR.PortablePipe.Result=GothicVRExtraStations::Pack(Store,VR.Hero,Request.Station);
                if (Request.Mode==7) VR.PortablePipe.Result=GothicVRExtraStations::UseFocusedPan(VR.Hero,Request.Station);
                if (Request.Mode==3) VR.PortablePipe.Result=Deploy(Store,VR.Hero,Request.Slot,Request.Point,true);
            }
        }
        VR.PortablePipe.NextRestore=VR.GetGameTimeSinceCreation()+1;
        for (auto Path : Store.Data.Originals) {
            // Resolve only resident actors. Never stream an old camp cell just to suppress its collected station.
            auto Original=Cast<AInteractiveObjectActor>(FSoftObjectPath(Path).ResolveObject());
            if (IsValid(Original) && Original.World==VR.Hero.World && (IsValid(BedrollMesh(Original)) || IsValid(Cast<UIO_WaterPipe>(Original.GetInteractiveObjectDefinition())) ||
                GothicVRStools::Style(Original.Class.Name)!=0)) {
                if (IsValid(Original.GetInteractiveComponent())) Original.GetInteractiveComponent().RemoveForever();
                if (IsValid(Original)) Original.DestroyActor();
            }
        }

        for (auto Path : Store.Data.CollectedExtras) {
            auto Actor=Cast<AActor>(FSoftObjectPath(Path).ResolveObject());
            if (IsValid(Actor) && Actor.World==VR.Hero.World) GothicVRExtraStations::HideOriginal(Actor);
        }
        for (auto Row : Store.Data.Placed) {
            if (Row.ExtraKind==5) {
                AVRPlacedEasel Easel;
                if (Row.Map==VR.Hero.World.Name && Row.Location.Distance(VR.Hero.ActorLocation)<2500 &&
                    (!Store.Easels.Find(Row.Id,Easel) || !IsValid(Easel))) {
                    Easel=GothicVRExtraStations::SpawnPlaced(Row);
                    if (IsValid(Easel)) {Easel.PlacementId=Row.Id;Store.Easels.Add(Row.Id,Easel);}
                }
                continue;
            }
            AInteractiveObjectActor Actor;
            if (Row.Map==VR.Hero.World.Name && Row.Location.Distance(VR.Hero.ActorLocation)<2500 &&
                (!Store.Actors.Find(Row.Id,Actor) || !IsValid(Actor))) SpawnStation(Store,Row);
        }
    }
}
