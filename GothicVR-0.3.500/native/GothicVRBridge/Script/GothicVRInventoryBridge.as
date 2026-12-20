struct FGothicVRMeleeHit
{
    float GuardFloor=1e9;
    float GuardGap=-1;
    bool PresentEntry=false;
    float EntryStarted=-1.0f;
    UPROPERTY() UAnimMontage RisingClip;
    float RisingSeen=-1000.0f;
    UPROPERTY() FGothicVRBladeMarkRequest Mark;
    UPROPERTY() FGothicVRBladeContact Blade;
    UPROPERTY() AActor Target;
    UPROPERTY() UWeaponMeleeDefinition Weapon;
    UPROPERTY() FHitResult Sweep;
    UPROPERTY() FGameplayTag Attack;
    UPROPERTY() float Time;
}

struct FGothicVRFinishingHit
{
    UPROPERTY() FGothicVRBladeMarkRequest Mark;
    UPROPERTY() FGothicVRBladeContact Blade;
    UPROPERTY() AGothicCharacter Hero;
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UAnimMontage Montage;
    UPROPERTY() float Time = 0.0f;
    UPROPERTY() float Duration = 0.0f;
    UPROPERTY() int Phase = 0;
    UPROPERTY() bool ImmediateFinish = false;
    UPROPERTY() TArray<AGothicCharacter> Witnesses;
}

// Typed inventory access and explicit VR consumption/bowl support.
class UGothicVRInventoryBridge : UObject
{
    int ChannelBits(const FLightingChannelsEditable&in C) const
    {
        return (C.bChannel0 ? 1 : 0)+(C.bChannel1 ? 2 : 0)+(C.bChannel2 ? 4 : 0);
    }

    FLightingChannelsEditable ShotChannels(int Mask) const
    {
        FLightingChannelsEditable C;
        C.bChannel0=(Mask & 1)!=0; C.bChannel1=(Mask & 2)!=0; C.bChannel2=(Mask & 4)!=0;
        return C;
    }

    UFUNCTION(BlueprintPure)
    int GetVRDialogueChannels(UConversationCameraPresetBase Shot) const
    {
        if (!IsValid(Shot)) return -1;
        return ChannelBits(Shot.LightingParameters.SpeakerLightingChannels) |
            (ChannelBits(Shot.LightingParameters.ListenerLightingChannels)<<3) |
            (ChannelBits(Shot.LightingParameters.AdditionalParticipantLightingChannels)<<6);
    }

    UFUNCTION(BlueprintCallable)
    void SetVRDialogueChannels(UConversationCameraPresetBase Shot,int Mask)
    {
        if (!IsValid(Shot) || Mask<0 || Mask>511) return;
        Shot.LightingParameters.SpeakerLightingChannels=ShotChannels(Mask);
        Shot.LightingParameters.ListenerLightingChannels=ShotChannels(Mask>>3);
        Shot.LightingParameters.AdditionalParticipantLightingChannels=ShotChannels(Mask>>6);
    }
    UPROPERTY() AGothicVRRuntime Runtime;
    // X is Gothic's authored item weight; Y is the current strength of the
    // player who released it. Only the release edge needs these values.
    UFUNCTION(BlueprintPure)
    FVector2D GetVRThrowAttributes(AGothicCharacter Player, AItemVisualWorld Item) const
    {
        float Weight = 0.0f;
        if (IsValid(Item))
        {
            auto Definition = Item.GetItemDefinition();
            if (IsValid(Definition)) Weight = Definition.m_Weight;
            if (Weight <= 0.0f)
            {
                auto Body = Item.GetCollisionComponent();
                if (IsValid(Body) && Body.IsSimulatingPhysics(n"None")) Weight = Body.GetMass();
            }
        }
        float Strength = 10.0f;
        if (IsValid(Player) && IsValid(Player.CharacterState))
            Strength = Player.CharacterState.GetStrengthAttribute(10.0f);
        return FVector2D(Weight, Strength);
    }
    // Read the same displayed entries and soft icon references as W_Inventory_Slot.
    // These UI queries never load an asset or change the player's inventory.
    UFUNCTION(BlueprintCallable)
    TArray<UUserWidget> GetVRInventoryEntries(UListViewBase List) const
    {
        if (IsValid(List)) return List.GetDisplayedEntryWidgets();
        TArray<UUserWidget> Empty;
        return Empty;
    }

    UFUNCTION(BlueprintPure)
    UTexture2D GetVRResidentInventoryIcon(UInventorySlotData Data) const
    {
        if (!IsValid(Data) || Data.m_IsEmpty || Data.m_Amount < 1) return nullptr;
        return Data.m_IconPath.Get();
    }

    // Metadata only. Looking for a live widget or the current arrow template
    // must not load a dormant Blueprint and its dependencies on the game thread.
    UFUNCTION(BlueprintPure)
    UObject GetVRResidentClassDescriptor(FString ClassPath) const
    {
        if (!ClassPath.StartsWith("/Game/") || !ClassPath.EndsWith("_C")) return nullptr;
        auto Resolved = Cast<UClass>(FSoftObjectPath(ClassPath).ResolveObject());
        if (!IsValid(Resolved)) return nullptr;
        return Resolved.GetDefaultObject();
    }

    UFUNCTION(BlueprintCallable)
    UTexture2D ResolveVRWheelIcon(TSubclassOf<UItemDefinition> Item, FString FallbackPath, bool Load) const
    {
        FSoftObjectPath Path(FallbackPath);
        if (Item != nullptr)
        {
            auto Definition = Cast<UItemDefinition>(Item.Get().GetDefaultObject());
            if (IsValid(Definition) && !Definition.m_Icon.IsNull()) Path = Definition.m_Icon.ToSoftObjectPath();
        }
        if (!Path.GetLongPackageName().StartsWith("/Game/UI/")) return nullptr;
        auto Object = Path.ResolveObject();
        if (Load && !IsValid(Object)) Object = Path.TryLoad();
        return Cast<UTexture2D>(Object);
    }

    UFUNCTION(BlueprintCallable)
    bool RequestVRRowIcon(UImage Image, UInventorySlotData Data) const
    {
        if (!IsValid(Image) || !IsValid(Data) || Data.m_IsEmpty || Data.m_Amount < 1 || Data.m_IconPath.IsNull()) return false;
        Image.SetBrushFromSoftTexture(Data.m_IconPath, false);
        return true;
    }

    // A displayed lute can already be in the melee slot. Its inventory ID
    // is independent of the row index in the filtered UI.
    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRLuteSource(AActor Owner, UInventorySlotData Data) const
    {
        FIntPoint Missing;
        Missing.X = -1;
        Missing.Y = -1;
        if (!IsValid(Owner) || !IsValid(Data) || Data.m_IsEmpty || Data.m_Amount < 1 ||
            Data.m_IconPath.ToSoftObjectPath().GetLongPackageName() != "/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Lute")
            return Missing;
        return GetVRItemAddress(Owner, Data, UItMi_Lute::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRItemAddress(AActor Owner, UInventorySlotData Data, TSubclassOf<UItemDefinition> Definition) const
    {
        if (!IsValid(Data))
        {
            FIntPoint Missing;
            Missing.X = -1;
            Missing.Y = -1;
            return Missing;
        }
        return FindInventoryAddress(Owner, int(Data.m_InventoryType), Data.m_Pos, Definition);
    }

    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRBedrollSource(AActor Owner, UInventorySlotData Data) const
    {
        FIntPoint Missing; Missing.X = -1; Missing.Y = -1;
        if (!IsValid(Data) || Data.m_IsEmpty || Data.m_Amount < 1) return Missing;
        auto Bed = UItMi_VRBedroll.GetDefaultObject();
        if (Data.m_IconPath.ToSoftObjectPath() != Bed.m_Icon.ToSoftObjectPath() ||
            Data.m_Name.ToString() != Bed.m_Name.ToString()) return Missing;
        return GetVRItemAddress(Owner,Data,UItMi_VRBedroll::StaticClass());
    }

    bool HasExtraAppearance(UInventorySlotData Row,UItemDefinition Item) const
    {
        return Row.m_IconPath.ToSoftObjectPath()==Item.m_Icon.ToSoftObjectPath() && Row.m_Name.ToString()==Item.m_Name.ToString();
    }
    UFUNCTION(BlueprintCallable)
    TSubclassOf<UItemDefinition> GetVRExtraRow(UInventorySlotData Row) const
    {
        if (!IsValid(Row) || Row.m_IsEmpty || Row.m_Amount<1) return nullptr;
        if (HasExtraAppearance(Row,UItMi_VRPan.GetDefaultObject())) return UItMi_VRPan::StaticClass();
        if (HasExtraAppearance(Row,UItMi_VREasel.GetDefaultObject())) return UItMi_VREasel::StaticClass();
        if (HasExtraAppearance(Row,UItMi_VRBridgeEasel.GetDefaultObject())) return UItMi_VRBridgeEasel::StaticClass();
        if (HasExtraAppearance(Row,UItWr_VRPainting.GetDefaultObject())) return UItWr_VRPainting::StaticClass();
        if (Row.m_IconPath.ToSoftObjectPath()==UItMi_VRStool1.GetDefaultObject().m_Icon.ToSoftObjectPath()) {
            for (int I=1;I<=4;++I) {
                auto Type=GothicVRStools::Definition(I);
                if (HasExtraAppearance(Row,Cast<UItemDefinition>(Type.Get().GetDefaultObject()))) return Type;
            }
        }
        return nullptr;
    }

    UFUNCTION(BlueprintCallable)
    int GetVRExtraRowId(UInventoryMain Page,UInventorySlotData Row,TSubclassOf<UItemDefinition> Type) const
    {
        if (!IsValid(Page) || !IsValid(Page.TileView_Items) || !IsValid(Row) || Type==nullptr ||
            GetVRExtraRow(Row)!=Type || Page.TileView_Items.GetIndexForItem(Row)<0) return -1;
        // Gothic exposes identical parchments as separate, visually identical
        // rows. Its displayed positions are unrelated to the native bag IDs.
        // Give these rows a stable order among themselves, including after a
        // filter change. All same-type portable stations are interchangeable.
        int Rank=0,Shown=0;
        auto View=Page.TileView_Items;
        for (int I=0; I<View.GetNumItems(); I++)
        {
            auto Other=Cast<UInventorySlotData>(View.GetItemAt(I));
            if (!IsValid(Other) || Other.m_InventoryType!=Row.m_InventoryType || GetVRExtraRow(Other)!=Type) continue;
            if (Other==Row) Rank=Shown;
            Shown++;
        }
        auto Bag=DataModule::GetContainerDataModule(Page.GetOwningPlayerPawn());
        if (!IsValid(Bag)) return -1;
        TArray<int> Ids;
        for (const auto& Entry : Bag.GetItemsInConst(Row.m_InventoryType))
        {
            if (Entry.m_SlotData.m_ItemDefinition==Type && Entry.m_SlotData.m_ItemCount>0) Ids.Add(Entry.m_Id);
        }
        if (Shown!=Ids.Num() || Rank>=Ids.Num()) return -1;
        Ids.Sort();
        return Ids[Rank];
    }

    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRCurrentLuteAddress(AActor Owner, int PreferredType, int PreferredId) const
    {
        return FindInventoryAddress(Owner, PreferredType, PreferredId, UItMi_Lute::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRPickerAddress(AActor Owner, int Kind, int Slot, bool Pipe) const
    {
        return GetVRQuickItemAddress(Owner, Kind, Slot, Pipe ? UItMi_VRWaterPipe::StaticClass() : UItMi_Lute::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    FIntPoint GetVRQuickItemAddress(AActor Owner, int Kind, int Slot, TSubclassOf<UItemDefinition> Definition) const
    {
        if (Definition == UItMi_Lute::StaticClass()) return GetVRCurrentLuteAddress(Owner, Kind, Slot);
        FIntPoint Addr; Addr.X = -1; Addr.Y = -1;
        if (Definition != UItMi_VRWaterPipe::StaticClass() && Definition != UItMi_VRBedroll::StaticClass() &&
            Definition != UItMi_VRPan::StaticClass() && Definition != UItMi_VREasel::StaticClass() &&
            Definition != UItMi_VRBridgeEasel::StaticClass() && !GothicVRStools::IsDefinition(Definition)) return Addr;
        // A bag can contain several portable stations. Only move the clicked row.
        Addr = FindInventoryAddress(Owner, Kind, Slot, Definition);
        if (Addr.X != Kind || Addr.Y != Slot) { Addr.X = -1; Addr.Y = -1; }
        return Addr;
    }

    FIntPoint FindInventoryAddress(AActor Owner, int PreferredType, int PreferredId, TSubclassOf<UItemDefinition> Definition) const
    {
        FIntPoint Missing;
        Missing.X = -1;
        Missing.Y = -1;
        if (!IsValid(Owner) || Definition == nullptr) return Missing;
        auto Container = DataModule::GetContainerDataModule(Owner);
        if (!IsValid(Container)) return Missing;
        TArray<EInventoryTypes> Types;
        Types.Add(EInventoryTypes::MainContainer);
        Types.Add(EInventoryTypes::MeleeSlot);
        Types.Add(EInventoryTypes::RangedSlot);
        Types.Add(EInventoryTypes::QuickItems);
        FIntPoint Match = Missing;
        int Matches = 0;
        for (auto Kind : Types)
        {
            for (const auto& Entry : Container.GetItemsInConst(Kind))
            {
                if (Entry.m_SlotData.m_ItemCount < 1 || Entry.m_SlotData.m_ItemDefinition != Definition) continue;
                Match.X = int(Kind);
                Match.Y = Entry.m_Id;
                if (int(Kind) == PreferredType && Entry.m_Id == PreferredId) return Match;
                Matches += 1;
            }
        }
        return Matches == 1 ? Match : Missing;
    }

    UFUNCTION(BlueprintCallable)
    int GetVRHeroStatus(AActor Player) const
    {
        auto Pawn = Cast<AGothicCharacter>(Player);
        if (!IsValid(Pawn) || !IsValid(Pawn.CharacterState) || !IsValid(Pawn.Mesh) || !IsValid(Pawn.GetWorld())) return 0;
        return Pawn.IsDead() ? 2 : 1;
    }
    UFUNCTION(BlueprintCallable)
    void SetVRRuntime(AGothicVRRuntime Value) { Runtime = Value; }
    UFUNCTION(BlueprintCallable)
    int GetVRFinishingVariantCount() const { return IsValid(Runtime) ? Runtime.VRFinishingMontages.Num() : 0; }
    UFUNCTION(BlueprintCallable)
    FString GetVRFinishingStatus() const { return IsValid(Runtime) ? Runtime.VRFinishingStatus : "runtime_missing"; }
    UFUNCTION(BlueprintCallable)
    FString GetVRFinishingMontage() const { return IsValid(Runtime) ? Runtime.VRFinishingMontage : ""; }
    UFUNCTION(BlueprintCallable)
    bool IsVRFinishingTarget(AActor Victim)
    {
        auto Target = Cast<AGothicCharacter>(Victim);
        return IsValid(Target) && IsValid(Target.CharacterState) && Target.IsDefeated() && !Target.IsDead() &&
            IsValid(Runtime) && !Runtime.IsVRRecoveringForBlade(Target);
    }
    // Reflection entry only enqueues data. GAS/montages run from the actor's native Tick.
    UFUNCTION(BlueprintCallable)
    int TryVRFinishingHit(AActor Attacker, AActor Victim)
    {
        return IsValid(Runtime) ? Runtime.QueueFinisher(Attacker, Victim) : 2;
    }
    // Legacy entry points deliberately have no gameplay side effects.
    UFUNCTION(BlueprintCallable)
    void PrepareVRFinishingVariant() {}
    UFUNCTION(BlueprintCallable)
    void TickVRFinishingHits(AActor Owner, float DeltaSeconds) {}

    UFUNCTION(BlueprintCallable)
    int GetVRBridgeVersion() const { return 285; }
    UFUNCTION(BlueprintCallable)
    int GetVRMagicLaunchCount() const { return VRMagicLaunchCount; }

    UFUNCTION(BlueprintCallable)
    int GetVRMagicHookCount() const { return VRMagicHookCount; }
    UPROPERTY() int VRMagicHookCount = 0;
    UPROPERTY() AActor VRMagicOwner;
    UPROPERTY() FVector VRMagicOrigin;
    UPROPERTY() FVector VRMagicTarget;
    UPROPERTY() AActor VRChainOwner;
    UPROPERTY() AGothicCharacter VRChainTarget;
    FVector VRChainEye;
    FVector VRChainForward;
    FVector VRChainRight;
    float VRChainHalfX;
    float VRChainHalfY;
    float VRChainTime = -1.0f;
    float VRChainSample = -1.0f;
    UPROPERTY() int VRChainCasts = 0;
    UPROPERTY() FString VRChainLastTarget;
    UFUNCTION(BlueprintCallable)
    void ClearVRChainView()
    {
        VRChainOwner = nullptr; VRChainTarget = nullptr; VRChainTime = -1.0f; VRChainSample = -1.0f;
    }
    UFUNCTION(BlueprintCallable)
    void SetVRChainView(AActor Owner, FVector Eye, FVector Forward, FVector Right, float HalfX, float HalfY)
    {
        if (Owner != VRChainOwner) ClearVRChainView();
        if (!IsValid(Owner)) return;
        VRChainOwner = Owner; VRChainEye = Eye; VRChainForward = Forward.GetSafeNormal();
        VRChainRight = Right.GetSafeNormal(); VRChainHalfX = HalfX; VRChainHalfY = HalfY;
        VRChainTime = Owner.GetGameTimeSinceCreation();
    }
    bool HasVRChainView(AActor Owner) const
    {
        return IsValid(Owner) && Owner == VRChainOwner && HasVRMagicPose(Owner) &&
            Owner.GetGameTimeSinceCreation() - VRChainTime >= 0.0f && Owner.GetGameTimeSinceCreation() - VRChainTime < 0.20f;
    }
    UPROPERTY() int VRMagicLaunchCount = 0;
    UPROPERTY() int VRMagicSpawnCount = 0;
    UPROPERTY() int VRMagicEarlyStarts = 0;
    UPROPERTY() int VRMagicLateStarts = 0;
    UPROPERTY() FVector VRMagicStartBefore;
    UPROPERTY() FVector VRMagicStartExpected;
    UPROPERTY() FVector VRMagicStartAfter;
    UPROPERTY() float VRMagicStartAge = 0.0f;
    FVector GetVRProjectileSpawnOrigin()
    {
        VRMagicSpawnCount += 1;
        return VRMagicOrigin;
    }
    UPROPERTY() float VRMagicTime = -1000.0f;

    UFUNCTION(BlueprintCallable)
    void SetVRMagicPose(AActor Owner, FVector Origin, FVector Target)
    {
        VRMagicOwner = Owner;
        if (Owner == nullptr) { VRMagicTime = -1000.0f; ClearVRChainView(); return; }
        VRMagicOrigin = Origin; VRMagicTarget = Target;
        VRMagicTime = Owner.GetGameTimeSinceCreation();
    }
    bool HasVRMagicPose(AActor Owner) const
    {
        return Owner != nullptr && Owner == VRMagicOwner && Owner.GetGameTimeSinceCreation() - VRMagicTime >= 0.0f && Owner.GetGameTimeSinceCreation() - VRMagicTime < 0.2f;
    }
    FVector GetVRMagicOrigin(AActor Owner, FVector Fallback) const
    {
        return HasVRMagicPose(Owner) ? VRMagicOrigin : Fallback;
    }
    AActor VRSpellCaster(ASpellBallVisual_AS Projectile) const
    {
        if (!IsValid(Projectile) || !IsValid(VRMagicOwner) || Projectile.GetWorld() != VRMagicOwner.GetWorld()) return nullptr;
        AActor Owner = Projectile.GetOwner();
        APawn Instigator = Projectile.GetInstigator();
        // A non-player pawn on either field is authoritative even if another
        // system left the player on the other field of a recycled projectile.
        if ((Cast<APawn>(Owner) != nullptr && Owner != VRMagicOwner) ||
            (Instigator != nullptr && Instigator != VRMagicOwner)) return nullptr;
        if (HasVRMagicPose(Owner)) return Owner;
        if (HasVRMagicPose(Instigator)) return Instigator;
        return nullptr;
    }
    bool PlaceVRSpell(ASpellBallVisual_AS Projectile, bool Late, float Age)
    {
        if (VRSpellCaster(Projectile) == nullptr || Projectile.m_HasCollided) return false;
        VRMagicStartBefore = Projectile.GetActorLocation();
        VRMagicStartExpected = VRMagicOrigin;
        VRMagicStartAge = Age;
        Projectile.SetActorLocation(VRMagicStartExpected);
        VRMagicStartAfter = Projectile.GetActorLocation();
        if ((VRMagicStartAfter - VRMagicStartExpected).Size() > 1.0f) return false;
        if (Late) VRMagicLateStarts += 1;
        else VRMagicEarlyStarts += 1;
        return true;
    }
    void ApplyVRProjectileLaunch(ASpellBallVisual_AS Projectile, AActor Caster)
    {
        if (Projectile == nullptr || !HasVRMagicPose(Caster)) return;
        VRMagicLaunchCount++;
        auto Weapon = Projectile.GetWeaponDefinition();
        if (Weapon == nullptr) return;
        auto Definition = Cast<USpellProjectileDefinition>(Weapon.Get().GetDefaultObject());
        if (Definition == nullptr) return;
        // The ability spawned at the palm before BeginPlay. The hand can already
        // have moved when the projectile definition and game velocity become ready.
        FVector Direction = VRMagicTarget - Projectile.GetActorLocation();
        if (Direction.Size() < 1.0f) return;
        Direction.Normalize();
        Projectile.SetVelocity(Direction * Definition.m_Speed);
    }

    UFUNCTION(BlueprintCallable)
    bool ReleaseVRBow(UBowComponent Component)
    {
        if (Component == nullptr || Component.GetBowOrCrossbowWeapon() == nullptr) return false;
        if (Component.IsAiming() || Component.IsNotchingArrowOntoBow() || Component.IsWaitingToFinishRelease()) return false;
        if (Component.GetCurrentArrow() == nullptr) return false;
        Component.OnQuickReleaseBowString();
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool ConsumeVRItem(AGothicCharacter Character, TSubclassOf<UItemDefinition> Item)
    {
        if (Character == nullptr || Character.Inventory == nullptr)
            return false;
        return Character.Inventory.ConsumeItemOfKind(Item);
    }

    UFUNCTION(BlueprintCallable)
    int CountVRItem(AActor Actor, TSubclassOf<UItemDefinition> Definition)
    {
        auto Container = DataModule::GetContainerDataModule(Actor);
        if (Container == nullptr) return -1;
        int Count = 0;
        for (const auto& Item : Container.GetItemsInConst(EInventoryTypes::MainContainer))
            if (Item.m_SlotData.m_ItemDefinition == Definition) Count += Item.m_SlotData.m_ItemCount;
        for (const auto& Item : Container.GetItemsInConst(EInventoryTypes::QuickItems))
            if (Item.m_SlotData.m_ItemDefinition == Definition) Count += Item.m_SlotData.m_ItemCount;
        // Throwable consumables can move their entire stack into the ranged slot.
        for (const auto& Item : Container.GetItemsInConst(EInventoryTypes::RangedSlot))
            if (Item.m_SlotData.m_ItemDefinition == Definition) Count += Item.m_SlotData.m_ItemCount;
        for (const auto& Item : Container.GetItemsInConst(EInventoryTypes::Pouch))
            if (Item.m_SlotData.m_ItemDefinition == Definition) Count += Item.m_SlotData.m_ItemCount;
        return Count;
    }

    UFUNCTION(BlueprintCallable)
    void EnableVRBowls()
    {
        UItFo_Soup.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_Meatbugragout.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_MushroomStew.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_Crawlersoup.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_DragonsbreathStew.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_Meatbugsauteed.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_Ottostew.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_Rice.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        UItFo_SyraRecipe.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
        // The inventory uses this tag for the quick bar. The VR wheel checks
        // its own edible definitions before ever requesting consumption.
        UItMi_Lute.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
    }

    UFUNCTION(BlueprintCallable)
    TSubclassOf<UItemDefinition> GetSlotItem(AActor Actor, int Kind, int Slot)
    {
        if (Actor == nullptr || Kind < 3 || Kind > 5)
            return nullptr;
        auto Container = DataModule::GetContainerDataModule(Actor);
        if (Container == nullptr)
            return nullptr;
        const auto& Items = Container.GetItemsInConst(EInventoryTypes(Kind));
        for (const auto& Item : Items)
        {
            if ((Kind != 5 || Item.m_Id == Slot) && Item.m_SlotData.m_ItemCount > 0)
                return Item.m_SlotData.m_ItemDefinition;
        }
        return nullptr;
    }

    UFUNCTION(BlueprintPure)
    int GetVRQuickSlotCount(AActor Owner, int Slot) const
    {
        if (!IsValid(Owner)) return 0;
        auto Bag = DataModule::GetContainerDataModule(Owner);
        if (!IsValid(Bag)) return 0;
        for (const auto& Row : Bag.GetItemsInConst(EInventoryTypes::QuickItems))
            if (Row.m_Id == Slot && Row.m_SlotData.m_ItemDefinition != nullptr) return Row.m_SlotData.m_ItemCount;
        return 0;
    }

    UFUNCTION(BlueprintCallable)
    int GetSlotID(AActor Actor, int Kind, int Slot)
    {
        if (Actor == nullptr || Kind < 3 || Kind > 5)
            return -1;
        auto Container = DataModule::GetContainerDataModule(Actor);
        if (Container == nullptr)
            return -1;
        const auto& Items = Container.GetItemsInConst(EInventoryTypes(Kind));
        for (const auto& Item : Items)
        {
            if ((Kind != 5 || Item.m_Id == Slot) && Item.m_SlotData.m_ItemCount > 0)
                return Item.m_Id;
        }
        return -1;
    }
}
