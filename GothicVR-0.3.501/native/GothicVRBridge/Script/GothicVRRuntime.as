// The game's skinned-mesh interpolation expects USkeletalMeshComponent.
// Poseable meshes are written directly by the VR rig and have no animation instance.
class AGothicVRPoseOwner : AActor
{
    default bNeverApplyTickOptimizations = true;
}

delegate void FGothicVRGrassTick();

// Sample the animated feet after this NPC's mesh tick. Making the whole VR
// runtime depend on an NPC mesh would also delay controller input and contact.
class AGothicVRExitPoseFollower : AActor
{
    default bNeverApplyTickOptimizations=true;
    UPROPERTY() AGothicVRRuntime Runtime;
    UPROPERTY() USkeletalMeshComponent Mesh;
    UFUNCTION(BlueprintOverride) void Tick(float DeltaSeconds)
    {
        if (!IsValid(Runtime) || Runtime.IsActorBeingDestroyed() || !IsValid(Mesh) ||
            Runtime.GetWorld()!=GetWorld() || !Runtime.ObserveExitMesh(Mesh)) DestroyActor();
    }
}

struct FGothicVRGroundTorch
{
    UPROPERTY() AActor Item;
    UPROPERTY() UChildActorComponent Wick;
    float Expires;
    float NextSample;
    int GroundSamples = 0;
    bool TransferFlame = false;
    bool GroundRestored = false;
    bool DryMonitored = false;
    bool LastVisible = false;
    bool FadePending = false;
    bool FadeAcknowledged = false;
    bool FadeCleared = false;
    float FadeDeadline;
    FVector LastDryPoint;
}

struct FVRGuardAttack
{
    UPROPERTY() AGothicCharacter Source;
    UPROPERTY() UAnimMontage Montage;
    FName Section;
    float Position;
    bool BladeContact;
    bool TimedBlade=false;
    float BladeAt=-1.0f;
    bool ReactionSent=false;
    FName ComboName;
}

struct FVRGuardFistFrame
{
    FVector Left; FVector Right;
    FVector LE; FVector LW; FVector RE; FVector RW;
    FVector LP; FVector LK; FVector RP; FVector RK;
    bool LeftArm; bool RightArm; bool LeftPalm; bool RightPalm;
    float Time;
}

struct FVRIncomingFists
{
    UPROPERTY() AGothicCharacter Source;
    FVector Left;
    FVector Right;
    FVector PreviousLeft;
    FVector PreviousRight;
    float Time = -1000.0f;
    float PreviousTime = -1000.0f;
    TArray<FVRGuardFistFrame> Frames;
}

struct FGothicVRTorchProbe
{
    UPROPERTY() AActor Source;
    UPROPERTY() UNiagaraComponent Flame;
    UPROPERTY() AInteractiveGasObjectActor Latched;
    UPROPERTY() TArray<UPrimitiveComponent> Burners;
    FVector Base;
    FVector Tip;
    FVector SearchPoint;
    float SearchTime = -10.0f;
    float SampleTime = -10.0f;
    bool Pending = false;
}

struct FGothicVRBowFlight
{
    UPROPERTY() AActor ContactTarget;
    float ContactUntil = -1.0f;
    UPROPERTY() AActor Arrow;
    UPROPERTY() UWeaponDefinition Weapon;
    UPROPERTY() float Draw;
    UPROPERTY() float Expires;
    bool ContactSeen = false;
}

struct FGothicVRCarryGesture
{
    UPROPERTY() AGothicCharacter Target;
    int Serial;
    FVector FirstPoint;
    FVector Start;
    FVector Last;
    float LastTime;
    float StartTime;
    int Samples;
    bool Allowed;
    bool StrongPull;
}
struct FGothicVRImpactSample
{
    FName Bone;
    FVector Center;
    FVector Velocity;
}

struct FGothicVRThrowFlight
{
    UPROPERTY() AGothicCharacter Target;
    float Expires;
    float Health;
    TArray<FGothicVRImpactSample> Samples;
}

struct FGothicVRBodyInput
{
    FRotator ControllerRotation;
    bool HasRotation=false;
    int GripSerial = 0;
    int StrikeState = 0; // 0 standing, 1 defeated, 2 dead at contact
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() FName Bone;
    UPROPERTY() FVector Point;
    UPROPERTY() FVector Goal;
    UPROPERTY() FVector Velocity;
    UPROPERTY() FVector Normal;
    UPROPERTY() float Time = -1000.0f;
    UPROPERTY() bool Grip = false;
    UPROPERTY() bool TorchStrike = false;
    bool OpenPalm = false;
    float PalmLaunchSpeed = 0;
}

struct FVRLandingObservation
{
    UPROPERTY() AGothicCharacter Target;
    int State = -1;
    float Seen;
    float Until;
    float NextSample;
    FName Driver;
    FVector RecentVelocity;
    float MomentumUntil;
    int Releases;
    TArray<FName> Limbs;
    TArray<float> Span;
    TArray<int> Lag;
    TArray<float> ParentSpan;
}

struct FGothicVRDownedBody
{
    bool HadCapsuleParent=false;
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;
    UPROPERTY() TArray<FName> OwnedRoots;
    UPROPERTY() TArray<FName> OwnedSpine;
    UPROPERTY() TArray<FName> MixedLimbRoots;
    UPROPERTY() TArray<FName> OwnedCarryBodies;
    bool CarryBodiesChecked=false;
    bool ReleasePoseTethers=false;
    FName PassiveNeck = n"None";
    bool SpineChecked = false;
    float NextSupportCheck = 0.0f;
    float NextFootSupport=0;
    float FootRestSince=-1;
    FName DriverBone = n"pelvis";
    UPROPERTY() UPrimitiveComponent CrossedFloor;
    FVector FloorPoint, FloorNormal;
    float FloorUntil = 0.0f;
    bool OwnPelvis = false;
    bool OwnFloorResponse = false;
    ECollisionResponse OldFloorResponse;
    FName FloorProfile;
    ECollisionChannel FloorObjectType;
    ECollisionEnabled FloorMode;
    FVector LastSafeHip;
    FVector BlockedFollowHip;
    bool FollowBlocked = false;
    FVector RouteStart;
    FVector RouteDest;
    FVector RouteHip;
    int RouteIndex=0;
    int RouteSteps=0;
    bool RouteReady=false;
    float RouteAt=0;
    TArray<FVector> RoutePoints;
    float RouteMinGrade=-10000;
    float RouteMaxGrade=10000;
    int RouteCursor=0;
    bool RouteRunning=false;
    bool RouteCompleted=false;
    bool StandFound=false;
    FVector CertifiedStand;
    bool ObserveReleasedHip=false;
    bool WaitingForStandingRoom=false;
    bool HasReleasedStand=false;
    FVector LastReleasedStand;
    float StandSampleAt=0;
    float HipReleasedAt=0;
    float HipSampleAt=0;
    float HipQuietSince=0;
    FVector ReleasedHip,ObservedHip,QuietHip;
    FVector SafeCapsule;
    bool HasSafeCapsule = false;
    FVector EntryCapsule;
    float EntryHalfHeight = 0.0f;
    float AnchorHalfHeight = 0.0f;
    float LastTouch = -1000.0f;
    float NextVoice = 0.0f;
    float Weight = 0.0f;
    FVector DragVelocity;
}

struct FGothicVRHandDefeat
{
    UPROPERTY() AGothicCharacter Target;
    int Hits = 0;
}

struct FGothicVRGetupWatch
{
    bool CarryAttachmentOnly=false;
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;
    FVector Anchor;
    FVector Entry;
    float EntryHalfHeight;
    float HalfHeight;
    float NextCheck;
    float Until;
    bool Placed = false;
    int StandingSamples = 0;
    bool Aligned = false;
    float HoverStart = -1.0f;
    FVector HoverOrigin;
    bool HoverSettled = false;
    bool WatchOwnedExit=false;
    UPROPERTY() AGothicVRExitPoseFollower ExitFollower;
    bool SawOwnedExit=false;
    float ExitCheckAt=0;
    float ExitLift=0;
    float SeedUntil=0;
    FVector ExitWritten;
}

// Same stay-down tag as the stock story effect, without its persistence or
// its quest-removal asset tag. We remove only the handle we obtained.
class UGE_VRManipulatedDowned : UScriptGameplayEffect
{
    default DurationPolicy = EGameplayEffectDurationType::Infinite;
    default TargetTagsComponent.InheritableGrantedTagsContainer.AddTag(GameplayTag::Character_StayDefeated);
}

struct FGothicVRRecoveryHold
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UGothicAbilitySystemComponent ASC;
    UPROPERTY() FActiveGameplayEffectHandle Effect;
    float Interval;
    float Until;
    float RoomDeadline=-1;
}

struct FGothicVRProvocation
{
    int LeftGrip = 0;
    int RightGrip = 0;
    bool LastWasGrip = false;
    float GripSample = -1000.0f;
    float NextComplaint = 0.0f;
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() int Count = 0;
    UPROPERTY() float LastTouch = -1000.0f;
    UPROPERTY() float LastEpisode = -1000.0f;
    UPROPERTY() int VoiceStage = 0;
    UPROPERTY() float NextVoiceTime = 0.0f;
    UPROPERTY() float VoiceWaitStart = -1.0f;
    UPROPERTY() float AttackAt = -1.0f;
    UPROPERTY() float AttackDeadline = -1.0f;
}

// External displacement has its own velocity: animation/braking must not erase
// the player's pull before movement runs. The capsule still sweeps normally.
struct FGothicVRBodyMotion
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UGothicMovementComponent Movement;
    UPROPERTY() FVector Speed;
    UPROPERTY() FVector RequestedSpeed;
    UPROPERTY() FVector PreviousPosition;
    UPROPERTY() float LastInput = -1000.0f;
    UPROPERTY() int Inputs = 0;
}

struct FGothicVRBodyReaction
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;
    FRotator Base, Written;
    FVector Drive, Desired;
    float LastTouch = -1000.0f;
    bool Applied = false;
}

struct FGothicVRArmDrive
{
    FVector HandleGoal;
    FVector DownedGripOffset;
    FName DownedGripBone;
    bool HasHandleGoal = false;
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;
    UPROPERTY() FName Root;
    UPROPERTY() FVector StartAnchor;
    float Weight = 0.0f;
    float LastTouch = -1000.0f;
}

struct FGothicVRCorpseContact
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() float LastTouch = -1000.0f;
    UPROPERTY() float NextWake = 0.0f;
    UPROPERTY() float NextRagdoll = 0.0f;
    UPROPERTY() bool ObservedSimulation = false;
    bool WasDown = false;
    bool FaceUp = true;
    bool RecoveryPending = false;
    bool CarryRagdoll = false;
    UPROPERTY() USkeletalMeshComponent CarryStandingMesh;
    float NextCarryFloorCheck = 0.0f;
    bool ThrownFromCarry=false;
    float RestingCarrySince=-1;
    bool HasThrowLanding=false;
    FVector ThrowLanding;
    float ThrowLandingAt=0;
    FVector SafeCapsule;
    bool HasSafeCapsule = false;
    float RecoverUntil = 0.0f;
}

// World-owned executor. UEVR submits poses/requests; engine Tick owns all gameplay
// callbacks, physics handles and cleanup. Never run death/AI/GAS from a CDO callback.
struct FGothicVRBladeMarkRequest
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UWeaponMeleeDefinition Weapon;
    UPROPERTY() FHitResult Hit;
    UPROPERTY() USkinnedAsset SourceAsset;
    bool AlreadyCorpse=false;
    FVector LocalPoint;
    FVector LocalNormal;
    FVector Start;
    FVector End;
    int Swing;
    float32 Speed;
    bool Thrust;
    float Time;
}

// A matched stock projectile can finish a character whose current visible pose is prone.
struct FGothicVRProneProjectile
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;
    float Until;
    bool Finishing=false;
    bool Prepared=false;
    float DeadSince=-1.0f;
    bool SawSimulation=false;
    bool Requested=false;
}

class AGothicVRRuntime : AActor
{
    UPROPERTY() bool VROwnsQuickSlots = false;
    UPROPERTY() FVRFlatShortcuts FlatShortcuts;
    UPROPERTY() UGothicVRLooseParts LooseParts;
    float LooseBladeDt=0;
    bool LooseTipGesture=false;
    float LooseBladeSeen=-1000.0f;
    UPROPERTY() USkinnedMeshComponent EmbeddedBody;
    UPROPERTY() USkinnedMeshComponent EmbeddedLeftArm;
    UPROPERTY() USkinnedMeshComponent EmbeddedRightArm;
    UPROPERTY() USkinnedMeshComponent EmbeddedLeftHand;
    UPROPERTY() USkinnedMeshComponent EmbeddedRightHand;
    UPROPERTY() FGothicVREmbeddedArrows EmbeddedArrows;
    UPROPERTY() FGothicVRDistantFires DistantFires;
    UPROPERTY() bool VRDistantFireLights=false;
    UPROPERTY() int VRFireScanSerial=0;
    float NextFireView=0.0f, FireNightBlend=0.0f;
    FVector FireEye, FireForward;

    void TickDistantFires()
    {
        float Now=GetGameTimeSinceCreation();
        if (!VRDistantFireLights || Now-Heartbeat>1.0f)
        {
            if (DistantFires.NextScan>0) DistantFires.Reset();
            NextFireView=0;
            return;
        }
        if (Now>=NextFireView)
        {
            NextFireView=Now+0.35f;
            auto Camera=Gameplay::GetPlayerCameraManager(0);
            auto Clock=FInGameTime::Now().GetClockTime();
            float Hour=Clock.Hour+Clock.Minute/60.0f;
            FireNightBlend=IsValid(Camera)?Math::Clamp(Hour>12?(Hour-18)/2:(7-Hour)/2,0.0f,1.0f):0.0f;
            if (FireNightBlend>0)
            {
                FireEye=Camera.CameraLocation;
                FireForward=Camera.CameraRotation.Vector();
            }
        }
        if (FireNightBlend>0) DistantFires.Update(FireEye,FireForward,Now,FireNightBlend);
        else if (DistantFires.NextScan>0) DistantFires.Reset();
        VRFireScanSerial=DistantFires.ScanSerial;
    }
    UPROPERTY() FGothicVRWakeLedger RisingWake;
    UPROPERTY() FGothicVRBladeContact BladeCandidate;
    UPROPERTY() FGothicVRBladeContact BladeReceipt;
    UPROPERTY() AGothicCharacter EntryTarget;
    UPROPERTY() FName EntryBone;
    UPROPERTY() FVector EntryLocalPoint;
    int EntrySwing=-1;
    float EntryDrawn=-1;
    UPROPERTY() int EntriesShown=0;

    UFUNCTION(BlueprintPure)
    bool HasVRBladeEntry(AActor Target,int Swing) const
    {
        return IsValid(Target) && Target==EntryTarget && Swing==EntrySwing;
    }

    UFUNCTION(BlueprintCallable)
    void ReportVRBladeEntryDrawn(AActor Target,int Swing)
    {
        if (HasVRBladeEntry(Target,Swing) && EntryDrawn<0) {
            EntryDrawn=GetGameTimeSinceCreation(); EntriesShown++;
        }
    }
    UPROPERTY() FName BladeLodgeBone;
    UPROPERTY() FVector BladeLodgeLocalPoint;
    UPROPERTY() FVector BladeLodgeLocalNormal;
    int RisingDamageCalls=0;
    float RisingHPBefore=-1;
    float RisingHPAfter=-1;
    bool RisingHitDuringExit=false;
    UFUNCTION() void ClearEmbeddedBody()
    {
        EmbeddedArrows.Tick(this,true);
        EmbeddedBody=nullptr;
    }
    UPROPERTY(DefaultComponent, RootComponent) USceneComponent Root;
    UPROPERTY(DefaultComponent) UPhysicsHandleComponent LeftHandle;
    UPROPERTY(DefaultComponent) UPhysicsHandleComponent RightHandle;
    // Stop is a native, reflected zero-parameter method. This private timeline
    // has no tracks, never plays, and is used only from this actor's Tick.
    UPROPERTY(DefaultComponent) UTimelineComponent GrassDispatchSignal;
    default GrassDispatchSignal.bAutoActivate = false;
    UPROPERTY(DefaultComponent) UPostProcessComponent SwimVision;
    default SwimVision.bUnbound = true;
    default SwimVision.BlendRadius = 0.0f;
    default SwimVision.bEnabled = false;
    default SwimVision.Priority = 12.0f;
    default SwimVision.BlendWeight = 0.0f;
    default SwimVision.Settings.bOverride_ColorGain = true;
    default SwimVision.Settings.ColorGain = FVector4(0.40f, 0.76f, 0.93f, 1.0f);
    default SwimVision.Settings.bOverride_ColorOffset = true;
    default SwimVision.Settings.ColorOffset = FVector4(0.0f, 0.020f, 0.036f, 0.0f);
    default SwimVision.Settings.bOverride_ColorSaturation = true;
    default SwimVision.Settings.ColorSaturation = FVector4(0.82f, 0.86f, 0.90f, 1.0f);
    default bNeverApplyTickOptimizations = true;

    UPROPERTY() AGothicCharacter Hero;
    UPROPERTY() FGothicVRLocomotion VRLocomotion;
    UPROPERTY() bool VRRolling=false;

    UFUNCTION(BlueprintCallable)
    bool VRCanRoll() const
    {
        return OwnerWorldAvailable() && Hero.HasGameplayTag(GameplayTag::Skill_Acrobatics_Trained);
    }

    UFUNCTION(BlueprintCallable)
    void QueueVRRoll(FVector WorldDirection)
    {
        if (!Enabled || VRRolling || VRLocomotion.RollRequested || VRLocomotion.Pending!=nullptr) return;
        VRLocomotion.Direction=WorldDirection.GetSafeNormal2D();
        VRLocomotion.RollRequested=!VRLocomotion.Direction.IsNearlyZero();
    }

    UFUNCTION(BlueprintCallable)
    void QueueVRSprint(bool Pressed)
    {
        VRLocomotion.Sprint=Pressed && (Enabled || WheelMovement);
    }

    UFUNCTION()
    void OnVRRollMontage(UAnimMontage Clip)
    {
        if (IsValid(Clip) && !IsValid(VRLocomotion.Montage) && Clip.GetName().ToString().Contains("_Roll_"))
            VRLocomotion.Montage=Clip;
    }

    UPROPERTY() UWeaponDefinition LastVRWeapon;
    int WeaponCommand = 0;
    UPROPERTY() UAnimMontage WeaponUnequip;
    float WeaponWaitUntil = 0;
    UPROPERTY() bool VRFistsDrawn = false;

    UFUNCTION(BlueprintCallable)
    void QueueVRWeaponCommand(int Command)
    {
        if (Command < 1 || Command > 4) return;
        WeaponUnequip = nullptr;
        WeaponCommand = Command;
    }

    void UpdateWeaponToggle()
    {
        auto Carry = Hero.CarryComponent;
        VRFistsDrawn = IsValid(Carry) && Hero.HasDrawnFists();
        if (IsValid(Carry))
        {
            auto Current = Cast<UWeaponDefinition>(Carry.EquippedItemDefinition);
            if (IsValid(Current) && Current != LastVRWeapon && !VRFistsDrawn && Hero.HasDrawnWeapon()) LastVRWeapon = Current;
        }
        if (WeaponCommand == 0) return;
        int Command = WeaponCommand;
        WeaponCommand = 0;
        if (InteractionOwnsMovement || Hero.IsInConversation() || Hero.IsDefeated() || Gameplay::IsGamePaused() || !IsValid(Carry))
        {
            WeaponUnequip = nullptr;
            return;
        }
        // Build106 clears the bow's drawn flag well before its unequip montage ends.
        // Keep one draw request until that clip ends. Never spam EquipItem each tick.
        if (IsValid(WeaponUnequip))
        {
            auto Current = Hero.GetCurrentMontage();
            if (Current == WeaponUnequip && GetGameTimeSinceCreation() < WeaponWaitUntil)
            {
                WeaponCommand = 1;
                return;
            }
            WeaponUnequip = nullptr;
            if (IsValid(Current) || GetGameTimeSinceCreation() >= WeaponWaitUntil) return;
        }
        bool Drawn = Hero.HasDrawnWeapon() || Hero.HasDrawnTorch() || Hero.HasDrawnMagicSpell() || VRFistsDrawn;
        if (Command == 4) Command = Drawn ? 3 : 1;
        if (Command == 1 && !Drawn)
        {
            auto Clip = Hero.GetCurrentMontage();
            if (IsValid(Clip) && Clip.GetName().ToString().Contains("_Unequip"))
            {
                WeaponUnequip = Clip;
                WeaponWaitUntil = GetGameTimeSinceCreation() + 4.0f;
                WeaponCommand = 1;
                return;
            }
        }
        auto ASC = Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(ASC)) return;
        if (Command == 3)
        {
            if (Drawn) ASC.TryActivateAbilityByClass(UGameplayAbilityShelveWeapon::StaticClass());
            return;
        }
        auto Slots = DataModule::GetContainerDataModule(Hero);
        auto Inventory = Hero.GetInventory();
        if (Command == 2)
        {
            if (!Drawn || !IsValid(Slots) || !IsValid(Inventory)) return;
            // Equipped quickbar slots 0 and 1 identify the two actual loadout weapons.
            // Spells and bare fists return to the equipped melee slot.
            EInventoryTypes Kind = Hero.HasDrawnMeleeWeapon() && !VRFistsDrawn ? EInventoryTypes::RangedSlot : EInventoryTypes::MeleeSlot;
            const auto& Items = Slots.GetItemsInConst(Kind);
            for (const auto& Item : Items)
            {
                if (Item.m_SlotData.m_ItemCount > 0 && Item.m_SlotData.m_ItemDefinition.Get() != nullptr)
                {
                    Inventory.EquipItem(Kind, Item.m_Id);
                    return;
                }
            }
            return;
        }
        if (Drawn) return;
        if (IsValid(LastVRWeapon) && IsValid(Slots) && IsValid(Inventory))
        {
            for (int Kind = 3; Kind <= 5; Kind++)
            {
                const auto& Items = Slots.GetItemsInConst(EInventoryTypes(Kind));
                for (const auto& Item : Items)
                {
                    if (Item.m_SlotData.m_ItemCount > 0 && Item.m_SlotData.m_ItemDefinition.Get() == LastVRWeapon.Class)
                    {
                        Inventory.EquipItem(EInventoryTypes(Kind), Item.m_Id);
                        return;
                    }
                }
            }
        }
        ASC.TryActivateAbilityByClass(UGameplayAbilityEquipWeaponAuto::StaticClass());
    }
    UPROPERTY() AActor FocusNameTarget;
    UPROPERTY() UTextBlock FocusNameOutput;
    UPROPERTY() UTextBlock FocusStyledOutput;
    UPROPERTY() UFont FocusTypeface;
    UPROPERTY() TArray<UTextBlock> FocusNameSources;
    UPROPERTY() int FocusNameResult = 0;
    UPROPERTY() int FocusDuplicateMask = 0;
    UPROPERTY() bool FocusNameChanged = false;
    UPROPERTY() bool FocusCanInteract = false;
    int FocusNameRequest = 0;

    // Lua submits references only. Native FText and the interaction interface
    // stay in the game Tick, including localized/custom item names.
    UFUNCTION()
    void QueueFocusName(int Request, AActor Target, UTextBlock Output, UFont Typeface = nullptr)
    {
        FocusNameTarget = Target; FocusNameOutput = Output; FocusNameRequest = Request;
        FocusTypeface = Typeface;
        FocusNameSources.Empty();
    }

    UFUNCTION()
    void QueueFocusSource(int Request, UTextBlock Source)
    {
        if (Request == FocusNameRequest && Request > 0 && IsValid(Source) &&
            Source != FocusNameOutput && FocusNameSources.Num() < 16) FocusNameSources.Add(Source);
    }

    void ResolveFocusName()
    {
        int Request = FocusNameRequest;
        FocusNameRequest = 0;
        FocusNameResult = -Request;
        FocusNameChanged = false;
        FocusCanInteract = false;
        FocusDuplicateMask = 0;
        if (IsValid(FocusNameTarget) && IsValid(FocusNameOutput) && FocusNameTarget.GetWorld() == Hero.GetWorld())
        {
            auto Character = Cast<AGothicCharacter>(FocusNameTarget);
            auto Interaction = UInteractiveComponent::Get(FocusNameTarget);
            FText DisplayLabel;
            if (IsValid(Character)) DisplayLabel = Character.GetCharacterDisplayName();
            else if (IsValid(Interaction)) DisplayLabel = Interaction.DisplayName();
            FString Value = DisplayLabel.ToString();
            if (Value.IsEmpty() || Value=="<MISSING STRING TABLE ENTRY>")
            {
                auto Item=Cast<AItemVisualWorld>(FocusNameTarget);
                if (IsValid(Item) && IsValid(Item.GetItemDefinition())) {
                    DisplayLabel=Item.GetItemDefinition().m_Name;
                    Value=DisplayLabel.ToString();
                }
            }
            if (!Value.IsEmpty() && Value!="<MISSING STRING TABLE ENTRY>")
            {
                bool NewOutput=FocusStyledOutput!=FocusNameOutput;
                bool Foreign=GetVRWorldItemAccess(Hero,FocusNameTarget)==1;
                bool Recolor=NewOutput || Foreign!=FocusForeignItem;
                if (NewOutput)
                {
                    FSlateFontInfo FontInfo = FocusNameOutput.Font;
                    if (IsValid(FocusTypeface)) { FontInfo.FontObject = FocusTypeface; FontInfo.TypefaceFontName = n"Default"; }
                    FontInfo.OutlineSettings.OutlineSize = 2;
                    FontInfo.OutlineSettings.OutlineColor = FLinearColor::Black;
                    FocusNameOutput.SetFont(FontInfo);
                    FocusNameOutput.SetShadowColorAndOpacity(FLinearColor::Black);
                    FocusNameOutput.SetShadowOffset(FVector2D(1.0, 2.0));
                    FocusStyledOutput = FocusNameOutput;
                }
                if (Recolor) {
                    FocusNameOutput.SetColorAndOpacity(Foreign ? FLinearColor(1.0f,0.12f,0.08f,1.0f) :
                        FLinearColor(1.0f,0.96f,0.86f,1.0f));
                    FocusForeignItem=Foreign;
                }
                bool TextChanged=FocusNameOutput.GetText().ToString()!=Value;
                if (TextChanged) FocusNameOutput.SetText(DisplayLabel);
                FocusNameChanged=TextChanged || Recolor;
                for (int i = 0; i < FocusNameSources.Num(); i++)
                {
                    auto Source = FocusNameSources[i];
                    if (IsValid(Source) && Source.GetText().ToString() == Value) FocusDuplicateMask |= (1 << i);
                }
                auto Sensor = UInteractSensor::Get(Hero);
                FocusCanInteract = IsValid(Sensor) && Sensor.GetNearestInteraction() == FocusNameTarget &&
                    !Hero.IsDefeated() && !Hero.IsInConversation() && Sensor.CanInteract() &&
                    (!IsValid(Interaction) || (!Interaction.GetForceDisableUI() && !Interaction.GetForceDisableInteraction() &&
                    Interaction.IsUsable() && !Interaction.IsBeingUsed()));
                FocusNameResult = Request;
            }
        }
        QueueFocusName(0, nullptr, nullptr);
    }
    UPROPERTY() FVRLuteAudience LuteAudience;

    UFUNCTION(BlueprintCallable)
    void SetVRLuteAudience(AGothicCharacter Musician, bool Playing, bool Hold = false)
    {
        if (Musician != Hero) return;
        LuteAudience.Requested = Playing || Hold;
        LuteAudience.Pulse = Playing || Hold;
        LuteAudience.CheerAudible = Playing;
    }

    UFUNCTION(BlueprintPure)
    int GetVRLuteListenerCount() const { return LuteAudience.Listeners.Num(); }

    UFUNCTION(BlueprintPure)
    int GetVRLuteNearbyCount() const { return LuteAudience.LastNearby; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteClapCount() const
    {
        int Count = 0;
        for (int I = 0; I < LuteAudience.Listeners.Num(); I++)
        {
            if (LuteAudience.Listeners[I].Playing) Count += 1;
        }
        return Count;
    }

    UFUNCTION(BlueprintPure)
    int GetVRLuteCheerCount() const { return LuteAudience.Chorus.Accepted; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteReleasedCount() const { return LuteAudience.Released; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteJoinedTotal() const { return LuteAudience.Joined; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteClapStartTotal() const { return LuteAudience.DirectClips; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteVoiceAttempts() const { return LuteAudience.Chorus.Attempts; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteVoiceMissing() const { return LuteAudience.Chorus.Missing; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteVoiceRejected() const { return LuteAudience.Chorus.Rejected; }

    UFUNCTION(BlueprintPure)
    int GetVRLuteVoiceSpoken() const { return LuteAudience.Chorus.Spoken; }

    UPROPERTY() FVRWoodCache LocalWood;
    UPROPERTY() FName VRWoodMesh;
    UPROPERTY() bool VRWoodApproximate = false;
    UPROPERTY() int VRWoodInstance = -1;
    UPROPERTY() UStaticMeshComponent LastWoodPart;

    UFUNCTION(BlueprintCallable)
    void SetVRFoliageOwnerClass(TSubclassOf<AActor> OwnerClass)
    {
        if (LocalWood.FoliageClass == OwnerClass) return;
        LocalWood.Clear();
        LocalWood.FoliageClass = OwnerClass;
    }

    UFUNCTION(BlueprintCallable)
    int GetVRWoodCount() const
    {
        return LocalWood.Stems.Num()+LocalWood.ActiveProps;
    }

    UFUNCTION(BlueprintPure)
    bool IsVRYardTreeReady() const
    {
        return IsValid(LocalWood.YardTree) && IsValid(LocalWood.YardTree.StaticMesh);
    }

    UFUNCTION(BlueprintCallable)
    bool SweepVRWood(FVector From, FVector To, float Radius, float Limit, FHitResult&out Hit)
    {
        if (GetVRWoodCount() == 0 || !OwnerWorldAvailable()) return false;
        bool Approximate;
        int InstanceIndex;
        if (!LocalWood.Sweep(From, To, Radius, Limit, Hit, Approximate, InstanceIndex)) return false;
        auto Part = Cast<UStaticMeshComponent>(Hit.GetComponent());
        if (Part != LastWoodPart && IsValid(Part) && IsValid(Part.StaticMesh))
        {
            LastWoodPart = Part;
            VRWoodMesh = Part.StaticMesh.Name;
        }
        VRWoodApproximate = Approximate;
        VRWoodInstance = InstanceIndex;
        return true;
    }
    UPROPERTY() TArray<FGothicVRBowFlight> BowFlights;
    UPROPERTY() int BowDamageMatches = 0;
    UPROPERTY() FString BowDamageMatch = "none";
    UPROPERTY() float BowDamageDraw = 0.0f;
    UPROPERTY() int BowFinishRequests = 0;
    UPROPERTY() FName LastBowContactArrow;
    UPROPERTY() FName LastBowContactActor;
    UPROPERTY() float LastBowContactTime = -1.0f;
    UPROPERTY() FName LastBowDamageArrow;
    UPROPERTY() FName LastBowDamageActor;

    UPROPERTY() int BowReleaseSerial = 0;
    UPROPERTY() FGothicVRCrossbowShot VRCrossbow;

    UFUNCTION(BlueprintCallable)
    bool IsVRReleasedCrossbowBolt(AActor Actor) const
    {
        if (!IsValid(Actor)) return false;
        if (Actor == VRCrossbow.LastLaunched) return true;
        for (auto Flight : VRCrossbow.Flying)
            if (Flight.Bolt == Actor) return true;
        return false;
    }

    UFUNCTION(BlueprintCallable)
    bool IsVRCrossbowRailPending(int Serial) const
    {
        return Serial == VRCrossbow.Serial && (VRCrossbow.Phase == 1 || VRCrossbow.Phase == 2);
    }

    UFUNCTION(BlueprintCallable)
    bool IsVRWaitingCrossbowBolt(AActor Actor) const
    {
        return IsValid(Actor) && VRCrossbow.Phase == 2 && Actor == VRCrossbow.Current.Bolt;
    }

    UFUNCTION(BlueprintCallable)
    bool WasVRCrossbowReleaseIssued(int Serial) const
    {
        return Serial > 0 && VRCrossbow.IssuedSerial == Serial;
    }

    UFUNCTION(BlueprintCallable)
    int QueueVRCrossbowShot(AGothicCharacter Shooter, UCrossbowComponent EquippedCrossbow, FVector Muzzle, FVector Forward, USceneComponent PresentedRail, FVector LocalNock, int StateAtTrigger = -1)
    {
        if (!Ready() || Shooter != Hero || Hero.IsDefeated() || Hero.IsInConversation() || InteractionOwnsMovement) return 0;
        if (!IsValid(PresentedRail) || PresentedRail.GetWorld() != Hero.GetWorld()) return 0;
        int Request = VRCrossbow.Arm(Hero, EquippedCrossbow, Muzzle, Forward, GetGameTimeSinceCreation());
        if (Request > 0)
        {
            VRCrossbow.PresentedRail = PresentedRail;
            VRCrossbow.LocalNock = LocalNock;
            VRCrossbow.StateAtTrigger = StateAtTrigger;
            if (StateAtTrigger == int(EArcheryState::BowInHandNotchedRelaxed))
                VRCrossbow.NockedAtTrigger = EquippedCrossbow.GetCurrentArrow();
        }
        return Request;
    }

    UFUNCTION(BlueprintCallable)
    int PrimeVRCrossbow(AGothicCharacter Shooter, UCrossbowComponent EquippedCrossbow)
    {
        if (!Ready() || Shooter != Hero || Hero.IsDefeated() || Hero.IsInConversation() || InteractionOwnsMovement) return 0;
        return VRCrossbow.Arm(Hero, EquippedCrossbow, Hero.GetActorLocation(), Hero.GetActorForwardVector(), GetGameTimeSinceCreation(), true);
    }

    UFUNCTION(BlueprintCallable)
    void CancelVRCrossbowShot(AGothicCharacter Shooter, int Serial)
    {
        if (Shooter == Hero && Serial == VRCrossbow.Serial && (VRCrossbow.Phase == 1 || VRCrossbow.Phase == 3))
            VRCrossbow.Close("cancelled");
    }

    UFUNCTION(BlueprintCallable)
    int GetVRCrossbowPhase(int Serial) const
    {
        return Serial == VRCrossbow.Serial ? VRCrossbow.Phase : 0;
    }
    UPROPERTY() float BowMontageAfterRelease = -1.0f;
    UPROPERTY() float BowCommandAfterRelease = -1.0f;
    UPROPERTY() UBowComponent QueuedBowComponent;
    UPROPERTY() AArrowVisual QueuedBowArrow;
    bool BowCommandAccepted = false;
    UPROPERTY() UWeaponDefinition BowReleaseWeapon;
    UPROPERTY() UAnimInstance BowReleaseAnim;
    UPROPERTY() UAnimMontage BowReleaseMontage;
    float BowReleaseAt = -1.0f;
    float BowNormalRate = 0.0f;
    float BowFastRate = 0.0f;
    bool BowReleaseDone = false;

    // Lua arms a short window for a *committed* physical shot. No input,
    // projectile launch or inventory action is performed by this lease.
    UFUNCTION(BlueprintCallable)
    int ArmVRBowRelease(AGothicCharacter Shooter, UWeaponDefinition Weapon)
    {
        if (!Ready() || Shooter != Hero || !IsValid(Weapon) || IsValid(BowReleaseWeapon)) return 0;
        BowReleaseWeapon = Weapon;
        BowReleaseAt = GetGameTimeSinceCreation();
        BowReleaseDone = false;
        BowMontageAfterRelease = -1.0f;
        BowCommandAfterRelease = -1.0f;
        BowCommandAccepted = false;
        BowReleaseSerial += 1;
        return BowReleaseSerial;
    }

    bool CanReleaseNockedVRArrow(UBowComponent Bow, AArrowVisual Arrow) const
    {
        if (!Ready() || Hero.IsDefeated() || Hero.IsInConversation() || InteractionOwnsMovement ||
            !IsValid(Bow) || Bow.GetOwner() != Hero || !IsValid(Arrow) || Arrow.GetWorld() != GetWorld() ||
            Bow.GetCurrentArrow() != Arrow || Bow.IsAiming() || Bow.IsNotchingArrowOntoBow() || Bow.IsWaitingToFinishRelease()) return false;
        auto Carry = Hero.GetCarryComponent();
        auto Visual = Bow.GetBowOrCrossbowWeapon();
        if (!IsValid(Carry) || !IsValid(Visual) || Carry.GetItemVisual() != Visual ||
            Carry.GetEquippedItemDefinition() != BowReleaseWeapon || !IsValid(Arrow.m_MovementComp) ||
            Arrow.m_MovementComp.Velocity.SizeSquared() > 100.0f) return false;
        auto Parent = Arrow.GetAttachParentActor();
        if (Parent == Hero || Parent == Visual) return true;
        auto ArrowOwner = Arrow.GetOwner();
        return !IsValid(Parent) && (ArrowOwner == Hero || ArrowOwner == Visual) &&
            (Arrow.GetActorLocation()-Visual.GetActorLocation()).SizeSquared() <= 10000.0f;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRNockedRelease(int Serial, UBowComponent Bow, AArrowVisual Arrow)
    {
        if (Serial != BowReleaseSerial || BowReleaseDone || BowCommandAccepted ||
            BowReleaseAt < 0.0f || !CanReleaseNockedVRArrow(Bow,Arrow)) return false;
        BowCommandAccepted = true;
        QueuedBowComponent = Bow;
        QueuedBowArrow = Arrow;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    void FinishVRBowRelease(int Serial)
    {
        if (Serial == BowReleaseSerial) BowReleaseDone = true;
    }

    void ClearBowRelease()
    {
        if (IsValid(BowReleaseAnim) && IsValid(BowReleaseMontage) &&
            BowReleaseAnim.Montage_IsPlaying(BowReleaseMontage) &&
            Math::Abs(BowReleaseAnim.Montage_GetPlayRate(BowReleaseMontage) - BowFastRate) < 0.001f)
            BowReleaseAnim.Montage_SetPlayRate(BowReleaseMontage, BowNormalRate);
        BowReleaseWeapon = nullptr;
        BowReleaseAnim = nullptr;
        BowReleaseMontage = nullptr;
        QueuedBowArrow = nullptr;
        QueuedBowComponent = nullptr;
        BowReleaseAt = -1.0f;
    }

    void BowReleaseTick()
    {
        if (BowReleaseAt < 0.0f) return;
        float Elapsed = GetGameTimeSinceCreation() - BowReleaseAt;
        auto Carry = Hero.GetCarryComponent();
        if (BowReleaseDone || Elapsed > 0.48f || InteractionOwnsMovement || Hero.IsInConversation() ||
            !IsValid(Carry) || Carry.GetEquippedItemDefinition() != BowReleaseWeapon || !IsValid(Hero.Mesh))
        {
            ClearBowRelease();
            return;
        }
        if (BowCommandAccepted && BowCommandAfterRelease < 0.0f)
        {
            auto Bow = QueuedBowComponent;
            auto Arrow = QueuedBowArrow;
            QueuedBowComponent = nullptr;
            QueuedBowArrow = nullptr;
            if (Elapsed > 0.12f || !CanReleaseNockedVRArrow(Bow,Arrow))
            {
                ClearBowRelease();
                return;
            }
            // 251 recorded BowInHandNotchedRelaxed -> WaitingToEnterQuickRelease
            // with the arrow already present, then ~0.25s before the montage.
            // Enter its stock quick-shot state once, directly from the confirmed
            // nocked state. Only the stock release notify launches/debits.
            BowCommandAfterRelease = Elapsed;
            Bow.ChangeState(EArcheryState::QuickReleaseBowString);
        }
        auto Anim = Hero.Mesh.GetAnimInstance();
        auto Montage = Hero.GetCurrentMontage();
        if (IsValid(BowReleaseMontage))
        {
            if (Anim != BowReleaseAnim || Montage != BowReleaseMontage ||
                BowReleaseAnim.Montage_GetPosition(BowReleaseMontage) > 0.47f)
                ClearBowRelease();
            return;
        }
        if (!IsValid(Anim) || !IsValid(Montage)) return;
        FName MontageName = Montage.Name;
        if (MontageName != n"Man_Bow_N_QuickShootReload_AnimMontage" && MontageName != n"Man_Bow_STL_QuickShootReload_AnimMontage" &&
            MontageName != n"Man_Bow_N_ShootReload_AnimMontage" && MontageName != n"Man_Bow_STL_ShootReload_AnimMontage") return;
        // Ignore an old reload or blend-out left over from an earlier shot.
        if (!Anim.Montage_IsPlaying(Montage) || Anim.Montage_GetPosition(Montage) > 0.15f) return;
        float Rate = Anim.Montage_GetPlayRate(Montage);
        if (Rate <= 0.0f || Rate > 2.0f) return;
        BowReleaseAnim = Anim;
        BowReleaseMontage = Montage;
        BowNormalRate = Rate;
        BowFastRate = Rate * 3.0f;
        BowMontageAfterRelease = Elapsed;
        // Advance normal animation time: all stock notifies are traversed in order.
        Anim.Montage_SetPlayRate(Montage, BowFastRate);
    }

    // Lua can outlive an unloaded bank, a weapon swap or an entire world.
    // Keep asset references on this world's reflected actor. Emitters belong
    // to the current visual only and retain the original spatial placement.
    UPROPERTY() UFMODEvent VRBowPullEvent;
    UPROPERTY() UFMODEvent VRBowShootEvent;

    UFUNCTION(BlueprintCallable)
    bool PrepareVRBowAudio(AGothicCharacter Shooter)
    {
        if (!Ready() || Shooter != Hero) return false;
        if (!IsValid(VRBowPullEvent))
            VRBowPullEvent=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Combat/Ranged/SFX_COMBAT_Ranged_Bow_Pull.SFX_COMBAT_Ranged_Bow_Pull"));
        if (!IsValid(VRBowShootEvent))
            VRBowShootEvent=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Combat/Ranged/SFX_COMBAT_Ranged_Bow_Shoot.SFX_COMBAT_Ranged_Bow_Shoot"));
        return IsValid(VRBowPullEvent) && IsValid(VRBowShootEvent);
    }

    UFUNCTION(BlueprintCallable)
    bool PlayVRBowNote(AGothicCharacter Shooter, USceneComponent Visual, FVector Point, bool Pull)
    {
        if (!Ready() || Shooter != Hero || !IsValid(Visual) || Visual.GetWorld()!=GetWorld() ||
            !IsValid(Visual.GetOwner()) || Visual.GetOwner().IsActorBeingDestroyed()) return false;
        auto Event=Pull ? VRBowPullEvent : VRBowShootEvent;
        if (!IsValid(Event)) return false;
        auto Sound=FMODBlueprint::PlayEventAttached(Event,Visual,n"None",Point,EAttachLocation::KeepWorldPosition,true,true,true);
        return IsValid(Sound);
    }

    UFUNCTION(BlueprintCallable)
    bool GetVRBowAimAssist(AArrowVisual Arrow) const
    {
        return IsValid(Arrow) && Arrow.GetWorld() == GetWorld() &&
            Arrow.m_AimingAssistanceData.m_enableAimingAssistance;
    }

    UFUNCTION(BlueprintCallable)
    bool SetVRBowAimAssist(AArrowVisual Arrow, bool EnabledAssist)
    {
        if (!IsValid(Arrow) || Arrow.GetWorld() != GetWorld()) return false;
        bool Previous = Arrow.m_AimingAssistanceData.m_enableAimingAssistance;
        if (Previous != EnabledAssist)
            Arrow.m_AimingAssistanceData.m_enableAimingAssistance = EnabledAssist;
        return Previous;
    }

    UFUNCTION(BlueprintCallable)
    bool RememberBowFlight(AGothicCharacter Shooter, AArrowVisual Arrow, UWeaponDefinition Weapon, float Draw)
    {
        if (!Ready() || Shooter != Hero || !IsValid(Arrow) || Arrow.GetWorld() != GetWorld() ||
            !IsValid(Weapon) || !Weapon.GetItemType().MatchesTag(GameplayTag::Item_Weapon_Bow)) return false;
        float Now = GetGameTimeSinceCreation();
        for (int I = BowFlights.Num() - 1; I >= 0; I--)
        {
            if (BowFlights[I].Expires < Now || !IsValid(BowFlights[I].Arrow) || BowFlights[I].Arrow == Arrow)
                BowFlights.RemoveAt(I);
        }
        if (BowFlights.Num() >= 12) BowFlights.RemoveAt(0);
        FGothicVRBowFlight Flight;
        Flight.Arrow = Arrow;
        Flight.Weapon = Weapon;
        Flight.Draw = Math::Clamp(Draw, 0.0f, 1.0f);
        Flight.Expires = Now + 12.0f;
        BowFlights.Add(Flight);
        return true;
    }

    void TryBowFinish(AActor HitActor)
    {
        auto Victim = Cast<AGothicCharacter>(HitActor);
        if (IsValid(Victim) && Finishable(Victim) && QueueFinisher(Hero, Victim, true) == 1)
        {
            ObserveProneProjectile(Victim,true);
            BowFinishRequests += 1;
        }
    }

    // The engine can query attachment or bounce even when a defeated character
    // receives no damage execution. Count the first actual contact once. Keep
    // the flight until GAS has also had a chance to read its physical draw.
    void ObserveBowContact(AArrowVisual Arrow, AActor HitActor)
    {
        if (BowFlights.IsEmpty() || !Ready() || !IsValid(Arrow) || !IsValid(HitActor) ||
            Arrow.GetWorld() != GetWorld() || HitActor.GetWorld() != GetWorld() || HitActor == Hero) return;
        float Now = GetGameTimeSinceCreation();
        for (int I = 0; I < BowFlights.Num(); I++)
        {
            if (BowFlights[I].Arrow != Arrow || BowFlights[I].ContactSeen || BowFlights[I].Expires < Now) continue;
            BowFlights[I].ContactSeen = true;
            BowFlights[I].ContactTarget = HitActor;
            BowFlights[I].ContactUntil = Now + 0.20f;
            LastBowContactArrow = Arrow.Name;
            LastBowContactActor = HitActor.Name;
            LastBowContactTime = Now;
            TryBowFinish(HitActor);
            return;
        }
    }

    // A post-damage bounce can see an opponent knocked down by this very
    // bolt. Share one first-contact decision between GAS and the hit hooks.
    void ObserveCrossbowContact(AArrowVisual Bolt, AActor HitActor)
    {
        if (!IsValid(Bolt) || !IsValid(HitActor) || HitActor == Hero || !Ready() ||
            HitActor.GetWorld() != GetWorld() || Bolt.GetWorld() != GetWorld()) return;
        float Now = GetGameTimeSinceCreation();
        if (VRCrossbow.Phase == 2 && VRCrossbow.Current.Bolt == Bolt)
        {
            if (VRCrossbow.Current.ContactSeen || Now > VRCrossbow.Deadline) return;
            VRCrossbow.Current.ContactSeen = true;
            VRCrossbow.Current.ContactTarget = HitActor;
            VRCrossbow.Current.ContactUntil = Now + 0.20f;
            RecordBoltImpact(VRCrossbow.Current.ShotSerial, HitActor, Now);
            return;
        }
        for (int I = 0; I < VRCrossbow.Flying.Num(); I++)
        {
            if (VRCrossbow.Flying[I].Bolt != Bolt) continue;
            if (VRCrossbow.Flying[I].ContactSeen || Now > VRCrossbow.Flying[I].Until) return;
            VRCrossbow.Flying[I].ContactSeen = true;
            VRCrossbow.Flying[I].ContactTarget = HitActor;
            VRCrossbow.Flying[I].ContactUntil = Now + 0.20f;
            RecordBoltImpact(VRCrossbow.Flying[I].ShotSerial, HitActor, Now);
            return;
        }
    }

    void RecordBoltImpact(int Serial, AActor HitActor, float Now)
    {
        VRCrossbow.LastContactSerial = Serial;
        VRCrossbow.LastContactActor = HitActor.GetName();
        VRCrossbow.LastContactTime = Now;
        TryBowFinish(HitActor);
    }

    bool ConsumeCrossbowDamage(UWeaponDefinition Weapon, AActor Causer, AActor Victim, const FHitResult&in Hit)
    {
        if (!Ready() || !IsValid(Victim) || Victim == Hero || Victim.GetWorld() != GetWorld()) return false;
        auto Exact = Cast<AArrowVisual>(Causer);
        auto Part = Hit.GetComponent();
        bool HasImpact = IsValid(Part) && Part.GetOwner() == Victim;
        if (IsValid(Part) && !HasImpact) return false;
        float Now = GetGameTimeSinceCreation();
        bool Current = VRCrossbow.Phase == 2 && Now <= VRCrossbow.Deadline &&
            VRCrossbow.Current.MatchesDamage(Weapon, Exact, Victim, HasImpact, Hit.ImpactPoint, Now);
        int Slot = -1;
        for (int I = 0; I < VRCrossbow.Flying.Num(); I++)
        {
            const auto& Flight = VRCrossbow.Flying[I];
            if (Now > Flight.Until || !Flight.MatchesDamage(Weapon, Exact, Victim, HasImpact, Hit.ImpactPoint, Now)) continue;
            if (Current || Slot >= 0) return false;
            Slot = I;
        }
        if (!Current && Slot < 0) return false;
        AArrowVisual Bolt = Current ? VRCrossbow.Current.Bolt : VRCrossbow.Flying[Slot].Bolt;
        if (Current) VRCrossbow.Current.DamageSeen = true;
        else VRCrossbow.Flying[Slot].DamageSeen = true;
        VRCrossbow.LastDamageSerial = Current ? VRCrossbow.Current.ShotSerial : VRCrossbow.Flying[Slot].ShotSerial;
        VRCrossbow.DamageMatches++;
        ObserveCrossbowContact(Bolt, Victim);
        return true;
    }

    float ResolveBowDraw(AGothicCharacter Shooter, UWeaponDefinition Weapon, AActor Causer,
                         AActor Target, const FHitResult&in Hit, float Original)
    {
        if (Shooter != Hero || BowFlights.IsEmpty() || !Ready()) return Original;
        int Candidate = -1;
        int Nearby = 0;
        bool Exact = false;
        auto Part = Hit.GetComponent();
        bool HasImpact = IsValid(Part) && Part.GetOwner() == Target;
        auto Projectile = Cast<AArrowVisual>(Causer);
        float Now = GetGameTimeSinceCreation();
        for (int I = 0; I < BowFlights.Num(); I++)
        {
            auto Flight = BowFlights[I];
            if (Flight.Weapon != Weapon || Flight.Expires < Now || !IsValid(Flight.Arrow) ||
                Flight.Arrow.GetWorld() != GetWorld()) continue;
            if (Flight.ContactSeen && (Flight.ContactTarget != Target || Now > Flight.ContactUntil)) continue;
            if (Flight.Arrow == Causer) { Candidate = I; Exact = true; break; }
            if (HasImpact && !IsValid(Projectile) && (Flight.ContactSeen || (Flight.Arrow.GetVelocity().SizeSquared() > 10000.0f &&
                (Flight.Arrow.GetActorLocation() - Hit.ImpactPoint).SizeSquared() < 45.0f * 45.0f)))
            {
                Candidate = I;
                Nearby += 1;
            }
        }
        if (Candidate < 0 || (!Exact && Nearby != 1)) return Original;
        BowDamageDraw = BowFlights[Candidate].Draw;
        bool FirstContact = !BowFlights[Candidate].ContactSeen;
        LastBowDamageArrow = BowFlights[Candidate].Arrow.Name;
        LastBowDamageActor = Target.Name;
        BowFlights.RemoveAt(Candidate);
        // Before Super::Execute: a hit on a standing opponent can knock them
        // down normally, but cannot also count as a subsequent finishing shot.
        if (FirstContact) TryBowFinish(Target);
        BowDamageMatch = Exact ? "projectile" : "unique_moving_arrow_at_impact";
        BowDamageMatches += 1;
        return BowDamageDraw;
    }
    UPROPERTY() AGothicCharacter ConsumeOwner;
    UPROPERTY() AItemVisualWorld ConsumeWorldItem;
    // Receipt survives cancellation and suspension. Lua must retire the world grip
    // even while the old actor's address is still visible to UObjectHook.
    UPROPERTY() int ConsumeWorldTransferred = 0;

    // Requests carry the player and the exact montage that owned the recipe screen.
    // This path also operates while a modal UI has suspended the combat subsystem.
    private UAnimMontage StationScreenMontage;
    private AGothicCharacter StationScreenOwner;
    private FGameplayTag StationScreenAction;
    private float StationScreenDeadline;
    UPROPERTY() int StationScreenResult = 0;

    UFUNCTION(BlueprintCallable)
    bool QueueVRStationScreen(AGothicCharacter Player, UAnimMontage Montage, int Station)
    {
        if (!OwnerWorldAvailable() || Player != Hero || !IsValid(Montage) || Station < 1 || Station > 3) return false;
        StationScreenAction = Station == 1 ? GameplayTag::Action_Crafting_Cook_Cauldron :
            (Station == 2 ? GameplayTag::Action_Crafting_Alchemy : GameplayTag::Action_Crafting_Cook_Pan);
        StationScreenMontage = Montage;
        StationScreenOwner = Player;
        StationScreenDeadline = GetGameTimeSinceCreation() + 0.25f;
        StationScreenResult = 1;
        return true;
    }

    void TickStationScreen()
    {
        if (StationScreenResult != 1) return;
        auto Clip = StationScreenMontage;
        auto Player = StationScreenOwner;
        StationScreenMontage = nullptr;
        StationScreenOwner = nullptr;
        StationScreenResult = -1;
        if (Player != Hero || !IsValid(Clip) || Hero.IsDead() || Hero.IsDefeated() ||
            GetGameTimeSinceCreation() > StationScreenDeadline || Hero.GetCurrentMontage() != Clip ||
            !Hero.CharacterState.HasGameplayTag(StationScreenAction)) return;
        auto Anim = Hero.Mesh.GetAnimInstance();
        if (!IsValid(Anim) || Anim.Montage_GetCurrentSection(Clip) != n"Idle") return;
        auto ASC = Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(ASC)) return;
        // GE_Player_Definition grants this exact native ability to the hero.
        FGameplayAbilitySpec Spec;
        if (!ASC.FindAbilitySpecFromClass(UGameplayAbilityCrafting::StaticClass(), Spec) || Spec.ActiveCount == 0) return;
        auto Current = Cast<UGameplayAbilityCrafting>(Spec.GetPrimaryInstance());
        if (!IsValid(Current) || Current.GetAvatarActorFromActorInfo() != Hero) return;
        // Use the ability's own station, recipe model and input delegates.
        // Do not send EnterEnd, craft an item, or push a second widget ourselves.
        FGameplayEventData Event;
        Event.EventTag = GameplayTag::Event_Anim_StartHud;
        Event.Instigator = Hero;
        StationScreenResult = 2;
        Current.EventAnimStartHud(Event);
    }
    UPROPERTY() TSubclassOf<UItemDefinition> ConsumeDefinition;
    UPROPERTY() int ConsumeSerial = 0;
    UPROPERTY() int ConsumeStatus = -1; // 0 pending, 1 accepted, 2 existing debit, -1 rejected
    bool ConsumeSeated = false;
    UPROPERTY() UAnimMontage ConsumeMontage;
    UPROPERTY() bool ConsumePlaying = false;
    UPROPERTY() FString ConsumeReason;
    UPROPERTY() float ConsumeSwampweedBefore = -1.0f;
    UPROPERTY() float ConsumeSwampweedAfter = -1.0f;
    float ConsumeSwampweedSampleAt = -1.0f;
    bool ConsumeCancelled = false;
    float ConsumeDeadline = 0.0f;
    float ConsumePlayRate = 1.0f;
    bool ConsumeFromWorld = false;
    int ConsumeBefore = 0;

    UPROPERTY() FVRPortablePipeState PortablePipe;
    UPROPERTY() AActor PendingPipeUse;
    UPROPERTY() AActor PendingPipePuff;
    float LastPipePuff=-10.0f;
    UPROPERTY() int VRPipePuffs=0;

    UFUNCTION(BlueprintCallable)
    AActor GetVRPipeFocus(AGothicCharacter Player)
    {
        return Ready() && Player==Hero ? GothicVRPortablePipe::Focus(Player) : nullptr;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRUsePipe(AGothicCharacter Player,AActor Station)
    {
        if (!IsValid(Station) || IsValid(PendingPipeUse) || GetVRPipeFocus(Player)!=Station) return false;
        PendingPipeUse=Station;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRCollectPipe(AGothicCharacter Player,AActor Station)
    {
        return GothicVRPortablePipe::Collect(this,Player,Station);
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRPlacePipe(AGothicCharacter Player,int Slot,FVector RequestedPoint)
    {
        return GothicVRPortablePipe::Place(this,Player,Slot,RequestedPoint);
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRPlaceBedroll(AGothicCharacter Player,int Slot,FVector RequestedPoint)
    {
        return GothicVRPortablePipe::PlaceBedroll(this,Player,Slot,RequestedPoint);
    }

    UFUNCTION(BlueprintPure)
    bool IsVRPaintEquipmentDrawn(AGothicCharacter Player) const
    {
        return IsValid(Player) && (Player.HasDrawnWeapon() || Player.HasDrawnFists() ||
            Player.HasDrawnMagicSpell() || Player.HasDrawnTorch());
    }

    UFUNCTION(BlueprintCallable)
    AActor GetVREaselFocus(AGothicCharacter Player)
    {
        return Ready() && Player==Hero ? GothicVRExtraStations::EaselFocus(Player) : nullptr;
    }
    UFUNCTION(BlueprintCallable)
    AActor GetVRExtraFocus(AGothicCharacter Player)
    {
        return Ready() && Player==Hero ? GothicVRExtraStations::Focus(Player) : nullptr;
    }
    UFUNCTION(BlueprintCallable)
    bool IsVRPan(AActor Station) { return IsValid(Station) && GothicVRExtraStations::IsPan(Station); }
    UFUNCTION(BlueprintCallable)
    FString GetVRCanvasKey(AActor Station) { return GothicVRExtraStations::CanvasKey(Station); }
    UFUNCTION(BlueprintCallable)
    bool VRCanvasHasSketch(AActor Station) const { return IsValid(Cast<AVRBridgeSketchStand>(Station)); }
    UFUNCTION(BlueprintCallable)
    UVRPaintingStorage GetVRPaintingStore() const { return UVRPaintingStorage::Get(); }
    UPROPERTY() UGothicVRHandDocument HandDocument;
    bool DocumentPausedTick=false;
    UFUNCTION(BlueprintCallable)
    UGothicVRHandDocument RequestVRHandDocument(AGothicCharacter Reader,TSubclassOf<UItemDefinition> Type,UInventorySlotData Row,int Id)
    {
        if(IsValid(HandDocument) || !IsValid(Reader) || Reader!=Hero || !IsValid(Row) || Id<0 || !Type.IsValid())return nullptr;
        auto D=Cast<UGothicVRHandDocument>(NewObject(this,UGothicVRHandDocument::StaticClass()));
        D.Player=Reader;D.Entry=Row;D.Container=Row.m_InventoryType;D.Id=Id;D.Type=Type;
        if(D.Count()<1)return nullptr;
        HandDocument=D;
        DocumentPausedTick=!GetTickableWhenPaused();
        if(DocumentPausedTick)SetTickableWhenPaused(true);
        return D;
    }
    void UpdateHandDocument()
    {
        auto D=HandDocument;
        if(!IsValid(D))return;
        if(!IsValid(D.Player) || D.Player!=Hero || D.Player.World!=World){D.Closing=true;D.FirstInk="";}
        if(!D.Closing || !D.FirstInk.IsEmpty()) D.Advance(this);
        if(D.Closing || D.Failed){
            D.ReleasePageRenderer();
            if(IsValid(D.Painting))D.Painting.CloseArt();
            D.Painting=nullptr;D.Sheet=nullptr;HandDocument=nullptr;
        }
        if(DocumentPausedTick && (D.Closing || D.Failed || (D.Ready && !Gameplay::IsGamePaused()))){
            SetTickableWhenPaused(false);DocumentPausedTick=false;
        }
    }
    UFUNCTION(BlueprintCallable)
    UGothicVREaselArt OpenVRPainting(AActor Player,USceneComponent Anchor,USceneComponent Left,USceneComponent Right,bool Viewing,bool Stationary,bool Inventory)
    {
        if (!IsValid(Player) || Player!=Hero || Player.World!=World) return nullptr;
        return UGothicVREaselArt.GetDefaultObject().OpenArt(Player,Anchor,Left,Right,Viewing,Stationary,Inventory);
    }
    UFUNCTION(BlueprintCallable)
    USceneComponent GetVRCanvasAnchor(AActor Station) { return GothicVRExtraStations::CanvasAnchor(Station); }
    UFUNCTION(BlueprintCallable)
    TArray<USceneComponent> GetVRNearbyCanvasAnchors(AGothicCharacter Player) { return GothicVRExtraStations::NearbyCanvases(Player); }
    UFUNCTION(BlueprintCallable)
    FString GetVRAnchorKey(USceneComponent Anchor) { return GothicVRExtraStations::AnchorKey(Anchor); }
    UPROPERTY() FVREaselPrompt CanvasPrompt;
    UFUNCTION(BlueprintCallable)
    void RequestVRCanvasPrompt(AActor Station,bool Editing,bool HandsBusy=false)
    {
        CanvasPrompt.Target=Cast<AVRPlacedEasel>(Station);
        CanvasPrompt.Editing=Editing;
        CanvasPrompt.HandsBusy=HandsBusy;
        CanvasPrompt.Until=GetGameTimeSinceCreation()+.35f;
    }
    UFUNCTION(BlueprintCallable)
    bool QueueVRUsePan(AGothicCharacter Player,AActor Station) { return GothicVRExtraStations::UsePan(this,Player,Station); }
    UFUNCTION(BlueprintCallable)
    bool QueueVRCollectExtra(AGothicCharacter Player,AActor Station) { return GothicVRExtraStations::Collect(this,Player,Station); }
    UFUNCTION(BlueprintCallable)
    bool QueueVRPlacePan(AGothicCharacter Player,int Slot,FVector Point) { return GothicVRPortablePipe::PlaceExtra(this,Player,Slot,Point,4); }
    UFUNCTION(BlueprintCallable)
    bool QueueVRPlaceEasel(AGothicCharacter Player,int Slot,FVector Point) { return GothicVRPortablePipe::PlaceExtra(this,Player,Slot,Point,5); }

    UFUNCTION(BlueprintCallable)
    bool QueueVRPlaceStool(AGothicCharacter Player,int Slot,FVector Point,int Style)
    {
        if (Style<1 || Style>4) return false;
        return GothicVRPortablePipe::PlaceExtra(this,Player,Slot,Point,7+Style);
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRPipePuff(AGothicCharacter Player,AActor Station)
    {
        if (!Ready() || Player!=Hero || !IsValid(Station) || Station.GetWorld()!=GetWorld() ||
            IsValid(PendingPipePuff) || GetGameTimeSinceCreation()-LastPipePuff<0.7f) return false;
        PendingPipePuff=Station;
        return true;
    }

    void ApplyPipePuff()
    {
        auto Station=PendingPipePuff;
        PendingPipePuff=nullptr;
        if (!IsValid(Station) || !IsValid(Hero.CharacterState) || Hero.IsDefeated() || Hero.IsInConversation()) return;
        // The player can own the stock interaction through GAS without an AI controller.
        auto PC=Gameplay::GetPlayerController(0);
        auto Clip=Hero.GetCurrentMontage();
        bool Smoking=IsValid(PC) && PC.GetViewTarget()==Station && IsValid(Clip) &&
            Clip.GetPathName().Contains("/WaterPipe/");
        auto AI=Hero.CharacterState.GetCharacterAI();
        if (!Smoking && IsValid(AI))
        {
            for (auto T : AI.GetActiveTasksOfClass(UAbilityTask_Interaction_Human_Smoke_Ground::StaticClass()))
            {
                auto Task=Cast<UAbilityTask_Interaction_Human_Smoke_Ground>(T);
                if (IsValid(Task) && Task.GetUsedActor()==Station) {Smoking=true;break;}
            }
        }
        if (!Smoking) return;
        auto ASC=Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(ASC)) return;
        // Use the effects and magnitudes of Green Novice without spending a joint
        // or interrupting the seated smoking interaction with a second montage.
        for (auto Effect : UItMi_Joint_01.GetDefaultObject().m_OnConsumeEffects)
        {
            auto Spec=ASC.MakeOutgoingSpec(Effect.m_Effect,1.0f,ASC.MakeEffectContext());
            for (auto Pair : Effect.m_Magnitudes)
                Spec.GetSpec().SetByCallerMagnitude(Pair.Key,Pair.Value);
            ASC.ApplyGameplayEffectSpecToSelf(Spec);
        }
        LastPipePuff=GetGameTimeSinceCreation();
        VRPipePuffs++;
    }

    float GetVRSwampweedLevel() const
    {
        if (!OwnerWorldAvailable()) return -1.0f;
        auto AbilityComponent = Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(AbilityComponent)) return -1.0f;
        auto Attribute = UAngelscriptAttributeSet::GetGameplayAttribute(UAttributeSet_Swampweed::StaticClass(), n"Swampweed");
        bool Success = false;
        float Value = AbilitySystem::GetFloatAttributeFromAbilitySystemComponent(AbilityComponent, Attribute, Success);
        return Success ? Value : -1.0f;
    }

    UFUNCTION(BlueprintCallable)
    int QueueVRConsumption(AGothicCharacter Player, TSubclassOf<UItemDefinition> Definition, AItemVisualWorld WorldItem, int Before, UAnimMontage Montage, bool WheelFood = false, bool Seated = false)
    {
        if (!Ready() || Player != Hero || Definition == nullptr || Before < 0 || ConsumeStatus == 0) return 0;
        ConsumeOwner = Player;
        ConsumeWorldItem = WorldItem;
        ConsumeFromWorld = WorldItem != nullptr;
        ConsumeDefinition = Definition;
        ConsumeSeated = Seated && VRSeated && WorldItem == nullptr;
        ConsumeMontage = Montage;
        ConsumePlayRate = WheelFood && WorldItem == nullptr ? 2.0f : 1.0f;
        ConsumePlaying = false;
        ConsumeCancelled = false;
        ConsumeDeadline = GetGameTimeSinceCreation() + 3.0f;
        ConsumeBefore = Before;
        ConsumeStatus = 0;
        ConsumeReason = "queued";
        ConsumeSwampweedBefore = -1.0f;
        ConsumeSwampweedAfter = -1.0f;
        ConsumeSwampweedSampleAt = -1.0f;
        ConsumeSerial += 1;
        return ConsumeSerial;
    }

    void ClearConsumeRequest(FString Reason = "runtime_suspended")
    {
        ConsumeReason = Reason;
        ConsumeOwner = nullptr;
        ConsumeWorldItem = nullptr;
        ConsumeDefinition = nullptr;
        ConsumeMontage = nullptr;
        ConsumeStatus = -1;
    }

    UFUNCTION(BlueprintCallable)
    void CancelVRConsumption(int Serial)
    {
        if (Serial == ConsumeSerial && ConsumeStatus == 0) ConsumeCancelled = true;
    }

    void DispatchConsumeOnce(AGothicCharacter Player, TSubclassOf<UItemDefinition> Definition, int Available)
    {
        // Enter terminal state before the gameplay call, including synchronous inventory notifications.
        ClearConsumeRequest("stock_changed");
        int Now = UGothicVRInventoryBridge.GetDefaultObject().CountVRItem(Player, Definition);
        if (Now == Available - 1) { ConsumeStatus = 2; ConsumeReason = "already_debited"; return; }
        if (Now != Available) return;
        bool Accepted = Player.Inventory.ConsumeItemOfKind(Definition);
        ConsumeStatus = Accepted ? 1 : -1;
        ConsumeReason = Accepted ? "inventory_accepted" : "inventory_declined";
    }

    void ConsumptionTick()
    {
        if (ConsumeStatus != 0) return;
        auto Player = ConsumeOwner;
        auto WorldItem = ConsumeWorldItem;
        auto Definition = ConsumeDefinition;
        if (Player != Hero || !IsValid(Player.Inventory) || Definition == nullptr || ConsumeCancelled)
        {
            if (Player == Hero && ConsumePlaying && IsValid(ConsumeMontage) && Hero.GetCurrentMontage() == ConsumeMontage)
                Hero.StopAnimMontage(ConsumeMontage);
            ClearConsumeRequest(ConsumeCancelled ? "cancelled" : "owner_invalid");
            return;
        }
        auto Bridge = UGothicVRInventoryBridge.GetDefaultObject();
        if (ConsumePlaying)
        {
            if (IsValid(ConsumeMontage) && Hero.GetCurrentMontage() == ConsumeMontage)
            {
                if (GetGameTimeSinceCreation() <= ConsumeDeadline) return;
                Hero.StopAnimMontage(ConsumeMontage);
                ClearConsumeRequest("presentation_timeout");
                return;
            }
            DispatchConsumeOnce(Player, Definition, ConsumeBefore + (ConsumeFromWorld ? 1 : 0));
            return;
        }
        if (ConsumeSeated && !VRSeated) { ClearConsumeRequest("left_seat"); return; }
        if (!ConsumeSeated && IsValid(Hero.GetCurrentMontage()))
        {
            if (GetGameTimeSinceCreation() > ConsumeDeadline) ClearConsumeRequest("busy_before_use");
            return;
        }
        // Clear the queued state before the inventory callbacks. A failed transfer cannot be repeated next tick.
        ConsumeStatus = -1;
        if (Bridge.CountVRItem(Player, Definition) != ConsumeBefore) { ClearConsumeRequest("stock_changed_before_use"); return; }
        if (ConsumeFromWorld)
        {
            if (!IsValid(WorldItem) || WorldItem.GetWorld() != GetWorld() || !IsValid(WorldItem.ItemDefinition) ||
                WorldItem.ItemDefinition.Class != Definition.Get()) { ClearConsumeRequest("world_item_invalid"); return; }
            auto Interactive = WorldItem.GetInteractiveComponent();
            if (!IsValid(Interactive)) { ClearConsumeRequest("world_item_invalid"); return; }
            bool Food = WorldItem.ItemDefinition.GetItemType() == GameplayTag::Item_Food;
            Player.Inventory.AddItemOfClass(Definition, 1);
            if (Bridge.CountVRItem(Player, Definition) != ConsumeBefore + 1) { ClearConsumeRequest("world_credit_missing"); return; }
            ConsumeWorldTransferred = ConsumeSerial;
            ConsumeWorldItem = nullptr;
            if (IsValid(Interactive)) Interactive.RemoveForever();
            if (IsValid(WorldItem)) WorldItem.DestroyActor();
            if (Food)
            {
                // Native use already owns the bite montage, its notifications and healing.
                DispatchConsumeOnce(Player, Definition, ConsumeBefore + 1);
                return;
            }
        }
        else if (ConsumeBefore < 1) { ClearConsumeRequest("empty_stack"); return; }
        auto ItemClass = Definition.Get();
        if (ItemClass == UItFo_Potion_Health_01::StaticClass() || ItemClass == UItFo_Potion_Health_02::StaticClass() ||
            ItemClass == UItFo_Potion_Health_03::StaticClass())
        {
            // The stock use owns both the potion montage and its gameplay notifications.
            DispatchConsumeOnce(Player, Definition, ConsumeBefore + (ConsumeFromWorld ? 1 : 0));
            return;
        }
        if (ItemClass == UItMi_Joint_01::StaticClass() || ItemClass == UItMi_Joint_02::StaticClass() ||
            ItemClass == UItMi_Joint_03::StaticClass())
        {
            // Submit the native action at the gesture. Its notifications and animation own the use.
            ConsumeSwampweedBefore = GetVRSwampweedLevel();
            DispatchConsumeOnce(Player, Definition, ConsumeBefore + (ConsumeFromWorld ? 1 : 0));
            ConsumePlaying = ConsumeStatus == 1;
            if (Hero == Player && OwnerWorldAvailable())
            {
                ConsumeSwampweedAfter = GetVRSwampweedLevel();
                ConsumeSwampweedSampleAt = GetGameTimeSinceCreation() + 1.0f;
            }
            return;
        }
        if (ConsumeSeated)
        {
            DispatchConsumeOnce(Player, Definition, ConsumeBefore);
            return;
        }
        float Duration = IsValid(ConsumeMontage) ? Hero.PlayAnimMontage(ConsumeMontage, ConsumePlayRate, n"None") : 0.0f;
        ConsumeDeadline = GetGameTimeSinceCreation() + Math::Max(Duration, 0.5f) + 3.0f;
        ConsumePlaying = true;
        ConsumeReason = "presentation_started";
        ConsumeStatus = 0;
    }

    UPROPERTY() TArray<FGothicVRBodyInput> FistHits;
    UPROPERTY() TArray<FGothicVRBodyInput> PendingHandImpacts;
    UPROPERTY() TArray<FGothicVRBodyInput> PendingFistBounties;
    UPROPERTY() TArray<FGothicVRHandDefeat> HandDefeats;
    UPROPERTY() int HandBodyImpulses = 0;
    UPROPERTY() int LastDownedHitCount = 0;
    UPROPERTY() int FistDefeatXP = 0;
    UPROPERTY() TArray<FGothicVRBodyInput> RecentPunch;
    UPROPERTY() TArray<float> NextFist;
    UPROPERTY() TArray<FGothicVRArmDrive> ArmDrives;
    UPROPERTY() int FistDamageCalls = 0;
    UPROPERTY() int AirPunchCount = 0;
    UPROPERTY() int AirPunchReleases = 0;
    UPROPERTY() TArray<FGothicVRBodyInput> AirReleasedGrip;
    UFUNCTION(BlueprintPure)
    bool WasAirPunchRelease(int Hand,AActor Target,int Serial) const
    {
        return Serial>0 && Hand>=0 && Hand<AirReleasedGrip.Num() && AirReleasedGrip[Hand].Target==Target &&
            AirReleasedGrip[Hand].GripSerial==Serial;
    }
    float StrengthScale = 1.0f;
    float HandStrength = 10.0f;
    UPROPERTY() TArray<FGothicVRBodyInput> BodyReleases;
    UPROPERTY() TArray<FGothicVRBodyInput> FaceLaunches;
    UPROPERTY() int StrongBodyThrows = 0;
    UPROPERTY() TArray<FGothicVRThrowFlight> ThrowFlights;
    UPROPERTY() int ThrowImpactCalls = 0;
    UPROPERTY() float LastThrowImpactSpeed = 0;
    UPROPERTY() float LastThrowImpactLoss = 0;
    UPROPERTY() int FaceLaunchCount = 0;
    UPROPERTY() TArray<FGothicVRBodyInput> PalmSamples;
    TArray<float> PalmTravel;
    TArray<bool> PalmCommitted;
    UPROPERTY() int PalmPushes = 0;
    UPROPERTY() int PalmFalls = 0;
    UPROPERTY() int PalmDamageCalls = 0;
    UPROPERTY() int PalmLaunches = 0;
    UPROPERTY() float PalmStepCm = 0;
    UPROPERTY() float PalmSpeed = 0;
    UPROPERTY() FString PalmStatus;
    UPROPERTY() int FaceLaunchQueued = 0;
    float NextStrengthSample = -1.0f;
    UPROPERTY() float Heartbeat = -1000.0f;
    UPROPERTY() bool Enabled = false;
    bool WheelMovement = false;
    UPROPERTY() TArray<FGothicVRBodyInput> Hands;
    UPROPERTY() TArray<int> GripModes; // 0 none, 1 character movement, 2 existing rigid body
    UPROPERTY() TArray<float> GripTime;
    UPROPERTY() TArray<float> GripRetry;
    UPROPERTY() TArray<FGothicVRProvocation> Provocations;
    UPROPERTY() TArray<FGothicVRBodyMotion> BodyMotions;
    UPROPERTY() TArray<FGothicVRBodyReaction> BodyReactions;
    UPROPERTY() TArray<UAnimMontage> BodyReactionMontages;
    UPROPERTY() TArray<FGothicVRCorpseContact> CorpseContacts;
    UPROPERTY() TArray<FGothicVRCorpseContact> LiveContacts;
    UPROPERTY() int LiveRagdollRequests = 0;
    UPROPERTY() int LiveRagdollResumes = 0;
    UPROPERTY() FString LiveRagdollStatus = "idle";
    UPROPERTY() FString LiveRagdollTarget;
    UPROPERTY() bool BodyDead = false;
    UPROPERTY() bool BodyDefeated = false;
    UPROPERTY() FName BodyInputBone;
    int BodyReactionWarmIndex = 0;
    UPROPERTY() int BodyReactionReady = 0;
    UPROPERTY() int BodyReactionCount = 0;
    UPROPERTY() FString BodyReactionStatus = "warming";
    // Independent last samples for each palm. Time is the actual input sample,
    // in seconds since runtime creation; an idle hand leaves its last sample intact.
    UPROPERTY() FString BodyContactLeft;
    UPROPERTY() FString BodyContactRight;
    float NextBodySampleLeft = 0.0f;
    float NextBodySampleRight = 0.0f;
    UPROPERTY() FString BodyReactionMontage;
    UPROPERTY() int CorpseWakeRequests = 0;
    UPROPERTY() int CorpseRagdollRequests = 0;
    UPROPERTY() int CorpseResumeCount = 0;
    UPROPERTY() FString CorpseStatus = "idle";
    UPROPERTY() FString CorpseTarget;
    UPROPERTY() bool CorpseSimulating = false;
    UPROPERTY() bool CorpseAnySimulation = false;
    UPROPERTY() bool CorpseAwake = false;
    UPROPERTY() bool CorpseRagdollTag = false;
    UPROPERTY() int CorpseCollision = 0;
    UPROPERTY() TArray<AGothicCharacter> Held;
    UPROPERTY() TArray<UAnimMontage> VRFinishingMontages;
    UPROPERTY() TArray<FGothicVRFinishingHit> VRFinishingPending;
    UPROPERTY() TArray<FGothicVRMeleeHit> MeleeHits;
    UPROPERTY() TArray<FGothicVRFinishingHit> PendingDeathReports;
    UPROPERTY() int WitnessRevision = 0;
    UPROPERTY() int WitnessEligible = 0;
    UPROPERTY() int WitnessDelivered = 0;
    UPROPERTY() FString WitnessOutcome = "idle";
    UPROPERTY() int VRFinishingWarmIndex = 0;
    UPROPERTY() int VRFinishingNext = 0;
    UPROPERTY() FString VRFinishingStatus = "warming";
    UPROPERTY() FString VRFinishingMontage;
    float WarmTime = 0.0f;
    UPROPERTY() FVector SwimForce;
    UPROPERTY() bool WaterDiving = false;
    UPROPERTY() bool HasWadingSurface = false;
    UPROPERTY() float WadingSurfaceZ = 0.0f;
    bool Wet = false;
    bool SwimmingPose = false;
    float WaterProbeTime = -1.0f;
    float EyeDepth = 0.0f;
    float EyeTime = -1000.0f;
    UPROPERTY() float SwimTime = -1000.0f;
    UPROPERTY() bool HasSwimFloor = false;
    bool CapsuleOnSwimFloor = false;
    UPROPERTY() FVector SwimFloorPoint;
    UPROPERTY() FVector SwimFloorNormal;
    float NextSwimFloorSample = 0.0f;
    UPROPERTY() float SwimSpeed = 0.0f;
    UPROPERTY() float SwimObservedZ = 0.0f;
    float SwimVerticalGoal = -5.0f;
    FVector SwimPlanarGoal;
    float SwimLastPlanarSpeed = 0.0f;
    float SwimLastSample = -1000.0f;
    float SwimLastHeight = 0.0f;
    float SwimVerticalTrim = 0.0f;
    UPROPERTY() FVector BladeA;
    UPROPERTY() FVector BladeB;
    UPROPERTY() float BladeTime = -1000.0f;
    UPROPERTY() FVector PreviousBladeA;
    UPROPERTY() FVector PreviousBladeB;
    UPROPERTY() FVector GuardOrigin;
    float GuardBladeRadius = 3.0f;
    bool HasPreviousBlade = false;
    bool GuardMoving = false;
    FVector GuardMotion;
    bool TimedBladeContact=false;
    UPROPERTY() TArray<FGothicVRBodyInput> PushSamples;
    UPROPERTY() TArray<float> PushTravel;
    UPROPERTY() float GuardRaised = -1000.0f;
    FVector GuardLeftElbow;
    FVector GuardLeftWrist;
    FVector GuardRightElbow;
    FVector GuardRightWrist;
    bool GuardLeftArm = false;
    bool GuardRightArm = false;
    bool GuardLeftHand = false;
    bool GuardRightHand = false;
    FVector GuardLeftPalmBase;
    FVector GuardLeftKnuckles;
    FVector GuardRightPalmBase;
    FVector GuardRightKnuckles;
    UPROPERTY() USkinnedMeshComponent GuardLeftMesh;
    UPROPERTY() USkinnedMeshComponent GuardRightMesh;
    UPROPERTY() TArray<FVRGuardAttack> GuardAttacks;
    float GuardPoseYaw = 0;
    float GuardLeftRaised=-1000;
    float GuardRightRaised=-1000;
    bool GuardLeftMoving=false;
    bool GuardRightMoving=false;
    bool GuardContactLeft=false;
    UPROPERTY() int GuardDeflections=0;
    float GuardArmsTime = -1000.0f;
    UPROPERTY() int ForearmBlocks = 0;
    UPROPERTY() int PalmBlocks = 0;
    UPROPERTY() int GuardIncomingMelee = 0;
    UPROPERTY() int GuardMeasuredSweeps = 0;
    UPROPERTY() int GuardContactFallbacks = 0;
    UPROPERTY() int GuardFistSweeps = 0;
    UPROPERTY() int GuardVelocitySweeps = 0;
    UPROPERTY() FString LastGuardSource;
    UPROPERTY() int LastGuardPart = 0;
    UPROPERTY() TArray<FVRIncomingFists> IncomingFists;

    UFUNCTION(BlueprintCallable)
    void SampleVRIncomingFists(AGothicCharacter Source,FVector Left,FVector Right)
    {
        if (!Enabled || !IsValid(Source) || Source==Hero || !IsValid(Hero) || Source.GetWorld()!=Hero.GetWorld()) return;
        float Now=GetGameTimeSinceCreation();
        int Slot=-1;
        for (int I=0; I<IncomingFists.Num(); I++)
        {
            if (IncomingFists[I].Source==Source) { Slot=I; break; }
            if (Now-IncomingFists[I].Time>0.15f) Slot=I;
        }
        if (Slot<0)
        {
            if (IncomingFists.Num()>=4) return;
            Slot=IncomingFists.Num(); IncomingFists.SetNum(Slot+1);
        }
        auto& H=IncomingFists[Slot];
        if (H.Source==Source && H.Time==Now) return;
        H.PreviousTime=H.Source==Source ? H.Time : -1000.0f;
        if (H.Source!=Source || Now-H.Time>0.095f || !Source.HasGameplayTag(GameplayTag::State_Attack)) H.Frames.Reset();
        if (Source.HasGameplayTag(GameplayTag::State_Attack) && Now-GuardArmsTime<=0.05f)
        {
            FVRGuardFistFrame F;
            F.Left=Left;F.Right=Right;F.Time=Now;
            F.LeftArm=GuardLeftArm;F.RightArm=GuardRightArm;F.LeftPalm=GuardLeftHand;F.RightPalm=GuardRightHand;
            F.LE=GuardLeftElbow;F.LW=GuardLeftWrist;F.RE=GuardRightElbow;F.RW=GuardRightWrist;
            F.LP=GuardLeftPalmBase;F.LK=GuardLeftKnuckles;F.RP=GuardRightPalmBase;F.RK=GuardRightKnuckles;
            if (H.Frames.Num()>=8) H.Frames.RemoveAt(0);
            H.Frames.Add(F);
        }
        H.PreviousLeft=H.Left; H.PreviousRight=H.Right;
        H.Source=Source; H.Time=Now; H.Left=Left; H.Right=Right;
    }

    float GuardHandSpeed(bool Have, bool Had, FVector Wrist, FVector OldWrist, FVector OriginShift, float Dt) const
    {
        float Travel=(Wrist-OldWrist-OriginShift).Size();
        if (!Have || !Had || Dt<=0.001f || Dt>0.12f || Travel>40 || OriginShift.Size()>30) return -1;
        return Travel/Dt;
    }
    FVector GuardArmOrigin;
    int JawPulse=0;
    float JawPulseAt=-10;
    UFUNCTION(BlueprintCallable)
    int SubmitVRForearmGuard(bool Left, FVector LE, FVector LW, bool Right, FVector RE, FVector RW,
                              bool LeftHand, FVector LP, FVector LK, bool RightHand, FVector RP, FVector RK, USkinnedMeshComponent LeftMesh, USkinnedMeshComponent RightMesh, float PoseYaw)
    {
        float Now=GetGameTimeSinceCreation();
        FVector Origin=IsValid(Hero) ? Hero.GetActorLocation() : FVector::ZeroVector;
        float LSpeed=GuardHandSpeed(LeftHand,GuardLeftHand,LP,GuardLeftPalmBase,Origin-GuardArmOrigin,Now-GuardArmsTime);
        float RSpeed=GuardHandSpeed(RightHand,GuardRightHand,RP,GuardRightPalmBase,Origin-GuardArmOrigin,Now-GuardArmsTime);
        if (LSpeed<0) GuardLeftRaised=-1000;
        if (RSpeed<0) GuardRightRaised=-1000;
        if (LSpeed>=75 && !GuardLeftMoving) { GuardLeftRaised=Now; GuardLeftMoving=true; }
        if (RSpeed>=75 && !GuardRightMoving) { GuardRightRaised=Now; GuardRightMoving=true; }
        if (LSpeed<38) GuardLeftMoving=false;
        if (RSpeed<38) GuardRightMoving=false;
        GuardArmOrigin=Origin;
        GuardLeftMesh=LeftMesh; GuardRightMesh=RightMesh; GuardPoseYaw=PoseYaw;
        GuardLeftArm = Left; GuardRightArm = Right;
        GuardLeftElbow = LE; GuardLeftWrist = LW;
        GuardRightElbow = RE; GuardRightWrist = RW;
        GuardLeftHand = LeftHand; GuardRightHand = RightHand;
        GuardLeftPalmBase = LP; GuardLeftKnuckles = LK;
        GuardRightPalmBase = RP; GuardRightKnuckles = RK;
        GuardArmsTime = GetGameTimeSinceCreation();
        // Consume once with the existing hand submission. Ignore late and
        // disabled samples instead of replaying them after a menu.
        int Pulse=JawPulse;
        JawPulse=0;
        return Now-JawPulseAt<.12f ? (Pulse & ((LeftHand ? 1 : 0) | (RightHand ? 2 : 0))) : 0;
    }
    UPROPERTY() int Blocks = 0;
    UPROPERTY() FString GuardLastWeapon;
    UPROPERTY() float GuardDamageBladeAge=-1.0f;
    UPROPERTY() float GuardDamageArmAge=-1.0f;
    UPROPERTY() FString GuardLastFistGeometry;
    UPROPERTY() int GuardHumanFistIncoming=0;
    UPROPERTY() int GuardHumanFistForearm=0;
    UPROPERTY() int GuardHumanFistPalm=0;
    UPROPERTY() int GuardHumanFistFingers=0;
    UPROPERTY() FString GuardLastFistReason;
    UPROPERTY() FString GuardLastReason;
    UPROPERTY() int Parries = 0;
    UPROPERTY() int Grabs = 0;
    UPROPERTY() int PhysicalGrabs = 0;
    UPROPERTY() int BodyRequests = 0;
    UPROPERTY() int BodyRejected = 0;
    UPROPERTY() FString BodyStatus = "idle";
    UPROPERTY() FString BodyTarget;
    UPROPERTY() FName BodyBone;
    UPROPERTY() int BodyMoveFrames = 0;
    UPROPERTY() int BodyBlockedFrames = 0;
    UPROPERTY() float BodyMovedCm = 0.0f;
    UPROPERTY() FVector BodyRequestedStep;
    UPROPERTY() FVector BodyActualStep;
    UPROPERTY() FVector BodyBetweenTicks;
    UPROPERTY() bool BodyRootMotion = false;
    UPROPERTY() bool BodyMovementTick = false;
    UPROPERTY() int BodyMovementMode = 0;
    UPROPERTY() int BodyCustomMode = 0;
    UPROPERTY() float BodyFloorDistance = -1.0f;
    UPROPERTY() FString BodyEligibility;
    UPROPERTY() FString BodyPose;
    UPROPERTY() FString BodyBlocker;
    UPROPERTY() int PushFrames = 0;
    UPROPERTY() int Warnings = 0;
    UPROPERTY() int Fights = 0;
    UPROPERTY() int ProvocationVoices = 0;
    UPROPERTY() int ProvocationVoiceFailures = 0;
    UPROPERTY() int ProvocationVoiceStage = 0;
    UPROPERTY() FString ProvocationVoiceStatus = "idle";
    UPROPERTY() FString ProvocationVoiceTarget;
    UPROPERTY() FString ProvocationVoiceTag;
    UPROPERTY() bool CombatVoiceWindow = false;
    UPROPERTY() int NearbySpeaking = 0;
    UPROPERTY() int VoiceObservations = 0;
    UPROPERTY() FString LastNearbySpeaker;
    UPROPERTY() FVector LastSpeakerPosition;
    float NextVoiceObservation = 0.0f;
    float VoiceContactUntil = -1.0f;
    float NextProvocationTick = 0.0f;
    UPROPERTY() int SwimFrames = 0;

    UFUNCTION(BlueprintOverride)
    void BeginPlay()
    {
        GrassTickMarker.BindUFunction(GrassDispatchSignal, n"Stop");
        TorchProbes.SetNum(2);
        PushSamples.SetNum(2); PushTravel.SetNum(2);
        PalmSamples.SetNum(2); PalmTravel.SetNum(2); PalmCommitted.SetNum(2);
        Hands.SetNum(3); // left, right, weapon contact (never a grab)
        GripModes.SetNum(2);
        CarryTurn.SetNum(2); CarryAngle.SetNum(2); CarrySupport.SetNum(2); CarryLiftAssist.SetNum(2);
        CarryAnchorBone.SetNum(2); CarryAnchorOffset.SetNum(2); CarryLoadKg.SetNum(2);
        GripTime.SetNum(2); CarryGestures.SetNum(2);
        GripRetry.SetNum(2);
        Held.SetNum(2);
        BodyReleases.SetNum(2);
        FistHits.SetNum(2); RecentPunch.SetNum(2); NextFist.SetNum(2); ArmDrives.SetNum(2);
        AirReleasedGrip.SetNum(2);
        Slaps.SetNum(2); NextSlap.SetNum(2);
        for (int I=0; I<2; I++)
        {
            GripModes[I]=0; GripTime[I]=0; GripRetry[I]=0;
            CarryTurn[I]=false; CarrySupport[I]=false;
            NextSlap[I]=0; NextFist[I]=0;
        }
        HeadReaction=Cast<UGothicVRHeadReaction>(NewObject(this,UGothicVRHeadReaction::StaticClass()));
        BodyMotions.SetNum(4);
        BodyReactionMontages.SetNum(4);
        LeftHandle.SetLinearStiffness(2400.0f);
        RightHandle.SetLinearStiffness(2400.0f);
        LeftHandle.SetLinearDamping(180.0f);
        RightHandle.SetLinearDamping(180.0f);
        LeftHandle.SetInterpolationSpeed(18.0f);
        RightHandle.SetInterpolationSpeed(18.0f);
    }

    // The D3D12 copy queue failed during the vanishing phase on the swamp route.
    // Scope the temporary limit to native teleport flight, independent of the
    // lifetime of the equipped scroll. Never write game settings to disk.
    float TravelPreviousFPS = -1;
    float TravelDeadline = 0;
    bool TravelHandled = false;
    void RestoreTravelFPS()
    {
        if (TravelPreviousFPS < 0) return;
        if (System::GetConsoleVariableFloatValue("t.MaxFPS") == 30)
            System::ExecuteConsoleCommand(f"t.MaxFPS {TravelPreviousFPS}");
        TravelPreviousFPS = -1;
    }

    UFUNCTION(BlueprintCallable)
    void CheckVRTravel(AActor Player)
    {
        if (Player!=Hero || !Ready()) return;
        if (!Hero.HasGameplayTag(GameplayTag::State_Flying) || !Hero.HasGameplayTag(GameplayTag::State_LaunchingSpell))
        {
            TravelHandled=false;
            return;
        }
        if (TravelHandled || TravelPreviousFPS>=0) return;
        TravelHandled=true;
        float Previous=System::GetConsoleVariableFloatValue("t.MaxFPS");
        if (Previous<0 || (Previous>0 && Previous<=30)) return;
        System::ExecuteConsoleCommand("t.MaxFPS 30");
        if (System::GetConsoleVariableFloatValue("t.MaxFPS")!=30) return;
        TravelPreviousFPS=Previous;
        TravelDeadline=Gameplay::GetRealTimeSeconds()+12;
    }

    UFUNCTION(BlueprintCallable)
    void SubmitHeartbeat(AActor Player, bool Active, bool WheelOpen = false)
    {
        if (TravelPreviousFPS>=0 && (!Active || Player!=Hero)) RestoreTravelFPS();
        // Keep the last owner for validated teardown on explicit disable.
        if (Active || IsValid(Player))
        {
            if (Hero != Player)
            {
                VRLocomotion.Reset(this,false);
                PendingWorldUse=nullptr;
                WorldTheftsPending.Empty();
                WorldStowsPending.Empty();
                WorldDropsPending.Empty();
                SeenWorldThefts.Empty();
                ConsumeSwampweedSampleAt = -1.0f;
                LastVRWeapon = nullptr;
                WeaponUnequip = nullptr;
                WeaponCommand = 0;
                VRFistsDrawn = false;
            }
            Hero = Cast<AGothicCharacter>(Player);
        }
        // Wrist wheels keep the movement action alive while hand interactions stay suspended.
        Enabled = Active && !WheelOpen;
        WheelMovement = Active && WheelOpen;
        Heartbeat = GetGameTimeSinceCreation();
    }

    UFUNCTION(BlueprintCallable)
    void SubmitBody(int Hand, AActor Target, FName Bone, FVector Point, FVector Goal, FVector HandVelocity, bool Grip, FVector SurfaceNormal, int GripSerial = 0, bool OpenPalm = false)
    {
        if (Hand < 0 || Hand > 2 || Hands.Num() != 3) return;
        BodyRequests += 1;
        FGothicVRBodyInput Input;
        Input.Target = Cast<AGothicCharacter>(Target);
        Input.Bone = Bone; Input.Point = Point; Input.Goal = Goal;
        Input.Velocity = HandVelocity; Input.Grip = Grip && Hand < 2;
        Input.GripSerial = Input.Grip ? GripSerial : 0;
        Input.OpenPalm = OpenPalm && !Grip && Hand < 2;
        Input.Normal = SurfaceNormal.GetSafeNormal();
        Input.Time = GetGameTimeSinceCreation();
        Hands[Hand] = Input;
    }

    UPROPERTY() TArray<bool> CarryTurn;
    UPROPERTY() TArray<bool> CarrySupport;
    TArray<bool> CarryLiftAssist;
    TArray<FName> CarryAnchorBone;
    TArray<FVector> CarryAnchorOffset;
    TArray<float> CarryLoadKg;
    UPROPERTY() TArray<FRotator> CarryAngle;
    UFUNCTION(BlueprintCallable)
    void SubmitCarryRotation(int Hand,AActor Target,int Serial,FRotator Rotation)
    {
        if (Hand<0 || Hand>=2 || Hands.Num()!=3 || Serial<=0 || !Hands[Hand].Grip ||
            Hands[Hand].Target!=Target || Hands[Hand].GripSerial!=Serial) return;
        Hands[Hand].ControllerRotation=Rotation;
        Hands[Hand].HasRotation=true;
    }
    UFUNCTION(BlueprintCallable)
    void ClearBody(int Hand)
    {
        if (Hand >= 0 && Hand < Hands.Num()) Hands[Hand].Time = -1000.0f;
    }

    UFUNCTION(BlueprintCallable)
    void SubmitSwim(FVector Acceleration, float VerticalGoal, FVector PlanarGoal)
    {
        SwimForce = FVector(Acceleration.X, Acceleration.Y, 0.0f).GetClampedToMaxSize(1050.0f);
        SwimVerticalGoal = Math::Clamp(VerticalGoal, -145.0f, 145.0f);
        SwimPlanarGoal = FVector(PlanarGoal.X, PlanarGoal.Y, 0.0f).GetClampedToMaxSize(300.0f);
        SwimTime = GetGameTimeSinceCreation();
    }

    UFUNCTION(BlueprintCallable)
    bool CanSwim() const { return Ready() && SwimmingPose; }

    UFUNCTION(BlueprintCallable)
    bool CanSampleWater() const { return Ready() && Wet; }

    UFUNCTION(BlueprintCallable)
    void SubmitSwimView(float Depth)
    {
        EyeDepth = Math::Clamp(Depth, -2000.0f, 2000.0f);
        EyeTime = GetGameTimeSinceCreation();
    }

    void SwimVisionTick(float Delta)
    {
        if (!Wet)
        {
            if (SwimVision.bEnabled) SwimVision.bEnabled = false;
            if (SwimVision.BlendWeight != 0.0f) SwimVision.BlendWeight = 0.0f;
            EyeTime = -1000.0f;
            return;
        }
        const bool Underwater = EyeDepth > 0.0f && GetGameTimeSinceCreation() - EyeTime < 0.18f;
        if (SwimVision.bEnabled == Underwater) return;
        SwimVision.BlendWeight = Underwater ? 1.0f : 0.0f;
        SwimVision.bEnabled = Underwater;
    }

    UFUNCTION(BlueprintCallable)
    bool IsInteractionContact(AActor Actor) const
    {
        auto T = Cast<AGothicCharacter>(Actor);
        return IsValid(T) && IsValid(T.CharacterState) && T.IsHuman() && !T.IsDead() &&
            T.CharacterState.IsDoingAnyInteraction();
    }

    UFUNCTION(BlueprintCallable)
    bool IsCorpse(AActor Actor) const
    {
        auto Character = Cast<AGothicCharacter>(Actor);
        return IsValid(Character) && IsValid(Character.CharacterState) && Character.IsDead();
    }

    UFUNCTION(BlueprintPure)
    bool UsesCreatureBladeCollision(AGothicCharacter Target) const
    {
        return IsValid(Target) && Target.GetWorld()==GetWorld() && IsValid(Target.CharacterState) && !Target.IsHuman();
    }

    UFUNCTION(BlueprintPure)
    bool UsesLooseBodyCollision(AGothicCharacter Target) const
    {
        return IsValid(Target) && Target.GetWorld()==GetWorld() && IsValid(Target.CharacterState) &&
            !Target.IsDead() && (Target.IsDefeated() || Target.HasGameplayTag(GameplayTag::State_Ragdoll));
    }

    UFUNCTION(BlueprintCallable)
    int VRGripDisposition(AGothicCharacter Target, FName Bone = NAME_None) const
    {
        if (!Ready() || !IsValid(Target) || !IsValid(Target.CharacterState) || Target.GetWorld() != GetWorld()) return -1;
        if (StandingLimbGrip(Target,Bone)) return 1;
        if (!CanOverpower(Target)) return -1;
        if (Target.IsDead()) return 0;
        if (Target.IsDefeated()) return OwnDownedPose(Target,Target.Mesh) ? 2 : -1;
        if (Target.IsInConversation() || Target.HasGameplayTag(GameplayTag::State_PartOfCinematic) ||
            (Target.IsInCombat() && (HandStrength<100.0f || !CarryStateSafe(Target)))) return -1;
        return 1;
    }

    UPROPERTY() AActor GrassController;
    UPROPERTY() UObject GrassData;
    UPROPERTY() FVector CutLocation;
    UPROPERTY() FVector CutDirection;
    bool GrassPending = false;
    UPROPERTY() FGothicVRGrassTick GrassTickMarker;
    UPROPERTY() bool GrassDispatchWindow = false;
    UPROPERTY() int GrassAcknowledged = 0;
    UPROPERTY() int GrassMarkerRuns = 0;
    UPROPERTY() int GrassSignalReceipts = 0;
    UPROPERTY() int GrassRequests = 0;
    UPROPERTY() int GrassDispatches = 0;

    UFUNCTION(BlueprintCallable)
    bool QueueGrassCut(AActor Controller, UObject Data, FVector Point, FVector Direction)
    {
        if (!Ready() || !IsValid(Controller) || Controller.GetWorld() != GetWorld() || !IsValid(Data) ||
            (Point - Hero.GetActorLocation()).Size() > 240.0f || Direction.Size() < 1.0f) return false;
        GrassController = Controller;
        GrassData = Data;
        GrassPending = true;
        CutLocation = Point;
        CutDirection = Direction.GetSafeNormal();
        GrassRequests += 1;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool HasContactWeapon(AActor Actor) const
    {
        auto Target = Cast<AGothicCharacter>(Actor);
        return Ready() && IsValid(Target) && Target.GetWorld() == GetWorld() && IsValid(Target.CarryComponent) &&
            Target.HasDrawnMeleeWeapon() && !Target.HasDrawnFists() && IsValid(Target.CarryComponent.ItemVisual);
    }

    UPROPERTY() AGothicCharacter BladeRecoilTarget;
    UPROPERTY() AGothicCharacter ThreatenedSwordsman;
    UPROPERTY() int VRReactiveGuards = 0;
    UPROPERTY() TArray<UAnimMontage> VRGuardClips;
    float VRRespondAt = -1.0f;
    int VRGuardSkill=0;
    bool VRLowThreat=false;
    UPROPERTY() int BladeRecoilCount = 0;
    int BladeRecoilSwing = -1;
    float BladeRecoilTime = -1.0f;
    UPROPERTY() AGothicCharacter ClashSoundTarget;
    UPROPERTY() AGothicCharacter LastClashSoundTarget;
    FVector ClashSoundPoint;
    float ClashSoundTime=-10;
    UPROPERTY() int WeaponClashSounds=0;
    UPROPERTY() UNiagaraSystem VRMetalClash;
    UPROPERTY() int WeaponGuardSignal=0;
    UPROPERTY() int NPCWeaponBlocks=0;
    UPROPERTY() int VRBlockReactions=0;
    UPROPERTY() int VRCounterRequests=0;
    UPROPERTY() AGothicCharacter VRCounterTarget;
    UPROPERTY() AGothicCharacter VRLastDefender;
    float VRLastBlock=-10;
    float VRCounterAt=-10;
    bool VRLeavingBlock=false;

    UFUNCTION(BlueprintCallable)
    bool QueueVRClashSound(AActor Opponent,FVector Point)
    {
        auto NPC=Cast<AGothicCharacter>(Opponent);
        if (!HasContactWeapon(NPC) || !HasContactWeapon(Hero) || NPC==Hero || NPC.IsDead() || NPC.IsDefeated() ||
            Point.Distance(NPC.GetActorLocation())>275 || Point.Distance(Hero.GetActorLocation())>275) return false;
        float Now=GetGameTimeSinceCreation();
        if (LastClashSoundTarget==NPC && Now-ClashSoundTime<0.14f) return false;
        ClashSoundTarget=NPC; LastClashSoundTarget=NPC; ClashSoundPoint=Point; ClashSoundTime=Now;
        return true;
    }

    void ClashSoundTick()
    {
        auto NPC=ClashSoundTarget;
        ClashSoundTarget=nullptr;
        if (!HasContactWeapon(NPC) || !HasContactWeapon(Hero) || GetGameTimeSinceCreation()-ClashSoundTime>0.15f) return;
        auto A=Hero.CarryComponent.GetEquippedItemDefinition();
        auto B=NPC.CarryComponent.GetEquippedItemDefinition();
        if (!IsValid(A) || !IsValid(B)) return;
        if (!IsValid(FistImpactEvent))
            FistImpactEvent=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Physics/Impacts/Melee/SFX_PHYSICS_Impacts_Melee.SFX_PHYSICS_Impacts_Melee"));
        if (!IsValid(FistImpactEvent)) return;
        auto Defaults=Cast<UGothicFXDefinition_Impact_Hit_Weapon>(UGothicFXDefinition_Impact_Hit_Weapon::StaticClass().GetDefaultObject());
        if (!IsValid(Defaults)) return;
        float SourceValue=2, TargetValue=2;
        Defaults.AttackWeaponTypeValues.Find(A.ItemType,SourceValue);
        Defaults.DefenseWeaponTypeValues.Find(B.ItemType,TargetValue);
        FTransform Position;
        Position.SetLocation(ClashSoundPoint);
        auto Sound=FMODBlueprint::PlayEventAtLocation(this,FistImpactEvent,Position,false);
        if (!FMODBlueprint::EventInstanceIsValid(Sound)) return;
        FMODBlueprint::EventInstanceSetParameter(Sound,n"IMP_sourceWeapon",float32(SourceValue));
        FMODBlueprint::EventInstanceSetParameter(Sound,n"IMP_targetWeapon",float32(TargetValue));
        FMODBlueprint::EventInstancePlay(Sound);
        WeaponClashSounds++;
        if (IsValid(VRMetalClash) && GothicVRSwordContact::IsSword(Cast<UWeaponMeleeDefinition>(A)) &&
            GothicVRSwordContact::IsSword(Cast<UWeaponMeleeDefinition>(B)))
        {
            auto Direction=Hero.GetActorLocation()-NPC.GetActorLocation();
            Niagara::SpawnSystemAtLocation(VRMetalClash,ClashSoundPoint,Direction.Rotation(),FVector(0.65),true,true);
        }
    }

    bool FacesArmedGuard(AGothicCharacter NPC) const
    {
        if (!HasContactWeapon(NPC) || NPC.IsDead() || NPC.IsDefeated() || !NPC.IsInBlockingStance()) return false;
        FVector ToHero=Hero.GetActorLocation()-NPC.GetActorLocation();
        ToHero.Z=0;
        return ToHero.DotProduct(NPC.GetActorForwardVector())>0;
    }

    int VRFencingSkill(AGothicCharacter NPC) const
    {
        if (NPC.HasDrawnWeapon2H())
            return NPC.IsMeleeTwoHandedMaster() ? 2 : (NPC.IsMeleeTwoHandedTrained() ? 1 : 0);
        return NPC.IsMeleeOneHandedMaster() ? 2 : (NPC.IsMeleeOneHandedTrained() ? 1 : 0);
    }

    UFUNCTION(BlueprintCallable)
    void QueueVRGuardThreat(AActor Opponent,float Height=0,float Lead=0.21f)
    {
        if (!HasContactWeapon(Opponent) || !Hero.HasDrawnMeleeWeapon()) return;
        auto NPC=Cast<AGothicCharacter>(Opponent);
        if (NPC==Hero || !NPC.IsHuman() || !IsValid(NPC.CharacterState)) return;
        int Skill=VRFencingSkill(NPC);
        float Delay=Skill==2 ? 0.015f : (Skill==1 ? 0.065f : 0.135f);
        if (Lead<Delay) return;
        VRGuardSkill=Skill;
        VRLowThreat=Height < -12;
        ThreatenedSwordsman=NPC;
        VRRespondAt=GetGameTimeSinceCreation()+Delay;
    }

    void VRThreatTick()
    {
        float Now=GetGameTimeSinceCreation();
        if (Now<VRRespondAt) return;
        auto NPC=ThreatenedSwordsman;
        ThreatenedSwordsman=nullptr;
        if (!HasContactWeapon(NPC) || !IsValid(NPC.CharacterState) || NPC.IsDead() || NPC.IsDefeated() ||
            !NPC.IsInCombat() || NPC.IsInConversation() || NPC.IsDoingAttack() || !Hero.HasDrawnMeleeWeapon() ||
            !NPC.CanDoBlockWithCurrentlyDrawnWeapon() || Now-VRRespondAt>0.09f) return;
        FVector Towards=Hero.GetActorLocation()-NPC.GetActorLocation();
        if (Towards.SizeSquared()>210.0f*210.0f || Towards.GetSafeNormal().DotProduct(NPC.GetActorForwardVector())<0.2f) return;
        auto Combat=NPC.GetCombatAIState();
        auto ASC=NPC.GetGothicAbilitySystemComponent();
        if (!IsValid(Combat) || Combat.CharacterOfInterest!=Hero || !IsValid(ASC) ||
            !IsValid(NPC.Perception) || !NPC.Perception.CanSee(Hero)) return;
        // Let the ability choose whether it may interrupt the current stance.
        // The stock AI subsequently exits using its own reactive blocking time.
        if (!NPC.IsInBlockingStance())
        {
            if (!ASC.TryActivateAbilityByClass(UGA_StanceBlock::StaticClass())) return;
            Combat.Config.BlockingTime=Combat.Config.ReactiveBlockingTime;
            Combat.TimeSecondsToggledBlockStance=Combat.World.TimeSeconds;
            VRReactiveGuards++;
        }
        // A predicted contact is only a pose request. Sending Action_Parry
        // here would consume the stance before an actual intersection.
        if (VRGuardSkill==0 || !IsValid(NPC) || !NPC.IsInBlockingStance() || !IsValid(NPC.Mesh)) return;
        auto W=Cast<UWeaponMeleeDefinition>(NPC.CarryComponent.GetEquippedItemDefinition());
        if (!GothicVRSwordContact::IsSword(W)) return;
        int Slot=NPC.HasDrawnWeapon2H() ? 2 : 0;
        // The clip names describe the incoming direction. In the first
        // 0.18 s ATop covers low, while ABottom raises the hands.
        if (VRLowThreat) Slot++;
        if (Slot>=VRGuardClips.Num() || !IsValid(VRGuardClips[Slot])) return;
        auto Anim=NPC.Mesh.GetAnimInstance();
        auto Active=NPC.GetCurrentMontage();
        if (!IsValid(Anim) || (IsValid(Active) && !Active.GetName().ToString().EndsWith("_Idle_to_IB_Montage"))) return;
        Anim.Montage_Play(VRGuardClips[Slot],float32(VRGuardSkill==2 ? 1.32f : 1.08f),
            EMontagePlayReturnType::MontageLength,0.f,false);
    }

    void WarmGuardClip(int Slot)
    {
        FString Style="1H";
        if (Slot>=2) Style="2H";
        FString Pose="ABottom";
        if (Slot==1 || Slot==3) Pose="ATop";
        FString Clip="A_Man_S"+Style+"_Ma_Parry_"+Pose+"_Montage";
        FString Folder="/Game/AnimLibrary/Humanoid/Man/Items/Sword"+Style+"/Parries/Master/";
        if (Slot>=4)
        {
            Style=Slot==4 ? "1H" : "2H";
            Clip="A_Man_S"+Style+"_HitBlocked_F_ATop_AnimMontage";
            Folder="/Game/AnimLibrary/Humanoid/Man/Items/Sword"+Style+"/Hits/HitBlocked/";
        }
        VRGuardClips.Add(Cast<UAnimMontage>(LoadObject(nullptr,Folder+Clip+"."+Clip)));
    }

    // Only a confirmed impact reaches this path, never a predicted threat.
    void VRWeaponBlock(AGothicCharacter NPC)
    {
        float Now=GetGameTimeSinceCreation();
        if (VRLastDefender==NPC && Now-VRLastBlock<0.16f) return;
        VRCounterTarget=nullptr;
        VRLastDefender=NPC; VRLastBlock=Now;
        NPCWeaponBlocks++;
        WeaponGuardSignal++;
        if (ThreatenedSwordsman==NPC) ThreatenedSwordsman=nullptr;
        if (!NPC.IsHuman() || NPC.IsInConversation() || NPC.IsDoingAttack() || NPC.HasGameplayTag(GameplayTag::State_Attack) || !IsValid(NPC.Mesh)) return;
        auto Weapon=Cast<UWeaponMeleeDefinition>(NPC.CarryComponent.GetEquippedItemDefinition());
        if (!GothicVRSwordContact::IsSword(Weapon)) return;
        auto Anim=NPC.Mesh.GetAnimInstance();
        int Clip=NPC.HasDrawnWeapon2H() ? 5 : 4;
        if (IsValid(Anim) && VRGuardClips.IsValidIndex(Clip) && IsValid(VRGuardClips[Clip]))
        {
            if (Anim.Montage_Play(VRGuardClips[Clip],1.22f,EMontagePlayReturnType::MontageLength,0.f,false)>0)
                VRBlockReactions++;
        }
        // No hostility changes. A bystander can recoil without becoming an enemy.
        if (!IsValid(NPC) || !NPC.IsInCombat()) return;
        auto Combat=NPC.GetCombatAIState();
        if (!IsValid(Combat) || Combat.CharacterOfInterest!=Hero) return;
        int Skill=VRFencingSkill(NPC);
        VRCounterTarget=NPC;
        VRCounterAt=Now+(Skill==2 ? 0.085f : (Skill==1 ? 0.17f : 0.26f));
        VRLeavingBlock=false;
    }

    void VRCounterTick()
    {
        float Now=GetGameTimeSinceCreation();
        if (Now<VRCounterAt) return;
        auto NPC=VRCounterTarget;
        VRCounterTarget=nullptr;
        if (Now-VRLastBlock>0.52f || !HasContactWeapon(NPC) || !IsValid(NPC.CharacterState) ||
            NPC.IsDead() || NPC.IsDefeated() || NPC.IsInConversation() || !NPC.IsInCombat() || NPC.IsDoingAttack() ||
            Hero.IsDead() || Hero.IsDefeated() || Hero.IsInConversation() || !Hero.HasDrawnMeleeWeapon()) return;
        auto Combat=NPC.GetCombatAIState();
        if (!IsValid(Combat) || Combat.CharacterOfInterest!=Hero || !IsValid(Combat.Ability) ||
            !IsValid(NPC.Perception) || !NPC.Perception.CanSee(Hero)) return;
        FVector ToHero=Hero.GetActorLocation()-NPC.GetActorLocation();
        if (ToHero.SizeSquared()>195*195 || ToHero.GetSafeNormal().DotProduct(NPC.GetActorForwardVector())<0.34f) return;
        // Submit the normal, asynchronous AI tasks. Never wait for the ability in Tick.
        if (NPC.IsInBlockingStance())
        {
            if (!VRLeavingBlock)
            {
                auto Exit=TaskLeaveBlockingStance(Combat.Ability);
                if (!IsValid(Exit)) return;
                VRLeavingBlock=true;
                Exit.ReadyForActivation();
            }
            VRCounterTarget=NPC; VRCounterAt=Now+0.045f;
            return;
        }
        if (NPC.IsBlocked() || NPC.HasGameplayTag(GameplayTag::State_Attack) || NPC.HasGameplayTag(GameplayTag::Combat_Disallow_Attack_Left)) return;
        auto Group=Combat.CombatGroup;
        if (IsValid(Group) && !Group.DoesCharacterHaveAttackToken(NPC) && !Group.RequestAttackToken(NPC)) return;
        auto Attack=TaskAttackLeft(Combat.Ability);
        if (!IsValid(Attack)) return;
        VRCounterRequests++;
        Attack.ReadyForActivation();
    }

    // Physical blade intersections have already been resolved by the two
    // swept segments. A stance alone must not cover an unrelated body region.
    bool VRGuardCovers(AGothicCharacter NPC,const FGothicVRMeleeHit&in Hit) const
    {
        // The small allowance covers pose latency at the measured weapon, not the entire upper body.
        if (Hit.GuardGap>10.0f || !FacesArmedGuard(NPC)) return false;
        auto Origin=NPC.GetActorLocation();
        FVector P=Hit.Sweep.ImpactPoint;
        bool Known=(P-Origin).SizeSquared()<180*180;
        if (!Known && Hit.Sweep.BoneName!=NAME_None && IsValid(NPC.Mesh) && NPC.Mesh.GetBoneIndex(Hit.Sweep.BoneName)>=0)
        {
            P=NPC.Mesh.GetSocketLocation(Hit.Sweep.BoneName);
            Known=true;
        }
        if (!Known) return Hit.Attack!=GameplayTag::Combat_Attack_Bottom;
        if ((P-Origin).DotProduct(NPC.GetActorForwardVector()) < -6) return false;
        auto Hand=NPC.CarryComponent.GetItemVisual().GetActorLocation();
        float Low=Hit.GuardFloor;
        if (Math::Abs(Low-Origin.Z)>200) Low=Hand.Z;
        if (P.Z<Origin.Z-12) return Low<Origin.Z-10 && P.Z>=Low-14;
        return Hand.Z>Origin.Z-18;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRBladeRecoil(AActor Opponent, int Swing)
    {
        auto Defender = Cast<AGothicCharacter>(Opponent);
        // A short strike may reach the weapon before a full damage swing is recognised.
        if (Swing < 0 || !HasContactWeapon(Defender) || !IsValid(Defender.CharacterState) ||
            Defender.IsDead() || Defender.IsDefeated() || !Hero.HasDrawnMeleeWeapon()) return false;
        float Now = GetGameTimeSinceCreation();
        if (Swing == BladeRecoilSwing && Now-BladeRecoilTime < (Swing==0 ? 0.18f : 1.5f)) return false;
        BladeRecoilTarget=Defender; BladeRecoilSwing=Swing; BladeRecoilTime=Now;
        return true;
    }

    void BladeRecoilTick()
    {
        auto Defender=BladeRecoilTarget;
        BladeRecoilTarget=nullptr;
        if (!HasContactWeapon(Defender) || !IsValid(Defender.CharacterState) || Defender.IsDead() ||
            Defender.IsDefeated() || GetGameTimeSinceCreation()-BladeRecoilTime>0.12f || !Hero.HasDrawnMeleeWeapon()) return;
        FGameplayEventData Event;
        VRWeaponBlock(Defender);
        if (!IsValid(Defender) || !IsValid(Hero)) return;
        Event.EventTag=GameplayTag::Action_Deflected;
        Event.Instigator=Hero;
        Event.Target=Defender;
        GothicGAS::SendGameplayEvent(Hero,GameplayTag::Action_Deflected,Event);
        BladeRecoilCount+=1;
    }

    UPROPERTY() FHitResult EnvironmentHit;
    UPROPERTY() int WorldImpactCalls = 0;
    bool ImpactPending = false;
    float LastImpact = -1.0f;

    UFUNCTION(BlueprintCallable)
    bool QueueEnvironmentImpact(FHitResult Hit)
    {
        if (!Ready() || ImpactPending || GetGameTimeSinceCreation() - LastImpact < 0.45f ||
            !IsValid(Hit.Component) || !IsValid(Hit.GetPhysMaterial()) || !IsValid(Hit.Component.Owner) ||
            Hit.Component.Owner.GetWorld() != GetWorld() || Cast<AGothicCharacter>(Hit.Component.Owner) != nullptr) return false;
        EnvironmentHit = Hit;
        ImpactPending = true;
        return true;
    }

    FVRGuardAttack GuardAttackPose(AGothicCharacter Source) const
    {
        FVRGuardAttack Pose;
        if (!IsValid(Source) || Source.GetWorld()!=GetWorld() || !IsValid(Source.Mesh) ||
            (!Source.HasGameplayTag(GameplayTag::State_Attack) && !(Source.IsDoingAttack() && HasContactWeapon(Source)))) return Pose;
        Pose.Source=Source;
        Pose.Montage=Source.GetCurrentMontage();
        auto Anim=Source.Mesh.GetAnimInstance();
        if (IsValid(Pose.Montage) && IsValid(Anim))
        {
            Pose.Section=Anim.Montage_GetCurrentSection(Pose.Montage);
            Pose.Position=Anim.Montage_GetPosition(Pose.Montage);
        }
        auto Combat=DataModule::GetCombatDataModule(Source);
        if (IsValid(Combat) && IsValid(Combat.CurrentCombo)) Pose.ComboName=Combat.CurrentCombo.Name;
        return Pose;
    }

    void RefreshGuardAttacks()
    {
        for (int I=GuardAttacks.Num()-1; I>=0; I--)
        {
            auto Pose=GuardAttackPose(GuardAttacks[I].Source);
            if (!IsValid(Pose.Source) || Pose.ComboName!=GuardAttacks[I].ComboName || Pose.Montage!=GuardAttacks[I].Montage ||
                Pose.Section!=GuardAttacks[I].Section || Pose.Position+0.015f<GuardAttacks[I].Position)
                GuardAttacks.RemoveAt(I);
            else GuardAttacks[I].Position=Pose.Position;
        }
    }
    // Capture timing at the actual crossing, before recoil and the later damage notify.
    void RecordBladeGuard(FVRGuardAttack& Attack)
    {
        Attack.BladeContact=true;
        Attack.BladeAt=GetGameTimeSinceCreation();
        Attack.TimedBlade=Attack.BladeAt-GuardRaised<=0.235f;
    }
    int GuardDecision(AGothicCharacter Source, bool Contact, bool BladeContact)
    {
        RefreshGuardAttacks();
        for (int I=0; I<GuardAttacks.Num(); I++)
        {
            auto& A=GuardAttacks[I];
            if (A.Source!=Source) continue;
            if (BladeContact && !A.BladeContact) RecordBladeGuard(A);
            else if (BladeContact) A.BladeAt=GetGameTimeSinceCreation();
            if (!Contact && !A.BladeContact) return -1;
            if (!Contact && !A.ReactionSent && GetGameTimeSinceCreation()-A.BladeAt>0.28f) return -1;
            TimedBladeContact=A.TimedBlade;
            return 1;
        }
        if (!Contact) return -1;
        auto Attack=GuardAttackPose(Source);
        if (!IsValid(Attack.Source)) return -1;
        if (BladeContact) RecordBladeGuard(Attack);
        TimedBladeContact=Attack.TimedBlade;
        GuardAttacks.Add(Attack);
        return 1;
    }

    bool ClaimGuardReaction(AGothicCharacter Source)
    {
        // GuardDecision just matched this source to its current attack.
        // Claim before dispatch, since GAS can synchronously invoke other abilities.
        for (int I=0; I<GuardAttacks.Num(); I++)
        {
            if (GuardAttacks[I].Source!=Source) continue;
            if (GuardAttacks[I].ReactionSent) return false;
            GuardAttacks[I].ReactionSent=true;
            return true;
        }
        return false;
    }
    UFUNCTION(BlueprintCallable)
    bool ResolveVRBladeClash(AActor Actor)
    {
        auto Source=Cast<AGothicCharacter>(Actor);
        if (!Ready() || GetGameTimeSinceCreation()-BladeTime>0.12f || !IsValid(Source) ||
            !Source.HasDrawnMeleeWeapon() || Source.HasDrawnFists() || !Hero.HasDrawnMeleeWeapon() ||
            Hero.HasDrawnFists() || (!Source.HasGameplayTag(GameplayTag::State_Attack) && !Source.IsDoingAttack())) return false;
        return GuardDecision(Source,true,true)==1;
    }
    UFUNCTION(BlueprintCallable)
    void SubmitBlade(FVector A, FVector B, float Radius=3.0f, bool Recoil=false)
    {
        float Now = GetGameTimeSinceCreation();
        float Delta = Now - BladeTime;
        if (!Ready()) return;
        FVector Origin = Hero.GetActorLocation();
        FVector TipMotion = B - BladeB - (Origin - GuardOrigin);
        HasPreviousBlade = Delta > 0.001f && Delta < 0.09f && TipMotion.Size() < 40.0f && (Origin - GuardOrigin).Size() < 30.0f;
        PreviousBladeA = BladeA; PreviousBladeB = BladeB;
        float Speed = HasPreviousBlade ? TipMotion.Size() / Delta : 0.0f;
        LooseTipGesture=Speed>=135.0f && TipMotion.GetSafeNormal().DotProduct((B-A).GetSafeNormal())>0.72;
        // A short wrist lift also intercepts a descending strike with a nearly stationary tip.
        FVector GripMotion=A-BladeA-(Origin-GuardOrigin);
        FVector Motion=GripMotion.SizeSquared()>TipMotion.SizeSquared() ? GripMotion : TipMotion;
        float GuardSpeed=HasPreviousBlade && GripMotion.SizeSquared()<40*40 ? Motion.Size()/Delta : 0;
        if (!HasPreviousBlade) GuardRaised=-1000.0f;
        if (!Recoil && GuardSpeed>=65 && (!GuardMoving || Motion.DotProduct(GuardMotion)<0))
            GuardRaised=Now;
        GuardMoving=GuardSpeed>=(GuardMoving ? 35 : 65);
        GuardMotion=Motion;
        GuardOrigin = Origin;
        GuardBladeRadius=Math::Clamp(Radius,0.5f,15.0f);
        BladeA = A; BladeB = B; BladeTime = Now;
        LooseBladeDt=Delta;
    }

    bool OwnerSuspended = false;
    bool CleanupOnRebind = false;
    UPROPERTY() bool FurniturePose = false;
    UPROPERTY() bool VRBedPose = false;
    UPROPERTY() bool VRSeated = false;
    UPROPERTY() bool InteractionOwnsMovement = false;
    UPROPERTY() bool DownedPose = false;

    bool OwnerWorldAvailable() const
    {
        return IsValid(Hero) && IsValid(Hero.CharacterState) && IsValid(Hero.Mesh) &&
            IsValid(GetWorld()) && Hero.GetWorld() == GetWorld();
    }
    UPROPERTY() TArray<FGothicVRTorchProbe> TorchProbes;
    UPROPERTY() int TorchLitCount = 0;
    UPROPERTY() int TorchLitAttempts = 0;
    UPROPERTY() int TorchContactsQueued = 0;
    UPROPERTY() int TorchProbeCount = 0;
    UPROPERTY() int TorchSpotCount = 0;
    UPROPERTY() int TorchBurnerCount = 0;
    UPROPERTY() float TorchMinGap = -1.0f;
    UPROPERTY() FString TorchNearestBurner;
    UPROPERTY() FString TorchContactResult;

    UFUNCTION(BlueprintCallable)
    void ClearVRTorchProbe(int Hand)
    {
        if (!TorchProbes.IsValidIndex(Hand)) return;
        FGothicVRTorchProbe Empty;
        TorchProbes[Hand] = Empty;
    }

    UFUNCTION(BlueprintCallable)
    void SubmitVRTorchTip(int Hand, AActor Source, UNiagaraComponent Flame, FVector Base, FVector Tip)
    {
        if (!TorchProbes.IsValidIndex(Hand) || !IsValid(Source) || !IsValid(Flame)) return;
        if (TorchProbes[Hand].Source != Source) ClearVRTorchProbe(Hand);
        TorchProbes[Hand].Source = Source;
        TorchProbes[Hand].Flame = Flame;
        TorchProbes[Hand].Base = Base;
        TorchProbes[Hand].Tip = Tip;
        TorchProbes[Hand].SampleTime = GetGameTimeSinceCreation();
        TorchProbes[Hand].Pending = true;
    }

    void RefreshTorchBurners(FGothicVRTorchProbe& Probe, float Now)
    {
        Probe.SearchTime = Now;
        Probe.SearchPoint = Probe.Tip;
        Probe.Burners.Reset();
        TorchProbeCount += 1;
        // A standing character's interaction spot can be metres from the wick.
        // An unlit flame need not produce a collision body in a physics overlap.
        TArray<AActor> Actors;
        auto Spots = InteractionSpots::FindSpotsInRadius(Probe.Tip, 380.0f);
        TorchSpotCount = 0;
        for (auto Spot : Spots)
        {
            if (!Spot.IsActionPossibleHere(GameplayTag::Action_StartFire)) continue;
            auto Target = Cast<AInteractiveGasObjectActor>(Spot.ActorToInteractWith);
            if (!IsValid(Target) || Target.GetWorld() != GetWorld()) continue;
            TorchSpotCount += 1;
            Actors.AddUnique(Target);
        }
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic);
        Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<AActor> Ignore;
        Ignore.Add(Hero);
        TArray<AActor> Physical;
        System::SphereOverlapActors(Probe.Tip, 105.0f, Types, AInteractiveGasObjectActor::StaticClass(), Ignore, Physical);
        for (auto Actor : Physical)
        {
            auto Target = Cast<AInteractiveGasObjectActor>(Actor);
            if (!IsValid(Target) || Target.GetWorld() != GetWorld()) continue;
            auto Definition = Target.GetInteractiveObjectDefinition();
            if (IsValid(Definition) && Definition.m_DefaultInteraction == GameplayTag::Action_StartFire)
                Actors.AddUnique(Target);
        }
        for (auto Actor : Actors)
        {
            if (!IsValid(Actor.RootComponent) || Actor.RootComponent.ComponentHasTag(n"InnosPray")) continue;
            TArray<UPrimitiveComponent> Parts;
            Actor.GetComponentsByClass(UPrimitiveComponent::StaticClass(), Parts);
            for (auto Part : Parts)
            {
                if (!IsValid(Part)) continue;
                FString PartName = Part.GetName().ToString();
                if (PartName.StartsWith("FirePlane") || PartName.StartsWith("Spells Collision"))
                    Probe.Burners.Add(Part);
            }
        }
        TorchBurnerCount = Probe.Burners.Num();
    }

    void ResolveTorchTip(FGothicVRTorchProbe& Probe, float Now)
    {
        if (!Probe.Pending) return;
        Probe.Pending = false;
        if (!Ready() || Now - Probe.SampleTime > 0.2f || !IsValid(Probe.Source) ||
            !IsValid(Probe.Flame) || !Probe.Flame.IsActive() || Probe.Source.GetWorld() != GetWorld() ||
            !IsValid(Probe.Flame.GetOwner()) || Probe.Flame.GetOwner().GetWorld() != GetWorld() ||
            (Hero.GetActorLocation() - Probe.Tip).Size() > 260.0f) return;
        if (Now - Probe.SearchTime >= 0.55f ||
            (Now - Probe.SearchTime >= 0.10f && (Probe.SearchPoint - Probe.Tip).Size() > 32.0f))
            RefreshTorchBurners(Probe, Now);
        UPrimitiveComponent Nearest;
        FVector Wick;
        float Gap = 10000.f;
        for (auto Part : Probe.Burners)
        {
            if (!IsValid(Part) || !IsValid(Part.GetOwner())) continue;
            FVector Anchor = Part.GetWorldLocation();
            FVector E = Part.GetBounds().BoxExtent;
            FVector D = Probe.Tip - Anchor;
            bool Shape = Part.GetName().ToString().StartsWith("Spells Collision");
            float MaxZ = Shape ? Math::Min(12.0, E.Z) : 0.0;
            FVector Q = Anchor + FVector(Math::Clamp(D.X, -Math::Min(42.0, E.X), Math::Min(42.0, E.X)),
                Math::Clamp(D.Y, -Math::Min(42.0, E.Y), Math::Min(42.0, E.Y)),
                Math::Clamp(D.Z, -MaxZ, MaxZ));
            float Distance = (Q - Probe.Tip).Size();
            if (Distance < Gap) { Nearest = Part; Gap = Distance; Wick = Q; }
        }
        if (IsValid(Nearest) && (TorchMinGap < 0.0f || Gap < TorchMinGap))
        {
            TorchMinGap = Gap;
            TorchNearestBurner = Nearest.GetFullName();
        }
        if (!IsValid(Nearest) || Gap > 13.0f)
        {
            if (Gap > 22.0f) Probe.Latched = nullptr;
            return;
        }
        auto Target = Cast<AInteractiveGasObjectActor>(Nearest.GetOwner());
        if (!IsValid(Target) || Target == Probe.Latched) return;
        TArray<AActor> Ignore;
        Ignore.Add(Hero); Ignore.Add(Probe.Source); Ignore.Add(Probe.Flame.GetOwner()); Ignore.Add(Target);
        // Trace from behind the flame; an overlap on the far side of thin stone
        // must not ignite even when the tip and the selected wick coincide.
        FVector Start = Probe.Tip + (Probe.Base - Probe.Tip).GetSafeNormal() * 8.0f;
        FHitResult Block;
        if (System::LineTraceSingle(Start, Wick, ETraceTypeQuery::Visibility, true, Ignore, EDrawDebugTrace::None, Block, true))
        {
            TorchContactResult = "occluded";
            return;
        }
        Probe.Latched = Target;
        TorchContactsQueued += 1;
        auto Interaction = Target.GetInteractiveComponent();
        TorchContactResult = "interaction_disabled";
        if (!IsValid(Interaction) || Interaction.GetForceDisableInteraction() ||
            !Interaction.IsUsable() || Interaction.IsBeingUsed()) return;
        // A placed interaction spot may add requirements beyond the shared
        // object definition. Respect them at contact without claiming the spot.
        bool HasSpot = false;
        bool Claimable = false;
        auto NearbySpots = InteractionSpots::FindSpotsInRadius(Probe.Tip, 380.0f);
        for (auto Spot : NearbySpots)
        {
            if (!Spot.IsActionPossibleHere(GameplayTag::Action_StartFire) ||
                Cast<AInteractiveGasObjectActor>(Spot.ActorToInteractWith) != Target) continue;
            HasSpot = true;
            if (Spot.CanBeClaimedBy(Hero.CharacterState, GameplayTag::Action_StartFire))
            {
                Claimable = true;
                break;
            }
        }
        if (HasSpot && !Claimable)
        {
            TorchContactResult = "spot_unavailable";
            return;
        }
        auto Fire = Target.GetFireComponent();
        TorchContactResult = "already_lit_or_missing_fire";
        if (!IsValid(Fire) || Fire.IsFireOn()) return;
        TorchLitAttempts += 1;
        Target.SetLit(true, true);
        TorchContactResult = Fire.IsFireOn() ? "lit" : "requested";
        if (Fire.IsFireOn()) TorchLitCount += 1;
    }

    UPROPERTY() TArray<FGothicVRGroundTorch> GroundTorches;
    UPROPERTY() FString VRGroundTorchResult;
    UPROPERTY() int VRGroundTorchSerial = 0;
    UPROPERTY() bool VRGroundFlameVisible = false;
    UPROPERTY() float32 VRGroundLightIntensity = 0;
    UPROPERTY() bool VRGroundFadeCleared = false;
    UPROPERTY() int VRGroundFadeRequests = 0;

    UFUNCTION(BlueprintCallable)
    AActor GetVRPendingTorchFade() const
    {
        for (int I = 0; I < GroundTorches.Num(); I++)
            if (GroundTorches[I].FadePending && IsValid(GroundTorches[I].Wick) && IsValid(GroundTorches[I].Wick.ChildActor))
                return GroundTorches[I].Wick.ChildActor;
        return nullptr;
    }

    UFUNCTION(BlueprintCallable)
    void AcknowledgeVRTorchFade(AActor FireActor, bool Cleared)
    {
        for (auto& Watch : GroundTorches)
        {
            if (!Watch.FadePending || !IsValid(Watch.Wick) || Watch.Wick.ChildActor != FireActor) continue;
            Watch.FadeAcknowledged = true;
            Watch.FadePending = false;
            Watch.FadeCleared = Cleared;
        }
    }

    UFUNCTION(BlueprintCallable)
    void QueueVRGroundTorch(AActor Item, UChildActorComponent Wick, bool AlreadyLit)
    {
        if (!IsValid(Item) || !IsValid(Wick) || Wick.GetOwner() != Item || Item.GetWorld() != GetWorld()) return;
        for (int I = GroundTorches.Num()-1; I >= 0; I--)
            if (!IsValid(GroundTorches[I].Item) || GroundTorches[I].Item == Item) GroundTorches.RemoveAt(I);
        FGothicVRGroundTorch Watch;
        Watch.Item = Item;
        Watch.Wick = Wick;
        Watch.TransferFlame = !AlreadyLit;
        Watch.Expires = GetGameTimeSinceCreation() + 30.0f;
        Watch.NextSample = GetGameTimeSinceCreation();
        GroundTorches.Add(Watch);
    }

    FName GroundTorchSurface(FVector At, TArray<AActor>& Ignore)
    {
        FHitResult Hit;
        if (!System::LineTraceSingle(At + FVector(0,0,3), At - FVector(0,0,7),
                                     ETraceTypeQuery::Visibility, true, Ignore, EDrawDebugTrace::None, Hit, true) ||
            !IsValid(Hit.GetPhysMaterial())) return NAME_None;
        return Hit.GetPhysMaterial().GetName();
    }

    bool GroundTorchLanded(FGothicVRGroundTorch& Watch, float Now)
    {
        if (Now < Watch.NextSample) return false;
        if (!IsValid(Watch.Item) || !IsValid(Watch.Wick) || Watch.Item.GetWorld() != GetWorld() ||
            IsValid(Watch.Item.GetAttachParentActor()) || (!Watch.DryMonitored && Now > Watch.Expires)) return true;
        Watch.NextSample = Now + 0.1f;
        auto FireActor = Watch.Wick.ChildActor;
        if (!IsValid(FireActor)) return false;
        auto Flame = UNiagaraComponent::Get(FireActor);
        if (!IsValid(Flame)) return false;
        auto Light = UPointLightComponent::Get(FireActor);
        if (Watch.DryMonitored)
        {
            bool Visible = !FireActor.bHidden && Flame.IsVisible() && Flame.IsActive();
            bool Moved = (Watch.Wick.GetWorldLocation()-Watch.LastDryPoint).SizeSquared() > 1.0f;
            // A native torch-start message may extinguish an older dry torch.
            // Inspect once per second. Rearm only on an actual on-to-off edge
            // after rechecking its present surface and water volume.
            bool Dark = Visible && IsValid(Light) && (!Light.IsVisible() || Light.bHiddenInGame || Light.Intensity <= 0.0f);
            if (!Moved && !Dark && (!Watch.LastVisible || Visible))
            {
                Watch.LastVisible = Visible;
                Watch.NextSample = Now + 1.0f;
                return false;
            }
            Watch.DryMonitored = false;
            Watch.GroundRestored = false;
            Watch.GroundSamples = 0;
            Watch.Expires = Now + 30.0f;
        }
        TArray<AActor> Ignore;
        Ignore.Add(Watch.Item);
        Ignore.Add(FireActor);
        if (IsValid(Hero)) Ignore.Add(Hero);
        FName Surface = GroundTorchSurface(Watch.Wick.GetWorldLocation(), Ignore);
        if (Surface != n"PM_Mud" && Surface != n"PM_Water")
        {
            FName Base = GroundTorchSurface(Watch.Item.GetActorLocation(), Ignore);
            if (Surface == NAME_None || Base == n"PM_Mud" || Base == n"PM_Water") Surface = Base;
        }
        // BP_ItemVisualWorld uses MagicScriptLibrary.IsWater on overlapping
        // actors. A submerged torch need not be within 7 cm of the riverbed.
        TArray<AActor> Overlaps;
        Watch.Item.GetOverlappingActors(Overlaps);
        for (auto Other : Overlaps)
        {
            if (IsValid(Other) && MagicScript::IsWater(Other)) { Surface = n"PM_Water"; break; }
        }
        bool IsWetLanding = Surface == n"PM_Mud" || Surface == n"PM_Water";
        if (Surface == NAME_None) Watch.GroundSamples = 0;
        else Watch.GroundSamples++;
        bool DrySettled = !IsWetLanding && Watch.GroundSamples >= 6;
        if (IsWetLanding)
        {
            Flame.Deactivate();
            FireActor.SetActorHiddenInGame(true);
            if (IsValid(Light))
            {
                Light.SetVisibility(false);
                Light.SetIntensity(0.0f);
            }
        }
        else if (Watch.TransferFlame || (DrySettled && !Watch.GroundRestored))
        {
            // The stock child has a separate BP bool ToExtinguish. Merely
            // calling its SetFireActive event does not clear that fade.
            if (!Watch.FadeAcknowledged)
            {
                if (!Watch.FadePending)
                {
                    Watch.FadePending = true;
                    Watch.FadeDeadline = Now + 0.3f;
                    VRGroundFadeRequests++;
                }
                if (Now < Watch.FadeDeadline) return false;
            }
            Watch.FadePending = false;
            Watch.FadeAcknowledged = false;
            FireActor.SetActorHiddenInGame(false);
            Flame.SetHiddenInGame(false);
            Flame.SetVisibility(true);
            if (!Flame.IsActive()) Flame.Activate(true);
            if (IsValid(Light))
            {
                // The Build106 world variant has a visible, zero-intensity light.
                // Its held counterpart starts at 50. Preserve the authored world
                // radius, shadow flags and any positive intensity set by Gothic.
                Light.SetHiddenInGame(false);
                Light.SetVisibility(true);
                if (Light.Intensity <= 0.0f) Light.SetIntensity(50.0f);
            }
            Watch.TransferFlame = false;
            if (DrySettled) Watch.GroundRestored = true;
        }
        if (!IsWetLanding && (!Watch.GroundRestored || Watch.GroundSamples < 11)) return false;
        VRGroundFlameVisible = !FireActor.bHidden && Flame.IsVisible() && Flame.IsActive();
        VRGroundLightIntensity = IsValid(Light) && Light.IsVisible() && !Light.bHiddenInGame ? Light.Intensity : 0.0f;
        VRGroundFadeCleared = Watch.FadeCleared;
        VRGroundTorchResult = IsWetLanding ? "extinguished:" : "dry:";
        VRGroundTorchResult += Surface.ToString();
        VRGroundTorchSerial++;
        if (IsWetLanding) return true;
        Watch.LastVisible = VRGroundFlameVisible;
        Watch.LastDryPoint = Watch.Wick.GetWorldLocation();
        Watch.DryMonitored = true;
        Watch.NextSample = Now + 1.0f;
        return false;
    }

    void GroundTorchTick()
    {
        for (int I = GroundTorches.Num()-1; I >= 0; I--)
            if (GroundTorchLanded(GroundTorches[I], GetGameTimeSinceCreation())) GroundTorches.RemoveAt(I);
    }

    void TorchContactTick()
    {
        for (int Hand = 0; Hand < TorchProbes.Num(); Hand++)
        {
            ResolveTorchTip(TorchProbes[Hand], GetGameTimeSinceCreation());
        }
    }

    bool Ready() const
    {
        return Enabled && OwnerWorldAvailable() &&
            !Hero.IsDead() && GetGameTimeSinceCreation() - Heartbeat < 0.3f;
    }

    UPROPERTY() TArray<AItemVisualWorld> WorldTheftsPending;
    UPROPERTY() TArray<AItemVisualWorld> WorldStowsPending;
    UPROPERTY() TArray<AItemVisualWorld> WorldDropsPending;
    UPROPERTY() TArray<FVRSeenWorldTheft> SeenWorldThefts;
    UPROPERTY() int WorldTheftWitnesses=0;
    UPROPERTY() int WorldTheftReceipt=-1;
    UPROPERTY() int WorldTheftNotified=0;
    bool FocusForeignItem=false;

    UFUNCTION(BlueprintCallable)
    int GetVRWorldItemAccess(AGothicCharacter Pawn, AActor Actor) const
    {
        auto Item=Cast<AItemVisualWorld>(Actor);
        if (!IsValid(Item) || !IsValid(Pawn) || Pawn!=Hero || !IsValid(Pawn.CharacterState) ||
            Item.GetWorld()!=Pawn.GetWorld() || !IsValid(Item.GetItemDefinition())) return -1;
        if (WorldStowsPending.Contains(Item)) return -1;
        auto Ownership=UOwnershipSubsystem::Get();
        if (!IsValid(Ownership)) return -1;
        auto Relation=Ownership.GetOwnershipRelationOfItemInWorld(Pawn.CharacterState,Item);
        // Build106 can return several owners. Its crime registry exempts an
        // item when the hero or the hero's guild is also one of the owners.
        int Flags=int(Relation);
        return (Flags & int(EOwnershipRelationFlags::Other))!=0 &&
            (Flags & int(EOwnershipRelationFlags::Myself))==0 ? 1 : 0;
    }

    UFUNCTION(BlueprintCallable)
    AActor VRWorldUseFocus(AGothicCharacter Pawn) const
    {
        if (!IsValid(Pawn) || Pawn!=Hero || Pawn.GetWorld()!=GetWorld()) return nullptr;
        auto Sensor=UInteractSensor::Get(Pawn);
        return IsValid(Sensor) ? Sensor.GetNearestInteraction() : nullptr;
    }

    UFUNCTION(BlueprintCallable)
    bool VRItemRequiresHand(AGothicCharacter Pawn, AActor Target) const
    {
        auto Item=Cast<AItemVisualWorld>(Target);
        if (!IsValid(Item)) return false;
        auto Claim=UVRWorldItemClaim::Get(Item);
        return (IsValid(Claim) && Claim.Reported) || WorldTheftsPending.Contains(Item) ||
            GetVRWorldItemAccess(Pawn,Item)!=0;
    }

    UFUNCTION(BlueprintCallable)
    bool VRWorldPickupNeedsHand(AGothicCharacter Pawn) const
    {
        return VRItemRequiresHand(Pawn,VRWorldUseFocus(Pawn));
    }

    UPROPERTY() AActor PendingWorldUse;
    float WorldUseDeadline=0;
    bool CanUseWorldFocus(AGothicCharacter Pawn,AActor Expected) const
    {
        return Ready() && Pawn==Hero && !Gameplay::IsGamePaused() && !Pawn.IsDefeated() &&
            !Pawn.IsInConversation() && !InteractionOwnsMovement && IsValid(Expected) &&
            Expected.GetWorld()==GetWorld() && VRWorldUseFocus(Pawn)==Expected && !VRItemRequiresHand(Pawn,Expected);
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRWorldUse(AGothicCharacter Pawn, AActor Expected)
    {
        if (IsValid(PendingWorldUse) || !CanUseWorldFocus(Pawn,Expected)) return false;
        PendingWorldUse=Expected;
        WorldUseDeadline=Gameplay::GetRealTimeSeconds()+.25f;
        return true;
    }

    void CommitVRWorldUse()
    {
        auto Expected=PendingWorldUse;
        PendingWorldUse=nullptr;
        if (Gameplay::GetRealTimeSeconds()>WorldUseDeadline || !CanUseWorldFocus(Hero,Expected)) return;
        auto Sensor=UInteractSensor::Get(Hero);
        auto ASC=Hero.GetGothicAbilitySystemComponent();
        if (IsValid(Sensor) && Sensor.CanInteract() && IsValid(ASC))
            ASC.TryActivateAbilityByClass(UGameplayAbilityInteract::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRStowWorldItem(AGothicCharacter Pawn,AActor Actor)
    {
        auto Item=Cast<AItemVisualWorld>(Actor);
        if (!Ready() || !IsValid(Item) || Pawn!=Hero || Item.GetWorld()!=GetWorld() ||
            !IsValid(DataModule::GetContainerDataModule(Pawn)) || !IsValid(Item.GetItemDefinition())) return false;
        auto Claim=UVRWorldItemClaim::Get(Item);
        if (!(IsValid(Claim) && Claim.Reported) && !WorldTheftsPending.Contains(Item)) return false;
        WorldDropsPending.Remove(Item);
        WorldStowsPending.AddUnique(Item);
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRWorldItemTheft(AGothicCharacter Pawn, AActor Actor)
    {
        auto Item=Cast<AItemVisualWorld>(Actor);
        if (!Ready() || GetVRWorldItemAccess(Pawn,Item)!=1 || !IsValid(Pawn.Perception)) return false;
        auto Claim=UVRWorldItemClaim::Get(Item);
        WorldDropsPending.Remove(Item);
        if ((IsValid(Claim) && Claim.Reported) || WorldTheftsPending.Contains(Item)) return true;
        WorldTheftsPending.Add(Item);
        return true;
    }

    UFUNCTION(BlueprintCallable)
    void QueueVRWorldItemDrop(AGothicCharacter Pawn,AActor Actor)
    {
        auto Item=Cast<AItemVisualWorld>(Actor);
        if (Pawn!=Hero || !IsValid(Item) || Item.GetWorld()!=GetWorld() || WorldStowsPending.Contains(Item)) return;
        auto Claim=UVRWorldItemClaim::Get(Item);
        if ((IsValid(Claim) && Claim.Reported) || WorldTheftsPending.Contains(Item)) WorldDropsPending.AddUnique(Item);
    }

    void WorldTheftTick()
    {
        auto Items=WorldTheftsPending;
        WorldTheftsPending.Empty();
        for (auto Item : Items)
        {
            if (!IsValid(Item) || Item.GetWorld()!=GetWorld() || !IsValid(Hero.Perception)) continue;
            auto Claim=UVRWorldItemClaim::GetOrCreate(Item);
            if (!IsValid(Claim) || Claim.Reported) continue;
            Claim.Reported=true;
            FVRSeenWorldTheft Seen;
            auto Nearby=UNearbyActorsSubsystem::Get();
            if (IsValid(Nearby))
            {
                for (auto Actor : Nearby.FindActorsOfClassInRadius(AGothicCharacter,Hero.GetActorLocation(),2400.0f))
                {
                    auto Observer=Cast<AGothicCharacter>(Actor);
                    if (!IsValid(Observer) || Observer==Hero || !Observer.IsHuman() || Observer.IsDead() ||
                        Observer.IsDefeated() || !IsValid(Observer.CharacterState) || !IsValid(Observer.Controller)) continue;
                    if (Observer.CharacterState.CanSeeCharacter(Hero.CharacterState) && Observer.Controller.LineOfSightTo(Hero))
                        Seen.Witnesses.AddUnique(Observer);
                }
            }
            auto Memory=UCrimeMemorySubsystem::Get(Hero.CharacterState);
            WorldTheftWitnesses=Seen.Witnesses.Num();
            WorldTheftReceipt=-1;
            WorldTheftNotified=0;
            if (!Seen.Witnesses.IsEmpty() && IsValid(Memory)) {
                // Crime IDs are signed opaque keys, including negative values.
                Seen.PriorIDs=Memory.GetAllCrimesCommitedBy(Hero.CharacterState);
                Seen.ItemClass=Item.m_WorldItemDefinition;
                Seen.Due=GetGameTimeSinceCreation()+0.40f;
                Seen.Expires=Seen.Due+1.6f;
                SeenWorldThefts.Add(Seen);
            }
            Hero.Perception.ReportPerceptionEvent(GameplayTag::Perception_Character_PickUpItem,
                Item.GetActorLocation(),Hero,TargetActor=Item,InstigatorActor=Hero,AffectedActor=Item);
        }
        auto Drops=WorldDropsPending;
        WorldDropsPending.Empty();
        for (auto Item : Drops)
        {
            if (!IsValid(Item) || Item.GetWorld()!=GetWorld()) continue;
            auto Claim=UVRWorldItemClaim::Get(Item);
            if (!IsValid(Claim) || !Claim.Reported) continue;
            Claim.Reported=false;
            if (IsValid(Hero.Perception)) Hero.Perception.ReportPerceptionEvent(GameplayTag::Perception_Character_DropItem,
                Item.GetActorLocation(),Hero,TargetActor=Item,InstigatorActor=Hero);
        }
        auto Stows=WorldStowsPending;
        WorldStowsPending.Empty();
        for (auto Item : Stows)
        {
            if (!IsValid(Item) || Item.GetWorld()!=GetWorld()) continue;
            auto Container=DataModule::GetContainerDataModule(Hero);
            auto Claim=UVRWorldItemClaim::Get(Item);
            if (IsValid(Container) && IsValid(Claim) && Claim.Reported)
                Container.Server_PickWorldItem(Item,true,nullptr,false,0.0f,true);
        }
    }

    void WorldTheftWitnessTick()
    {
        float Now=GetGameTimeSinceCreation();
        if (Now<SeenWorldThefts[0].Due) return;
        auto Memory=UCrimeMemorySubsystem::Get(Hero.CharacterState);
        auto Crimes=Cast<UCrimeProcessingSubsystem_Human>(UCrimeProcessingSubsystem_Human::Get());
        if (!IsValid(Memory) || !IsValid(Crimes)) { SeenWorldThefts.Empty();return; }
        auto IDs=Memory.GetAllCrimesCommitedBy(Hero.CharacterState);
        while (!SeenWorldThefts.IsEmpty() && Now>=SeenWorldThefts[0].Due)
        {
            auto Seen=SeenWorldThefts[0];
            bool Found=false;
            for (int ID : IDs)
            {
                if (Seen.PriorIDs.Contains(ID)) continue;
                FGlobalCrimeDataEntry Global;
                if (!Memory.GetCrimeByID(Global,ID) || Global.bIsForgiven ||
                    Global.ItemDefinitionClass!=Seen.ItemClass || Global.CrimeType!=GameplayTag::Crime_Theft) continue;
                Found=true;
                WorldTheftReceipt=Global.ID;
                for (auto Observer : Seen.Witnesses)
                {
                    if (GothicVRWorldTheft::AssessMissingWitness(Memory,Crimes,Hero,Observer,Global)) WorldTheftNotified++;
                }
                for (int J=1; J<SeenWorldThefts.Num(); ++J) {
                    if (SeenWorldThefts[J].ItemClass==Seen.ItemClass)
                        SeenWorldThefts[J].PriorIDs.AddUnique(Global.ID);
                }
                break;
            }
            if (!Found && Now<Seen.Expires) {
                SeenWorldThefts[0].Due=Now+0.15f;
                break;
            }
            SeenWorldThefts.RemoveAt(0);
        }
    }

    UFUNCTION(BlueprintCallable)
    int GetVRRangedTraining(AGothicCharacter Pawn, bool Crossbow) const
    {
        if (!IsValid(Pawn) || Pawn != Hero || !IsValid(Pawn.CharacterState)) return 0;
        if (Crossbow)
        {
            if (Pawn.IsCrossbowMaster()) return 2;
            return Pawn.IsCrossbowTrained() ? 1 : 0;
        }
        if (Pawn.IsBowMaster()) return 2;
        return Pawn.IsBowTrained() ? 1 : 0;
    }

    int HandTargetState(AGothicCharacter Target) const
    {
        if (Target.IsDead()) return 2;
        return Target.IsDefeated() ? 1 : 0;
    }

    UPROPERTY() UFMODEvent FistImpactEvent;
    // Keep only shared assets on this world owner. Decals, instances and
    // per-actor tint still belong to the target. Each step runs at most once.
    UPROPERTY() UMaterialInterface VRImpactMaterial;
    UPROPERTY() UNiagaraSystem VRDefaultBurst;
    UPROPERTY() UNiagaraSystem VRTintedBurst;
    UPROPERTY() int VRWarmStage=0;
    UPROPERTY() int VRMarkSerial=0;
    float VRNextWarm=2.0f;
    void WarmContactAssets(float Now,float Delta)
    {
        if (VRWarmStage>=11 || Now<VRNextWarm || Delta>0.025f || WarmTime>0.88f ||
            CombatVoiceWindow || !MeleeHits.IsEmpty() || !BladeMarksPending.IsEmpty() ||
            Hero.IsInCombat() || Hero.IsDoingAttack() || Hero.IsInConversation()) return;
        VRNextWarm=Now+0.65f;
        VRWarmStage++;
        if (VRWarmStage==1 && !IsValid(FistImpactEvent))
            FistImpactEvent=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Physics/Impacts/Melee/SFX_PHYSICS_Impacts_Melee.SFX_PHYSICS_Impacts_Melee"));
        if (VRWarmStage==2 && !IsValid(VRImpactMaterial))
            VRImpactMaterial=GothicVRBladeMarks::LoadMarkMaterial();
        if (VRWarmStage==3 && !IsValid(VRDefaultBurst))
            VRDefaultBurst=GothicVRBloodPalette::Burst(FLinearColor(1,0,0,1));
        if (VRWarmStage==4 && !IsValid(VRTintedBurst))
            VRTintedBurst=GothicVRBloodPalette::Burst(FLinearColor(0,1,0,1));
        if (VRWarmStage==5)
            VRMetalClash=Cast<UNiagaraSystem>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Combat/NiagaraSystems/Parry/P_Deflect_Metal.P_Deflect_Metal"));
        if (VRWarmStage>=6) WarmGuardClip(VRWarmStage-6);
    }
    UPROPERTY() UGothicVRHeadReaction HeadReaction;
    UPROPERTY() TArray<UFMODEvent> PalmSounds;
    UPROPERTY() UFMODEvent FinishCry;
    UPROPERTY() UFMODEvent DeathBreath;
    UPROPERTY() TArray<FGothicVRBodyInput> Slaps;
    TArray<float> NextSlap;
    UPROPERTY() int RestingSlapSounds = 0;
    UPROPERTY() int StandingSlapSounds = 0;
    UPROPERTY() int PalmFileSounds = 0;
    FString PalmSoundDirectory="GothicVRHandAudio/";
    UPROPERTY() int SlapVariantMask = 0;
    UPROPERTY() int FinishCrySounds = 0;
    UPROPERTY() int DeathBreathSounds = 0;

    void WarmContactSound(int Index)
    {
        if (PalmSounds.Num()!=2) PalmSounds.SetNum(2);
        if (Index==0 && !IsValid(PalmSounds[0])) PalmSounds[0]=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Actions/Clap/SFX_ACTION_Clap_Single.SFX_ACTION_Clap_Single"));
        if (Index==1 && !IsValid(PalmSounds[1])) PalmSounds[1]=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/VO/VO_Smalltalk.VO_Smalltalk"));
        if (Index==3 && !IsValid(FinishCry)) FinishCry=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Actions/SFX_ACTIONS_Death_NPC.SFX_ACTIONS_Death_NPC"));
        if (Index==4 && !IsValid(DeathBreath)) DeathBreath=Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Actions/WarmHands/SFX_ACTION_WarmHands_Exhale.SFX_ACTION_WarmHands_Exhale"));
    }

    bool PlayContactSound(AGothicCharacter Target,UFMODEvent Event,FName Bone,FVector Point,float32 Gain,float32 Pitch=1.0f,FString Sample="")
    {
        if (!IsValid(Target.Mesh) || !IsValid(Event)) return false;
        auto Sound=FMODBlueprint::PlayEventAttached(Event,Target.Mesh,Bone,Point,EAttachLocation::KeepWorldPosition,true,false,true);
        if (!IsValid(Sound)) return false;
        if (!Sample.IsEmpty()) Sound.SetProgrammerSoundName(Sample);
        Sound.Play();
        if (!Sound.IsPlaying()) { Sound.DestroyComponent(Sound);return false; }
        Sound.SetVolume(Gain);
        if (Pitch!=1.0f) Sound.SetPitch(Pitch);
        return true;
    }

    void SlapTick(float Now)
    {
        for (int I=0; I<Slaps.Num(); ++I)
        {
            auto Hit=Slaps[I];
            if (!IsValid(Hit.Target)) continue;
            FGothicVRBodyInput Empty; Slaps[I]=Empty;
            auto T=Hit.Target;
            if (!Ready() || Now-Hit.Time>0.15f || T.GetWorld()!=GetWorld() || !IsValid(T.CharacterState) ||
                T.IsInConversation() || Hero.IsInConversation() || Hero.IsDefeated() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic) ||
                (Hit.Point-Hero.GetActorLocation()).SizeSquared()>240*240) continue;
            int Variant=(StandingSlapSounds+RestingSlapSounds)%6;
            bool Played=false;
            if ((Variant%2)==1)
            {
                WarmContactSound(1);
                FString File=PalmSoundDirectory+(Variant==1 ? "PalmClose.wav" : (Variant==3 ? "PalmFlat.wav" : "PalmFull.wav"));
                if (FPaths::FileExists(FPaths::ProjectContentDir()+File))
                    Played=PlayContactSound(T,PalmSounds[1],Hit.Bone,Hit.Point,1.15f,1.0f,File);
                if (Played) PalmFileSounds++;
            }
            if (!Played)
            {
                WarmContactSound(0);
                float32 Pitch=Variant==2 ? 1.06f : (Variant==4 ? 0.97f : 1.0f);
                if (!PlayContactSound(T,PalmSounds[0],Hit.Bone,Hit.Point,1.26f,Pitch)) continue;
            }
            SlapVariantMask |= 1 << Variant;
            if (HandTargetState(T)==0) StandingSlapSounds++; else RestingSlapSounds++;
        }
    }

    void SoundFistAt(FVector Point)
    {
        SoundBodyHitAt(Point,1.0f);
    }

    bool SoundBodyHitAt(FVector Point,float32 WeaponParameter)
    {
        if (!IsValid(FistImpactEvent))
            FistImpactEvent = Cast<UFMODEvent>(LoadObject(nullptr,"/Game/FMOD/Events/SFX/Physics/Impacts/Melee/SFX_PHYSICS_Impacts_Melee.SFX_PHYSICS_Impacts_Melee"));
        if (!IsValid(FistImpactEvent)) return false;
        FTransform Position;
        Position.SetLocation(Point);
        auto Sound = FMODBlueprint::PlayEventAtLocation(this,FistImpactEvent,Position,false);
        if (!FMODBlueprint::EventInstanceIsValid(Sound)) return false;
        FMODBlueprint::EventInstanceSetParameter(Sound,n"IMP_sourceWeapon",WeaponParameter);
        FMODBlueprint::EventInstanceSetParameter(Sound,n"IMP_targetArmor",1.0f);
        // The FMOD Blueprint wrapper releases the one-shot when playback starts.
        FMODBlueprint::EventInstancePlay(Sound);
        return true;
    }

    void ResolveHandContacts(float Now)
    {
        for (int I = HandDefeats.Num()-1; I >= 0; I--)
        {
            auto Target = HandDefeats[I].Target;
            if (!IsValid(Target) || Target.GetWorld() != GetWorld() || !IsValid(Target.CharacterState) || HandTargetState(Target) != 1)
                HandDefeats.RemoveAt(I);
        }
        for (int I = PendingHandImpacts.Num()-1; I >= 0; I--)
        {
            auto Hit = PendingHandImpacts[I];
            auto Target = Hit.Target;
            if (!Ready() || !IsValid(Target) || Target.GetWorld() != GetWorld() || !IsValid(Target.CharacterState) ||
                !IsValid(Target.Mesh) || HandTargetState(Target) != Hit.StrikeState || Now-Hit.Time > 0.5f)
            { PendingHandImpacts.RemoveAt(I); continue; }
            FName Bone = SimulatedBone(Target.Mesh, Hit.Bone);
            if (Bone == n"None") continue;
            PendingHandImpacts.RemoveAt(I);
            if ((Target.Mesh.GetSocketLocation(Bone)-Hit.Point).Size() > 60.0f) continue;
            FVector Center = Target.Mesh.GetCenterOfMass(Bone);
            float Mass = Math::Clamp(float(Target.Mesh.GetBoneMass(Bone)),0.1f,35.0f);
            FVector Kick = (Hit.Velocity * (0.38f * StrengthScale)).GetClampedToMaxSize(155.0f);
            FVector Contact = Center + (Hit.Point-Center).GetClampedToMaxSize(8.0f);
            Target.Mesh.AddImpulseAtLocation((Kick*Mass).GetClampedToMaxSize(3000.0f), Contact, Bone);
            HandBodyImpulses += 1;
        }
        for (int I = PendingFistBounties.Num()-1; I >= 0; I--)
        {
            auto Hit = PendingFistBounties[I];
            auto Target = Hit.Target;
            if (!Ready() || !IsValid(Target) || Target.GetWorld() != GetWorld() || !IsValid(Target.CharacterState) ||
                Target.IsDead() || Now-Hit.Time > 1.0f)
            { PendingFistBounties.RemoveAt(I); continue; }
            if (Now-Hit.Time < 0.12f || !Target.IsDefeated()) continue;
            PendingFistBounties.RemoveAt(I);
            auto Combat = DataModule::GetCombatDataModule(Target);
            auto ASC = Target.GetGothicAbilitySystemComponent();
            if (!IsValid(Combat) || Combat.GetLastAttackerCharacter() != Hero || !IsValid(ASC) ||
                !IsValid(Hero.CharacterState) || Target.CharacterState.HasGameplayTag(GameplayTag::State_KillBountyGranted)) continue;
            int Amount = int(Target.CharacterState.GetXPKillOrDefeatBountyAttribute());
            if (Amount <= 0) continue;
            ASC.AddTag(GameplayTag::State_KillBountyGranted);
            FistDefeatXP += Amount;
            Hero.CharacterState.GiveExperience(Amount);
        }
    }

    void StrikeRestingBody(FGothicVRBodyInput Hit)
    {
        auto Target = Hit.Target;
        if (Hit.StrikeState == 2) WakeCorpseContact(Target, Hit.Bone);
        else if (OwnDownedPose(Target, Target.Mesh))
        {
            RefreshDownedRecovery(Target,true);
            int Slot = BeginDowned(Target, Hit.Time);
            if (Slot >= 0)
            {
                DownedBodies[Slot].LastTouch = Hit.Time;
                FVector FloorCenter;
                bool Passive=IsValid(HeadReaction) && Target.IsHuman() &&
                    (DownedBodies[Slot].PassiveNeck!=n"None" || HipFloorCenter(Target,Target.Mesh.GetSocketLocation(n"pelvis"),FloorCenter,true)) &&
                    HeadReaction.ReleaseDownedNeck(Target,DownedBodies[Slot]);
                if (!Passive || (Target.Mesh.GetSocketLocation(n"head")-Hit.Point).SizeSquared()>28*28)
                    EnableDownedTorso(Target, Slot);
            }
        }
        SoundFistAt(Hit.Point);
        bool LocalHead=IsValid(HeadReaction) && HeadReaction.Hit(Target,Hit.Point,Hit.Velocity);
        if (!LocalHead && (Hit.StrikeState==2 || OwnDownedPose(Target,Target.Mesh)) && PendingHandImpacts.Num() < 8) PendingHandImpacts.Add(Hit);
        GothicVRHandMarks::RecordHit(Target,Hit.Bone,Hit.Point,Hit.Velocity);
        if (Hit.StrikeState == 2 || !Finishable(Target)) return;
        int Slot = -1;
        for (int I = 0; I < HandDefeats.Num(); I++)
            if (HandDefeats[I].Target == Target) { Slot = I; break; }
        if (Slot < 0)
        {
            FGothicVRHandDefeat Entry;
            Entry.Target = Target;
            Slot = HandDefeats.Num();
            HandDefeats.Add(Entry);
        }
        int Count = HandDefeats[Slot].Hits;
        const int FinalHit = 7;
        if (Count < FinalHit - 1) Count += 1;
        else if (Count == FinalHit - 1 && QueueFinisher(Hero, Target, true) == 1) Count = FinalHit;
        HandDefeats[Slot].Hits = Count;
        LastDownedHitCount = Count;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueFistHit(int Hand, AActor Actor, FVector Point, FVector HandVelocity)
    {
        if (Hand < 0 || Hand > 1 || FistHits.Num() != 2 || !Ready()) return false;
        auto Target = Cast<AGothicCharacter>(Actor);
        if (!IsValid(Target) || !IsValid(Target.CharacterState) || Target == Hero || Target.IsPlayerControlled() || Target.GetWorld() != GetWorld()) return false;
        float Now = GetGameTimeSinceCreation();
        if (Now < NextFist[Hand] || HandVelocity.Size() < 175.0f) return false;
        FGothicVRBodyInput Hit;
        Hit.StrikeState = HandTargetState(Target);
        if (Hand < Hands.Num() && Hands[Hand].Target == Target) Hit.Bone = Hands[Hand].Bone;
        Hit.Target = Target; Hit.Point = Point; Hit.Velocity = HandVelocity.GetClampedToMaxSize(450.0f); Hit.Time = Now;
        FistHits[Hand] = Hit; NextFist[Hand] = Now + 0.38f;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueRestingSlap(int Hand, AActor Actor, FVector Point, FVector HandVelocity)
    {
        auto Target = Cast<AGothicCharacter>(Actor);
        if (!Ready() || Hand<0 || Hand>=Slaps.Num() || !IsValid(Target) || Target==Hero || Target.IsPlayerControlled() ||
            Target.GetWorld()!=GetWorld() || !IsValid(Target.CharacterState) || HandVelocity.SizeSquared()<175*175) return false;
        float Now=GetGameTimeSinceCreation();
        if (Now<NextSlap[Hand]) return false;
        FGothicVRBodyInput Hit;
        Hit.Target=Target; Hit.Time=Now; Hit.Point=Point;
        if (Hands[Hand].Target==Target) Hit.Bone=Hands[Hand].Bone;
        Slaps[Hand]=Hit; NextSlap[Hand]=Now+0.38f;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueTorchHit(int Hand, AActor Actor, FVector Point, FVector HandVelocity)
    {
        auto Target = Cast<AGothicCharacter>(Actor);
        if (!IsValid(Target) || !IsValid(Target.CharacterState) || HandTargetState(Target) != 0) return false;
        if (HandVelocity.Size() < 210.0f || !QueueFistHit(Hand, Actor, Point, HandVelocity)) return false;
        FGothicVRBodyInput Hit = FistHits[Hand];
        Hit.TorchStrike = true;
        FistHits[Hand] = Hit;
        return true;
    }

    FName FlightDriver(AGothicCharacter Target,bool AllowCreaturePelvisFallback=false) const
    {
        auto Mesh=Target.Mesh;
        if (Mesh.IsSimulatingPhysics(n"pelvis")) return n"pelvis";
        if (Target.IsHuman() || (!AllowCreaturePelvisFallback && Mesh.GetBoneIndex(n"pelvis")>=0) || Mesh.GetNumBones()==0) return n"None";
        // Creature physics assets may begin on a child of their nonphysical skeleton root.
        if (!Target.IsDead() && !Target.IsDefeated() && !Target.HasGameplayTag(GameplayTag::State_Ragdoll)) return n"None";
        for (int I=0;I<Mesh.GetNumBones();I++)
        {
            FName Bone=Mesh.GetBoneName(I);
            if (Mesh.IsSimulatingPhysics(Bone)) return Bone;
        }
        return n"None";
    }

    // Test support at the body, which can be metres away from the character capsule during a fall.
    bool AirPunchEligible(int Hand,FGothicVRBodyInput Hit)
    {
        auto T=Hit.Target;
        if (HandStrength<100 || Hit.TorchStrike || Hit.OpenPalm || Hit.PalmLaunchSpeed>0 || Held[Hand]==T ||
            !CanOverpower(T) || !CarryStateSafe(T) || T.HasGameplayTag(GameplayTag::State_Immortal) ||
            T.HasGameplayTag(GameplayTag::State_IgnoreAllDamage) || !IsValid(T.Mesh)) return false;
        auto Mesh=T.Mesh;auto Movement=T.GetGothicMovementComponent();
        bool Physical=FlightDriver(T)!=n"None";
        if (!Physical && (!IsValid(Movement) || Movement.MovementMode!=EMovementMode::MOVE_Falling ||
            Movement.Velocity.Z>=0 || T.IsDead() || T.IsDefeated())) return false;
        TArray<FName> Parts;
        Parts.Add(n"pelvis");Parts.Add(n"head");Parts.Add(n"spine_03");
        Parts.Add(n"foot_l");Parts.Add(n"foot_r");Parts.Add(n"calf_l");Parts.Add(n"calf_r");
        Parts.Add(n"hand_l");Parts.Add(n"hand_r");
        if (!T.IsHuman() && Physical)
        {
            Parts.Empty();
            for (int I=0;I<Mesh.GetNumBones();I++)
            {
                FName B=Mesh.GetBoneName(I);
                if (Mesh.IsSimulatingPhysics(B)) Parts.Add(B);
            }
        }
        TArray<EObjectTypeQuery> Types;Types.Add(EObjectTypeQuery::WorldStatic);Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(EObjectTypeQuery::PhysicsBody); Types.Add(EObjectTypeQuery::Pawn);
        TArray<AActor> Ignore;Ignore.Add(T);Ignore.Add(Hero);
        for (auto Bone : Parts)
        {
            if (Mesh.GetBoneIndex(Bone)<0) continue;
            bool Sim=Physical && Mesh.IsSimulatingPhysics(Bone);
            FVector Center=Sim ? Mesh.GetCenterOfMass(Bone) : Mesh.GetSocketLocation(Bone);
            TArray<FHitResult> Hits;
            System::LineTraceMultiForObjects(Center+FVector(0,0,6),Center-FVector(0,0,65),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
            for (auto Floor : Hits)
            {
                auto C=Floor.Component;
                if (!IsValid(C) || IsValid(Cast<AVolume>(C.GetOwner())) ||
                    C.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)!=ECollisionResponse::ECR_Block ||
                    (!Floor.bStartPenetrating && Floor.ImpactNormal.Z<0.45f)) continue;
                if (Floor.bStartPenetrating) return false;
                FVector Bottom=Center;
                if (Sim && Mesh.GetClosestPointOnCollision(Floor.ImpactPoint-Floor.ImpactNormal*6,Bottom,Bone)<=0) return false;
                if ((Bottom-Floor.ImpactPoint).DotProduct(Floor.ImpactNormal)<(Sim?6.0f:14.0f)) return false;
            }
        }
        return true;
    }

    void LaunchAirPunch(int Hand,FGothicVRBodyInput Hit,float Now)
    {
        auto T=Hit.Target;
        if (!IsValid(T) || !IsValid(T.Mesh) || !IsValid(T.CharacterState)) return;
        int Other=1-Hand;
        FVector Stroke=Hit.Velocity;
        float Scale=2.8f+Math::Clamp((HandStrength-100.0f)*0.012f,0.0f,1.0f);
        FVector Speed=Stroke*Scale;
        Speed.Z+=Math::Min(150.0f,float(Stroke.Size2D())*0.52f);
        FName Driver=FlightDriver(T);
        if (Driver!=n"None")
        {
            FVector Current=T.Mesh.GetPhysicsLinearVelocity(Driver);
            // Preserve momentum across the stroke while redirecting the fall along the punch.
            FVector Desired=(Current*0.4f+Speed).GetClampedToMaxSize(1500.0f);
            if (Held[Other]==T && GripModes[Other]==2)
            {
                AirReleasedGrip[Other]=Hands[Other];
                AirReleasedGrip[Other].Target=T;AirReleasedGrip[Other].GripSerial=CarryGestures[Other].Serial;
                ReleaseHand(Other);AirPunchReleases++;
            }
            FVector Change=Desired-Current;
            WatchThrowImpact(T,Change,Now);
            T.Mesh.AddImpulseToAllBodiesBelow(Change,T.Mesh.GetBoneName(0),true,true);
            ObserveBodyFlight(T,Now);
        }
        else
        {
            auto M=T.GetGothicMovementComponent();
            if (!IsValid(M) || M.MovementMode!=EMovementMode::MOVE_Falling || T.IsDead() || T.IsDefeated()) return;
            M.AddImpulse((M.Velocity*0.4f+Speed).GetClampedToMaxSize(1500.0f)-M.Velocity,true);
        }
        AirPunchCount++;
    }

    void FistTick()
    {
        float Now = GetGameTimeSinceCreation();
        ResolveHandContacts(Now);
        SlapTick(Now);
        for (int I = 0; I < FistHits.Num(); I++)
        {
            auto Hit = FistHits[I];
            if (!IsValid(Hit.Target)) continue;
            FGothicVRBodyInput Empty;
            FistHits[I] = Empty;
            auto Target = Hit.Target;
            if (Ready() && !Hero.IsDefeated() && !Hero.IsInConversation() && Now - Hit.Time <= 0.15f &&
                IsValid(Target) && IsValid(Target.CharacterState) && Target.GetWorld() == GetWorld() &&
                Hit.StrikeState == HandTargetState(Target) && !Target.IsInConversation() &&
                (Hit.StrikeState == 2 || !Target.HasGameplayTag(GameplayTag::State_Invulnerable)) &&
                !Target.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
                (Hit.Point - Hero.GetActorLocation()).Size() < 240.0f)
            {
                bool HeldFinisher=Hit.StrikeState == 1 && Held.Contains(Target) && Finishable(Target);
                bool InAir=!HeldFinisher && AirPunchEligible(I,Hit);
                if (Hit.StrikeState != 0)
                {
                    if (!Hit.TorchStrike && IsValid(Target.Mesh)) StrikeRestingBody(Hit);
                    if (InAir) LaunchAirPunch(I,Hit,Now);
                    continue;
                }
                auto Source = GothicGAS::GetAbilitySystemComponent(Hero);
                auto Victim = GothicGAS::GetAbilitySystemComponent(Target);
                if (IsValid(Source) && IsValid(Victim))
                {
                    FGameplayEffectContext_HitResponse Data;
                    Data.WeaponUsed = UHumanFist_NoWeapon::StaticClass();
                    if (Hit.TorchStrike) Data.WeaponUsed = UItMw_1H_Torch::StaticClass();
                    Data.Impact = GameplayTag::Combat_HitType_Standard;
                    Data.SourceAttackDirection = I == 0 ? GameplayTag::Combat_Attack_Left : GameplayTag::Combat_Attack_Right;
                    Data.SourceDirection = MagicScript::GetCombatDirectionGivenHitLocation(Target.GetActorForwardVector(), Target.GetActorRightVector(), (Hero.GetActorLocation() - Target.GetActorLocation()).GetSafeNormal());
                    Data.CanBeParried = true; Data.CanBeDeflected = true;
                    Data.MultiplierSuperArmor = 1.0f;
                    FHitResult Sweep;
                    Sweep.SetActor(Target);
                    Sweep.SetComponent(Target.Mesh);
                    Sweep.BoneName = Hit.Bone;
                    Sweep.Location = Hit.Point;
                    Sweep.ImpactPoint = Hit.Point;
                    if (Hit.PalmLaunchSpeed>0) PalmDamageCalls++;
                    else FistDamageCalls += 1;
                    // A single GAS hit owns recoil, defeat and AI. Keep the other
                    // hand from treating this contact as an independent shove.
                    RecentPunch[I] = Hit;
                    bool Face = !Hit.TorchStrike && IsFaceContact(Target, Hit);
                    if (Face)
                        Data.MultiplierDamages.Add(GameplayTag::Item_Damage_Physical_Blunt, float32(1.0f + 0.005f * HandStrength));
                    bool FistLaunch = !Hit.TorchStrike && Hit.PalmLaunchSpeed<=0;
                    bool Launch = !InAir && FistLaunch && HandStrength > 90.0f && CanStrongRagdoll(Target) && CanOverpower(Target);
                    if (Hit.PalmLaunchSpeed>0)
                    {
                        if (!CanStrongRagdoll(Target) || !CanOverpower(Target) || Target.IsDefeated()) continue;
                        Launch=true;
                        Data.MultiplierDamages.Add(GameplayTag::Item_Damage_Physical_Blunt,float32(1.0f+0.005f*HandStrength));
                    }
                    if (!InAir && !Launch && !Hit.TorchStrike && CanOverpower(Target) && StrengthScale * Hit.Velocity.Size() > 370.0f)
                        Data.CustomKnockbackData = UKnockbackDataDefault::StaticClass();
                    float Before = Target.GetHealthAttribute();
                    bool BareFist=!Hit.TorchStrike && Hit.PalmLaunchSpeed<=0 && Target.IsHuman();
                    UGothicBloodComponent Blood;
                    if (BareFist) Blood=Target.m_BloodComponent;
                    float32 PreviousBlood=GothicVRHandMarks::BeginFist(Blood);
                    GothicGAS::ApplyDamageTo(Source, Hero, Hero, Victim, Data, Sweep);
                    GothicVRHandMarks::EndFist(Blood,PreviousBlood);
                    if (InAir) LaunchAirPunch(I,Hit,Now);
                    if (BareFist && IsValid(Target) && IsValid(Target.CharacterState) && Target.GetHealthAttribute()<Before)
                    {
                        SoundFistAt(Hit.Point);
                        GothicVRHandMarks::RecordHit(Target,Hit.Bone,Hit.Point,Hit.Velocity);
                        if ((Face || Hit.Bone==n"head") && IsValid(HeadReaction)) HeadReaction.Hit(Target,Hit.Point,Hit.Velocity);
                    }
                    if (Launch && IsValid(Target) && IsValid(Target.CharacterState) &&
                        Target.GetHealthAttribute() < Before && IsValid(Target.Mesh))
                        QueueFaceLaunch(Hit, Now);
                    if (!Hit.TorchStrike && IsValid(Target) && IsValid(Target.CharacterState) && !Target.IsDead() &&
                        (Target.IsDefeated() || (Target.GetHealthAttribute() < Before && Target.GetHealthAttribute() <= 1.0f)))
                        PendingFistBounties.Add(Hit);
                }
            }
        }
    }

    // A pouch is a meta-item. Its actual inventory stays on the NPC until stow.
    UPROPERTY() APouchActor BeltPouch;
    UPROPERTY() AGothicCharacter PouchOwner;
    UPROPERTY() int PouchSerial = 0;
    UPROPERTY() int PouchPhase = 0; // 1 attempt, 2 held, 3 stow, 4 committing, 5 cancel
    UPROPERTY() FString PouchStatus = "idle";
    UPROPERTY() int PouchRequestedItems = 0;
    UPROPERTY() int PouchCreditedItems = 0;
    UPROPERTY() int PouchReturnedItems = 0;
    bool PouchVisualHidden = false;
    bool PouchHeldFromCorpse = false;

    AGothicCharacter BeltOwner(APouchActor Pouch) const
    {
        if (!IsValid(Pouch) || Pouch.GetWorld() != GetWorld()) return nullptr;
        // Ownership may persist on a dropped pouch. Require actual belt attachment.
        AActor Parent = Pouch.GetAttachParentActor();
        for (int I = 0; I < 3 && IsValid(Parent); I++)
        {
            auto Character = Cast<AGothicCharacter>(Parent);
            if (IsValid(Character)) return Character;
            Parent = Parent.GetAttachParentActor();
        }
        return nullptr;
    }

    UFUNCTION(BlueprintCallable)
    int RequestBeltPouch(APouchActor Pouch)
    {
        if (!Ready() || PouchPhase != 0 || !IsValid(Pouch)) return 0;
        auto OwnerCharacter = BeltOwner(Pouch);
        if (!IsValid(OwnerCharacter) || OwnerCharacter == Hero || !IsValid(OwnerCharacter.CharacterState) ||
            Pouch.IsHidden() ||
            (Pouch.GetActorLocation()-Hero.GetActorLocation()).Size() > 215.0f) return 0;
        BeltPouch = Pouch;
        PouchOwner = OwnerCharacter;
        PouchRequestedItems = 0;
        PouchCreditedItems = 0;
        PouchReturnedItems = 0;
        PouchPhase = 1;
        PouchSerial += 1;
        return PouchSerial;
    }

    UFUNCTION(BlueprintCallable)
    void ReleaseBeltPouch(int Serial, bool Stow)
    {
        if (Serial != PouchSerial || (PouchPhase != 1 && PouchPhase != 2)) return;
        if (Stow && PouchPhase == 2) PouchPhase = 3;
        else PouchPhase = 5; // game Tick restores the original visual
    }

    void ClearPouch()
    {
        if (PouchVisualHidden && IsValid(BeltPouch) && BeltPouch.GetWorld() == GetWorld())
            BeltPouch.SetActorHiddenInGame(false);
        PouchVisualHidden = false;
        PouchHeldFromCorpse = false;
        PouchPhase = 0;
        BeltPouch = nullptr;
        PouchOwner = nullptr;
    }

    int PouchStackCount(UDataModule_Container Container, EInventoryTypes Slot, TSubclassOf<UItemDefinition> Definition) const
    {
        int Count = 0;
        for (const auto& Row : Container.GetItemsInConst(Slot))
            if (Row.m_SlotData.m_ItemDefinition == Definition) Count += Row.m_SlotData.m_ItemCount;
        return Count;
    }

    void PouchTick()
    {
        if (PouchPhase == 0) return;
        if (PouchPhase == 5) { PouchStatus = "cancelled"; ClearPouch(); return; }
        auto Victim = PouchOwner;
        if (!IsValid(Victim) || Victim.GetWorld() != GetWorld() || !IsValid(Victim.CharacterState))
        { ClearPouch(); return; }
        if (PouchPhase != 4 && (BeltOwner(BeltPouch) != Victim || (PouchHeldFromCorpse && !Victim.IsDead())))
        { ClearPouch(); return; }
        if (PouchPhase == 2 || PouchPhase == 4) return;
        auto Source = DataModule::GetContainerDataModule(Victim);
        auto Destination = DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Source) || !IsValid(Destination)) { ClearPouch(); return; }
        TArray<TSubclassOf<UItemDefinition>> Definitions;
        for (const auto& Row : Source.GetItemsInConst(EInventoryTypes::Pouch))
        {
            if (Row.m_SlotData.m_ItemCount <= 0 || Row.m_SlotData.m_ItemDefinition == nullptr) continue;
            Definitions.AddUnique(Row.m_SlotData.m_ItemDefinition);
        }
        // The loot window can already have taken some or all rows. A visible
        // corpse pouch can still be lifted and put back, including an empty one.
        if (Definitions.IsEmpty() && !Victim.IsDead()) { PouchStatus = "empty"; ClearPouch(); return; }
        if (PouchPhase == 1 && Victim.IsDead())
        {
            PouchHeldFromCorpse = true;
            PouchPhase = 2;
            PouchStatus = Definitions.IsEmpty() ? "held_corpse_empty" : "held_corpse";
            BeltPouch.SetActorHiddenInGame(true);
            PouchVisualHidden = true;
            return;
        }
        if (PouchPhase == 3)
        {
            // The authoritative game tick applies these inventory operations locally.
            // Never follow a queued transfer with a second grant. Check each actual
            // debit before crediting it; return any rejected credit to the same pocket.
            PouchPhase = 4;
            if (!Hero.HasAuthority() || !IsValid(Hero.Inventory) || !IsValid(Victim.Inventory))
            { PouchStatus = "inventory_unavailable"; ClearPouch(); return; }
            if (Definitions.IsEmpty())
            {
                // Loot All won the race. Stow the shell with zero inventory mutations.
                PouchStatus = "stowed_corpse_empty";
                PouchVisualHidden = false;
                ClearPouch();
                return;
            }
            for (auto Definition : Definitions)
            {
                int Before = PouchStackCount(Source, EInventoryTypes::Pouch, Definition);
                if (Before <= 0) continue;
                int Owned = PouchStackCount(Destination, EInventoryTypes::MainContainer, Definition);
                PouchRequestedItems += Before;
                Source.Multicast_ConsumeItemOfType(EInventoryTypes::Pouch, Definition, Before, false);
                int Remaining = PouchStackCount(Source, EInventoryTypes::Pouch, Definition);
                int Debited = Math::Clamp(Before - Remaining, 0, Before);
                if (Debited == 0) break;
                FItemPayload Payload;
                Destination.Multicast_AddNewItem(EInventoryTypes::MainContainer, Definition, Debited, Payload, false);
                int Credited = Math::Clamp(PouchStackCount(Destination, EInventoryTypes::MainContainer, Definition) - Owned, 0, Debited);
                PouchCreditedItems += Credited;
                if (Credited < Debited)
                {
                    Source.Multicast_AddNewItem(EInventoryTypes::Pouch, Definition, Debited - Credited, Payload, false);
                    PouchReturnedItems += Math::Clamp(PouchStackCount(Source, EInventoryTypes::Pouch, Definition) - Remaining, 0, Debited - Credited);
                    break;
                }
                if (Debited < Before) break;
            }
            bool Empty = true;
            for (const auto& Row : Source.GetItemsInConst(EInventoryTypes::Pouch))
                if (Row.m_SlotData.m_ItemDefinition != nullptr && Row.m_SlotData.m_ItemCount > 0) Empty = false;
            bool Complete = Empty && PouchCreditedItems > 0 && PouchCreditedItems == PouchRequestedItems;
            PouchStatus = Complete ? "transferred" : "transfer_incomplete";
            if (Complete && BeltOwner(BeltPouch) == Victim) PouchVisualHidden = false;
            ClearPouch();
            return;
        }
        if (!IsValid(Victim.Perception) || !IsValid(Hero.Perception)) { ClearPouch(); return; }
        float Skill = Hero.CharacterState.GetDexterityAttribute();
        float Difficulty = Victim.CharacterState.GetDexterityAttribute();
        bool Success = Math::RandRange(1,100) <= Math::Clamp(50.0f + Skill - Difficulty, 5.0f, 95.0f);
        PouchPhase = Success ? 2 : 0;
        PouchStatus = Success ? "held" : "caught";
        if (Success) { BeltPouch.SetActorHiddenInGame(true); PouchVisualHidden = true; }
        auto Event = Success ? GameplayTag::Perception_Pickpocketing_Succeeded : GameplayTag::Perception_Pickpocketing_Failed;
        Hero.Perception.ReportPerceptionEvent(Event, Victim.GetActorLocation(),
            SensedCharacter = Hero, TargetActor = Victim, InstigatorActor = Hero, AffectedActor = Victim);
        if (!Success)
        {
            ClearPouch();
            if (!Ready() || !IsValid(Victim) || !IsValid(Victim.CharacterState) ||
                Victim.GetWorld() != GetWorld() || Victim.IsDead()) return;
            auto VictimAI = Victim.GetCharacterAI();
            if (!IsValid(VictimAI)) return;
            // The thief's event feeds crime registration and visual witnesses.
            // The affected NPC also feels a failed grab from behind.
            FRememberedPerception Perception;
            Perception.EventTag = GameplayTag::AIEvent_Sensed_Pickpocketing_Failed_OnSelf;
            Perception.Origin.Character = Hero;
            Perception.Origin.CharacterState = Hero.CharacterState;
            Perception.Origin.AtPosition = Hero.GetActorLocation();
            Perception.Instigator = Perception.Origin;
            Perception.Target.Character = Victim;
            Perception.Target.CharacterState = Victim.CharacterState;
            Perception.Target.AtPosition = Victim.GetActorLocation();
            Perception.Affected = Perception.Target;
            VictimAI.AssessEvent(Perception.EventTag, Perception);
        }
    }

    bool IsWeaponImpactObject(AInteractiveGasObjectActor Object) const
    {
        if (!IsValid(Object)) return false;
        auto Definition = Object.GetInteractiveObjectDefinition();
        if (!IsValid(Definition) || Definition.m_OptionalObject.Get() == nullptr) return false;
        auto Door = Cast<UDoorInteractiveExtraData>(Definition.m_OptionalObject.Get().GetDefaultObject());
        return IsValid(Door) && Door.m_DoorType == EDoorType::Impact;
    }

    UFUNCTION(BlueprintCallable)
    bool PrepareVRBladeLodge(AGothicCharacter Attacker,AActor Target,UWeaponMeleeDefinition Weapon,
        const FHitResult&in Sweep,int Swing,float32 Speed,bool Thrust,bool Strong=false)
    {
        FGothicVRBladeContact Empty;
        BladeCandidate=Empty;
        auto T=Cast<AGothicCharacter>(Target);
        if (!Ready() || Attacker!=Hero || Swing<0 || !IsValid(T) || T==Hero || T.GetWorld()!=GetWorld() ||
            !IsValid(T.CharacterState) || !T.IsHuman() || T.IsDead() || T.IsInConversation() ||
            !GothicVRSwordContact::IsSword(Weapon) || !IsValid(Hero.GetCarryComponent()) ||
            Hero.GetCarryComponent().GetEquippedItemDefinition()!=Weapon) return false;
        FGothicVRBladeContact Hit;
        if (!GothicVRSwordContact::Locate(T,Sweep,Hit)) return false;
        Hit.TipHold=Thrust && Strong;
        Hit.Weapon=Weapon;Hit.Speed=Speed;Hit.Thrust=Thrust;Hit.Swing=Swing;Hit.Time=GetGameTimeSinceCreation();
        BladeCandidate=Hit;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool PrepareVRBladeSegment(AGothicCharacter Attacker,AActor Target,UWeaponMeleeDefinition Weapon,
        const FHitResult&in Sweep,int Swing,float32 Speed,bool Thrust,const FVector&in Start,const FVector&in End,bool Strong=false)
    {
        FGothicVRBladeContact Empty;
        BladeCandidate=Empty;
        auto T=Cast<AGothicCharacter>(Target);
        if (!Ready() || Attacker!=Hero || Swing<0 || !IsValid(T) || T==Hero || T.GetWorld()!=GetWorld() ||
            !IsValid(T.CharacterState) || !GothicVRPreparedParts::Supports(T) || T.IsDead() || T.IsInConversation() ||
            !GothicVRSwordContact::IsSword(Weapon) || !IsValid(Hero.GetCarryComponent()) ||
            Hero.GetCarryComponent().GetEquippedItemDefinition()!=Weapon) return false;
        FGothicVRBladeContact Hit;
        bool Creature=!T.IsHuman();
        bool Slash=Strong && !Thrust && Speed>=2.4f;
        bool Recovered=Slash && !Creature && !T.IsDefeated() && !IsVRRecoveringForBlade(T) &&
            T.CharacterState.WasDefeatedBy(Hero.CharacterState);
        if (!GothicVRSwordContact::LocateSegment(T,Sweep,Start,End,Hit,Creature ||
            (!Thrust && Speed>=2.4f && (Recovered || (T.IsDefeated() && !IsVRRecoveringForBlade(T)))))) return false;
        Hit.TipHold=Thrust && Strong;
        Hit.AfterRecovery=Recovered && ExecutionAllowed(T) && GothicVRSeveredPart::Distal(Hit.Bone)!=NAME_None &&
            GothicVRPreparedParts::HasPreparedJoint(T,Hit.Bone);
        Hit.KillingBlow=Creature && !Thrust;
        Hit.Weapon=Weapon;Hit.Speed=Speed;Hit.Thrust=Thrust;Hit.Swing=Swing;Hit.Time=GetGameTimeSinceCreation();
        BladeCandidate=Hit;
        return (!Creature || Hit.TipHold) && !Hit.CutOnly;
    }

    UFUNCTION(BlueprintPure)
    bool IsVRRecoveringForBlade(AActor Victim) const
    {
        auto T=Cast<AGothicCharacter>(Victim);
        if (!IsValid(T) || T.GetWorld()!=GetWorld() || !IsValid(T.CharacterState) ||
            !T.IsHuman() || T.IsDead() || T.IsPlayerControlled() || !IsValid(T.Mesh)) return false;
        if (IsValid(GothicVRRisingHit::ExitClip(T))) return true;
        auto Current=T.GetCurrentMontage();
        if (!IsValid(Current) ||
            (Current!=GetUpFront && Current!=GetUpBack)) return false;
        auto Anim=T.Mesh.GetAnimInstance();
        return IsValid(Anim) && Anim.Montage_IsPlaying(Current);
    }

    FGothicVRBladeContact TakeBladeContact(AActor Target,UWeaponMeleeDefinition Weapon)
    {
        FGothicVRBladeContact Empty;
        auto Hit=BladeCandidate;
        BladeCandidate=Empty;
        if (Hit.Target!=Target || Hit.Weapon!=Weapon || GetGameTimeSinceCreation()-Hit.Time>0.15f) return Empty;
        return Hit;
    }

    void ConfirmBladeContact(FGothicVRBladeContact Hit)
    {
        if (Hit.CutOnly) return;
        auto Target=Hit.Target;
        auto Carry=Hero.GetCarryComponent();
        if (!IsValid(Target) || Target.GetWorld()!=GetWorld() || !IsValid(Target.Mesh) ||
            Target.Mesh.GetBoneIndex(Hit.Bone)<0 || !IsValid(Carry) ||
            Carry.GetEquippedItemDefinition()!=Hit.Weapon) return;
        BladeReceipt=Hit;BladeReceipt.Time=GetGameTimeSinceCreation();
        BladeLodgeBone=Hit.Bone;BladeLodgeLocalPoint=Hit.LocalPoint;BladeLodgeLocalNormal=Hit.LocalNormal;
    }

    UPROPERTY() TArray<FGothicVRBladeMarkRequest> BladeMarksPending;

    UFUNCTION(BlueprintCallable)
    bool QueueVRBladeMark(AGothicCharacter Attacker,AActor Victim,const FHitResult&in Sweep,
        int Swing,bool Thrust,float32 Speed,const FVector&in Start,const FVector&in End)
    {
        auto T=Cast<AGothicCharacter>(Victim);
        if (!Ready() || Attacker!=Hero || !IsValid(T) || T==Hero || T.GetWorld()!=GetWorld() ||
            !IsValid(T.CharacterState) || !IsValid(T.Mesh) || !IsValid(Hero.GetCarryComponent()) ||
            Swing<1 || Speed<1.35f || BladeMarksPending.Num()>=8 ||
            (IsValid(Sweep.GetActor()) && Sweep.GetActor()!=T) || (Start-End).Size()>200 ||
            (Hero.GetActorLocation()-Sweep.ImpactPoint).Size()>320) return false;
        auto W=Cast<UWeaponMeleeDefinition>(Hero.GetCarryComponent().GetEquippedItemDefinition());
        if (!GothicVRSwordContact::IsSword(W)) return false;
        for (auto P : BladeMarksPending) { if (P.Target==T && P.Swing==Swing) return false; }
        FGothicVRBladeMarkRequest R;
        R.Target=T;R.Weapon=W;R.AlreadyCorpse=T.IsDead();R.Hit=Sweep;R.Start=Start;R.End=End;R.Swing=Swing;
        auto Surface=Cast<USkeletalMeshComponent>(Sweep.GetComponent());
        if (IsValid(Surface) && Surface.GetOwner()==T && Surface.GetBoneIndex(Sweep.BoneName)>=0 &&
            T.Mesh.GetBoneIndex(Sweep.BoneName)>=0) {
            auto Frame=T.Mesh.GetSocketTransform(Sweep.BoneName,ERelativeTransformSpace::RTS_World);
            R.SourceAsset=T.Mesh.GetSkinnedAsset();
            R.LocalPoint=Frame.InverseTransformPosition(Sweep.ImpactPoint);
            R.LocalNormal=Frame.InverseTransformVectorNoScale(Sweep.ImpactNormal);
        }
        R.Speed=Speed;R.Thrust=Thrust;R.Time=GetGameTimeSinceCreation();
        BladeMarksPending.Add(R);
        return true;
    }

    FGothicVRBladeMarkRequest TakeBladeMark(AActor Target,UWeaponMeleeDefinition Weapon)
    {
        for(int I=BladeMarksPending.Num()-1;I>=0;I--) {
            auto R=BladeMarksPending[I];
            if (R.Target!=Target || R.Weapon!=Weapon || R.AlreadyCorpse || R.Time!=GetGameTimeSinceCreation()) continue;
            BladeMarksPending.RemoveAt(I);
            return R;
        }
        FGothicVRBladeMarkRequest Empty;
        return Empty;
    }

    void ApplyConfirmedBladeMark(FGothicVRBladeMarkRequest R)
    {
        auto T=R.Target;
        if (!Ready() || !IsValid(T) || T.GetWorld()!=GetWorld() || !IsValid(T.Mesh) ||
            !IsValid(Hero.GetCarryComponent()) || Hero.GetCarryComponent().GetEquippedItemDefinition()!=R.Weapon) return;
        auto Hit=R.Hit;
        if (IsValid(R.SourceAsset)) {
            if (T.Mesh.GetSkinnedAsset()!=R.SourceAsset || T.Mesh.GetBoneIndex(Hit.BoneName)<0) return;
            auto Frame=T.Mesh.GetSocketTransform(Hit.BoneName,ERelativeTransformSpace::RTS_World);
            Hit.ImpactPoint=Frame.TransformPosition(R.LocalPoint);
            Hit.ImpactNormal=Frame.TransformVectorNoScale(R.LocalNormal);
        }
        auto Component=Cast<USkeletalMeshComponent>(Hit.GetComponent());
        if (!IsValid(Component) || Component.GetOwner()!=T || Component.GetBoneIndex(Hit.BoneName)<0) {
            FVector Point;FVector Normal;FName Bone;FHitResult Confirmed;
            if (!T.Mesh.SphereTraceComponent(R.Start,R.End,1.3f,false,false,false,Point,Normal,Bone,Confirmed) ||
                T.Mesh.GetBoneIndex(Bone)<0) return;
            Hit=Confirmed;Hit.ImpactPoint=Point;Hit.ImpactNormal=Normal;
            Hit.SetComponent(T.Mesh);Hit.BoneName=Bone;
        }
        if (!IsValid(Hit.GetActor())) Hit.SetActor(T);
        bool Applied=GothicVRBladeMarks::Apply(this,T,Hit,R.Swing,R.Thrust,R.Speed);
        if (Applied) VRMarkSerial++;
        if (Applied && R.AlreadyCorpse && R.Thrust && T.IsDead() && Hit.GetComponent()==T.Mesh)
        {
            FGothicVRBladeContact Receipt;
            auto Frame=T.Mesh.GetSocketTransform(Hit.BoneName,ERelativeTransformSpace::RTS_World);
            Receipt.Target=T;Receipt.Weapon=R.Weapon;Receipt.Swing=R.Swing;Receipt.Bone=Hit.BoneName;
            Receipt.Thrust=true;Receipt.TipHold=true;
            Receipt.LocalPoint=Frame.InverseTransformPosition(Hit.ImpactPoint);
            Receipt.LocalNormal=Frame.InverseTransformVectorNoScale(Hit.ImpactNormal);
            ConfirmBladeContact(Receipt);
        }
    }

    void BladeMarkTick()
    {
        auto Batch=BladeMarksPending;
        BladeMarksPending.Empty();
        for(auto R : Batch) {
            if(R.AlreadyCorpse && IsValid(R.Target) && R.Target.IsDead() && GetGameTimeSinceCreation()-R.Time<=0.20f)
                ApplyConfirmedBladeMark(R);
        }
    }

    UFUNCTION(BlueprintCallable)
    bool IsVRBladeLodgeConfirmed(AActor Target,int Swing) const
    {
        return IsValid(Target) && Target==BladeReceipt.Target && Swing==BladeReceipt.Swing &&
            GetGameTimeSinceCreation()-BladeReceipt.Time<=1.2f;
    }

    UPROPERTY() UPhysicsHandleComponent BladeBodyHandle;
    UPROPERTY() AGothicCharacter BladeFollowTarget;
    UPROPERTY() USkinnedAsset BladeFollowAsset;
    FName BladeBodyBone;
    FVector BladeFollowGoal;
    float BladeFollowBlend=0;
    float BladeFollowTime=-10;
    int BladeFollowSwing=-1;

    UFUNCTION(BlueprintCallable)
    bool SubmitVRBladeHold(AActor Target,int Swing,FVector Goal,float Blend)
    {
        if (!Ready() || !BladeReceipt.TipHold || !IsVRBladeLodgeConfirmed(Target,Swing)) return false;
        auto T=BladeReceipt.Target;
        auto Carry=Hero.GetCarryComponent();
        if (!IsValid(T.Mesh) || T.Mesh.IsBoneHiddenByName(BladeReceipt.Bone) || T.GetWorld()!=GetWorld() ||
            !IsValid(Carry) || Carry.GetEquippedItemDefinition()!=BladeReceipt.Weapon ||
            Goal.Distance(T.Mesh.GetSocketLocation(BladeReceipt.Bone))>85.0) return false;
        BladeFollowTarget=T; BladeFollowAsset=T.Mesh.GetSkinnedAsset(); BladeFollowSwing=Swing;
        BladeFollowGoal=Goal; BladeFollowBlend=Math::Clamp(Blend,0.0f,1.0f);
        BladeFollowTime=GetGameTimeSinceCreation(); BladeReceipt.Time=BladeFollowTime;
        return true;
    }

    void EndBladeFollow()
    {
        if (IsValid(BladeBodyHandle) && IsValid(BladeBodyHandle.GetGrabbedComponent())) BladeBodyHandle.ReleaseComponent();
        BladeBodyBone=NAME_None;
        BladeFollowTarget=nullptr; BladeFollowAsset=nullptr; BladeFollowTime=-10; BladeFollowSwing=-1;
    }

    UFUNCTION(BlueprintCallable)
    void WithdrawVRBlade(AActor Target,int Swing)
    {
        if (Target==BladeFollowTarget && Swing==BladeFollowSwing) BladeFollowTime=-10;
    }

    void BladeFollowTick(float Dt)
    {
        auto T=BladeFollowTarget;
        auto Carry=Hero.GetCarryComponent();
        if (!IsValid(T) || !IsValid(T.Mesh) || !IsValid(T.CharacterState) || T.GetWorld()!=GetWorld() ||
            T.Mesh.GetSkinnedAsset()!=BladeFollowAsset || T!=BladeReceipt.Target || BladeFollowSwing!=BladeReceipt.Swing ||
            !IsValid(Carry) || Carry.GetEquippedItemDefinition()!=BladeReceipt.Weapon ||
            !Hero.HasDrawnMeleeWeapon() || GetGameTimeSinceCreation()-BladeFollowTime>0.12f ||
            T.IsInConversation() || T.Mesh.IsBoneHiddenByName(BladeReceipt.Bone)) { EndBladeFollow(); return; }
        FName Bone=BladeReceipt.Bone;
        auto Frame=T.Mesh.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        FVector Anchor=Frame.TransformPosition(BladeReceipt.LocalPoint);
        FVector Offset=BladeFollowGoal-Anchor;
        if (Offset.Size()>30.0) { EndBladeFollow();return; }
        FName SimBone=SimulatedBone(T.Mesh,Bone);
        if (SimBone!=NAME_None) {
            if (!IsValid(BladeBodyHandle)) BladeBodyHandle=UPhysicsHandleComponent::Create(this);
            if (!IsValid(BladeBodyHandle)) return;
            if (BladeBodyHandle.GetGrabbedComponent()!=T.Mesh || BladeBodyBone!=SimBone) {
                BladeBodyHandle.ReleaseComponent();
                BladeBodyHandle.SetLinearStiffness(1000.0f);
                BladeBodyHandle.SetLinearDamping(120.0f);
                BladeBodyHandle.GrabComponentAtLocation(T.Mesh,SimBone,Anchor);
                BladeBodyBone=SimBone;
            }
            if (BladeBodyHandle.GetGrabbedComponent()==T.Mesh)
                BladeBodyHandle.SetTargetLocation(Anchor+Offset.GetClampedToMaxSize(12.0)*(0.35+0.65*BladeFollowBlend));
            return;
        }
        if (IsValid(BladeBodyHandle) && IsValid(BladeBodyHandle.GetGrabbedComponent())) BladeBodyHandle.ReleaseComponent();
        BladeBodyBone=NAME_None;
        Offset.Z=0;
        if (Offset.SizeSquared()<0.25) return;
        if (T.IsDead() || T.IsDefeated()) {
            // Some stock finish poses have no simulated bodies. Keep the root
            // grounded and use Gothic's swept movement while in that pose.
            if (!Held.Contains(T)) {
                FHitResult Block;
                T.SetActorLocation(T.GetActorLocation()+Offset.GetClampedToMaxSize(12.0)*
                    Math::Min(1.0f,(2.0f+3.0f*BladeFollowBlend)*Dt),true,Block,false);
            }
            return;
        }
        // An animated walking character keeps the stock controller and collisions.
        // Ragdolls above retain their original simulating bodies and constraints.
        auto Movement=T.GetGothicMovementComponent();
        if (!IsValid(Movement) || !Movement.IsMovingOnGround()) return;
        // The stock hit animation can move the capsule on its own. Feed the
        // same bounded lean used for hand contact so local resistance reads
        // during that animation, and releases on the normal recovery path.
        FGothicVRBodyInput BladeInput;
        BladeInput.Grip=true;
        BladeInput.Point=Anchor;
        BladeInput.Goal=Anchor+Offset.GetClampedToMaxSize(12.0f);
        ReactToBodyContact(T,BladeInput,0.0f);
        FVector LateralBodySpeed=T.GetVelocity();LateralBodySpeed.Z=0;
        auto Desired=(Offset*(3.0+4.0*BladeFollowBlend)).GetClampedToMaxSize(75.0);
        Movement.AddImpulse((Desired-LateralBodySpeed).GetClampedToMaxSize(270.0*Math::Clamp(Dt,0.0f,0.05f)),true);
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRMeleeHit(AGothicCharacter Attacker, AActor Target, const FHitResult&in Sweep, FGameplayTag Attack,bool PresentEntry=false,float GuardFloor=1e9,float GuardGap=-1)
    {
        if (!Ready() || Attacker != Hero || !IsValid(Target) || Target == Hero ||
            Target.GetWorld() != GetWorld() || MeleeHits.Num() >= 12) return false;
        auto Character = Cast<AGothicCharacter>(Target);
        auto Rising=GothicVRRisingHit::ExitClip(Character);
        if (IsValid(Character))
        {
            for (auto Finish : VRFinishingPending) { if (Finish.Target==Character) return false; }
            for (auto Death : PendingDeathReports) { if (Death.Target==Character) return false; }
            if (!IsValid(Character.CharacterState) || Character.IsDead() ||
                (Character.IsDefeated() && !IsValid(Rising)) ||
                (IsValid(Rising) && !GothicVRRisingHit::Allows(this,Character))) return false;
        }
        else if (Sweep.GetActor() != Target || !IsWeaponImpactObject(Cast<AInteractiveGasObjectActor>(Target))) return false;
        auto Carry = Hero.GetCarryComponent();
        if (!IsValid(Carry)) return false;
        auto Weapon = Cast<UWeaponMeleeDefinition>(Carry.GetEquippedItemDefinition());
        if (!IsValid(Weapon)) return false;
        for (int I = 0; I < MeleeHits.Num(); I++)
        {
            if (MeleeHits[I].Target == Target) return false;
        }
        FGothicVRMeleeHit Pending;
        Pending.GuardFloor=GuardFloor; Pending.GuardGap=GuardGap;
        Pending.Blade=TakeBladeContact(Target,Weapon);
        Pending.PresentEntry=PresentEntry && Pending.Blade.TipHold && Pending.Blade.Target==Target &&
            !Pending.Blade.CutOnly && !IsValid(Rising);
        Pending.Mark=TakeBladeMark(Target,Weapon);
        Pending.Target = Target; Pending.Weapon = Weapon; Pending.Sweep = Sweep;
        Pending.Attack = Attack; Pending.Time = GetGameTimeSinceCreation();
        Pending.RisingClip=Rising;Pending.RisingSeen=Pending.Time;
        MeleeHits.Add(Pending);
        return true;
    }

    void MeleeTick()
    {
        auto Requests = MeleeHits;
        MeleeHits.Empty();
        // A cancelled or expired request cannot leave a presentation attached.
        auto PreviousEntry=EntryTarget;
        int PreviousSwing=EntrySwing;
        EntryTarget=nullptr;EntrySwing=-1;
        for (auto Hit : Requests)
        {
            if (!Ready() || Hero.IsDead() || Hero.IsDefeated() || Hero.IsInConversation() ||
                !IsValid(Hit.Target) || Hit.Target.GetWorld() != GetWorld() ||
                (!IsValid(Hit.RisingClip) && GetGameTimeSinceCreation() - Hit.Time > (Hit.EntryStarted>=0 ? 0.55f : 0.25f))) continue;
            auto Carry = Hero.GetCarryComponent();
            if (!IsValid(Carry) || !IsValid(Hit.Weapon) || Carry.GetEquippedItemDefinition() != Hit.Weapon ||
                !IsValid(Carry.GetItemVisual())) continue;
            auto Character = Cast<AGothicCharacter>(Hit.Target);
            if (!IsValid(Character))
            {
                auto Object = Cast<AInteractiveGasObjectActor>(Hit.Target);
                if (IsWeaponImpactObject(Object) && Object.CanReceiveImpact()) Object.OnImpact();
                continue;
            }
            if (!IsValid(Character.CharacterState) || Character.IsDead()) continue;
            if (IsValid(Hit.RisingClip))
            {
                auto PendingHit=Hit;
                int Action=GothicVRRisingHit::Disposition(this,Character,PendingHit,GetGameTimeSinceCreation());
                if (Action==2) MeleeHits.Add(PendingHit);
                if (Action!=1) continue;
            }
            else if (Character.IsDefeated()) continue;
            bool Guarding=Character.IsInBlockingStance();
            if (Guarding && VRGuardCovers(Character,Hit))
            {
                QueueVRClashSound(Character,Character.CarryComponent.GetItemVisual().GetActorLocation());
                VRWeaponBlock(Character);
                continue;
            }
            if (Hit.PresentEntry)
            {
                auto PendingEntry=Hit;
                float Now=GetGameTimeSinceCreation();
                if (Hit.EntryStarted<0 && !IsValid(PreviousEntry) && !IsValid(EntryTarget))
                {
                    PendingEntry.EntryStarted=Now;
                    EntryDrawn=-1;
                }
                bool Same=PendingEntry.EntryStarted==Now || (PreviousEntry==Character && PreviousSwing==Hit.Blade.Swing);
                // Wait for the visible weapon proxy. An occluder, dropped tracked
                // frame or script reset must never strand an accepted hit.
                if (Same && PendingEntry.EntryStarted>=0 && Now-PendingEntry.EntryStarted<0.17f &&
                    (EntryDrawn<0 || Now-EntryDrawn<0.075f) && !IsValid(EntryTarget))
                {
                    EntryTarget=Character;EntrySwing=Hit.Blade.Swing;
                    EntryBone=Hit.Blade.Bone;EntryLocalPoint=Hit.Blade.LocalPoint;
                    MeleeHits.Add(PendingEntry);
                    continue;
                }
            }
            auto Source = GothicGAS::GetAbilitySystemComponent(Hero);
            auto Victim = GothicGAS::GetAbilitySystemComponent(Hit.Target);
            if (!IsValid(Source) || !IsValid(Victim)) continue;
            FGameplayEffectContext_HitResponse Data;
            Data.WeaponUsed = Hit.Weapon.GetClass();
            Data.SourceAttackDirection = Hit.Attack;
            Data.SourceDirection = MagicScript::GetCombatDirectionGivenHitLocation(Character.GetActorForwardVector(),
                Character.GetActorRightVector(), (Hero.GetActorLocation() - Character.GetActorLocation()).GetSafeNormal());
            Data.Impact = GameplayTag::Combat_HitType_Standard;
            Data.CanBeParried = !Guarding; Data.CanBeDeflected = !Guarding; Data.MultiplierSuperArmor = 1.0f;
            float Before=Character.GetHealthAttribute();
            if (IsValid(Hit.RisingClip))
            {
                RisingDamageCalls++; RisingHPBefore=Before;
                RisingHitDuringExit=IsValid(GothicVRRisingHit::ExitClip(Character));
            }
            // Reduce the stock blood coating for this hit only. Keep the
            // character's original setting for AI attacks and other weapons.
            auto Blood=Character.m_BloodComponent;
            float32 PriorBlood=0;
            if (IsValid(Blood)) {
                PriorBlood=Blood.HitBloodAmount;
                Blood.HitBloodAmount=PriorBlood*0.35f;
            }
            GothicGAS::ApplyDamageTo(Source, Hero, Carry.GetItemVisual(), Victim, Data, Hit.Sweep);
            if (IsValid(Blood)) Blood.HitBloodAmount=PriorBlood;
            if (IsValid(Character) && IsValid(Character.CharacterState) && Character.GetHealthAttribute()<Before)
                ApplyConfirmedBladeMark(Hit.Mark);
            if (Hit.Blade.Target==Character && IsValid(Character) && IsValid(Character.CharacterState) &&
                (Hit.Blade.KillingBlow || Hit.Blade.AfterRecovery))
            {
                if (CorpseCuts.Num()<4 && (Character.IsDead() ||
                    (Hit.Blade.KillingBlow && Character.GetHealthAttribute()<=0))) {
                    auto Cut=Hit.Blade;Cut.Time=GetGameTimeSinceCreation();CorpseCuts.Add(Cut);
                    if (Hit.Blade.AfterRecovery && Character.IsDead()) AwardExecutionBounty(Hero,Character);
                }
                if (Hit.Blade.AfterRecovery && !Character.IsDead() &&
                    (Character.IsDefeated() || Character.GetHealthAttribute()<Before)) {
                    FGothicVRFinishingHit Finish;
                    Finish.Hero=Hero;Finish.Target=Character;Finish.Blade=Hit.Blade;
                    VRFinishingPending.Add(Finish);
                }
            }
            if (IsValid(Hit.RisingClip) && IsValid(Character) && IsValid(Character.CharacterState))
            {
                RisingHPAfter=Character.GetHealthAttribute();
                RisingWake.MarkHit(Character,Before,RisingHPAfter);
            }
            if (Hit.Blade.Target==Character && IsValid(Character) && IsValid(Character.CharacterState) &&
                (Character.GetHealthAttribute()<Before || Character.IsDead() || (!IsValid(Hit.RisingClip) && Character.IsDefeated())))
                ConfirmBladeContact(Hit.Blade);
        }
    }

    // Match the source/target ASC filter used by UGE_Ex_Damage::Execute.
    bool FinishingDamageFilterAllows(AGothicCharacter Target) const
    {
        auto TargetASC = Target.GetGothicAbilitySystemComponent();
        auto SourceASC = Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(TargetASC) || !IsValid(SourceASC)) return false;
        if (!TargetASC.HasGameplayTag(GameplayTag::Filter_Damage)) return true;
        TArray<FGameplayTag> RequiredTags;
        TargetASC.GetAllChildTags(GameplayTag::Filter_Damage, RequiredTags);
        for (auto Required : RequiredTags)
            if (SourceASC.HasGameplayTag(Required)) return true;
        return false;
    }

    bool ExecutionAllowed(AGothicCharacter Target) const
    {
        return IsValid(Target) && IsValid(Target.CharacterState) && Target != Hero &&
            Target.GetWorld() == GetWorld() && !Target.IsPlayerControlled() &&
            !Target.IsDead() && !Target.IsInConversation() &&
            !Target.GetPathName().Contains("GothicVR_Training") &&
            !Target.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
            !Target.HasGameplayTag(GameplayTag::State_Immortal) &&
            !Target.HasGameplayTag(GameplayTag::State_IgnoreAllDamage) &&
            FinishingDamageFilterAllows(Target) &&
            !Target.HasGameplayTag(GameplayTag::State_UnKillable) &&
            !Target.HasGameplayTag(GameplayTag::State_Invulnerable);
    }

    bool Finishable(AGothicCharacter Target) const
    {
        return ExecutionAllowed(Target) && Target.IsDefeated() && !IsVRRecoveringForBlade(Target);
    }

    int QueueFinisher(AActor Attacker, AActor Victim, bool ImmediateFinish = false)
    {
        auto Target = Cast<AGothicCharacter>(Victim);
        if (!Ready() || !IsValid(Target) || !IsValid(Target.CharacterState) ||
            Target.GetWorld() != GetWorld()) return 2;
        if (!Target.IsDefeated()) return 0;
        if (IsVRRecoveringForBlade(Target)) return 0;
        if (Attacker != Hero || !Finishable(Target)) return 2;
        for (int I = 0; I < VRFinishingPending.Num(); I++)
        {
            if (VRFinishingPending[I].Target == Target) return 2;
        }
        for (auto Pending : PendingDeathReports)
            if (Pending.Target == Target) return 2;
        if (VRFinishingPending.Num() + PendingDeathReports.Num() >= 4) return 2;
        FGothicVRFinishingHit Request;
        Request.Hero = Hero; Request.Target = Target;
        Request.ImmediateFinish = ImmediateFinish;
        if (!ImmediateFinish && IsValid(Hero.GetCarryComponent()))
            Request.Blade=TakeBladeContact(Target,Cast<UWeaponMeleeDefinition>(Hero.GetCarryComponent().GetEquippedItemDefinition()));
        if (!ImmediateFinish && IsValid(Hero.GetCarryComponent()))
            Request.Mark=TakeBladeMark(Target,Cast<UWeaponMeleeDefinition>(Hero.GetCarryComponent().GetEquippedItemDefinition()));
        VRFinishingPending.Add(Request);
        VRFinishingStatus = "queued";
        return 1;
    }

    void FinishTick(float Delta)
    {
        for (int I = VRFinishingPending.Num() - 1; I >= 0; I--)
        {
            // Copy before gameplay callbacks: never retain an array reference across GAS.
            FGothicVRFinishingHit P = VRFinishingPending[I];
            if (!Ready() || P.Hero != Hero || (P.Blade.AfterRecovery ?
                (!ExecutionAllowed(P.Target) || IsVRRecoveringForBlade(P.Target)) : !Finishable(P.Target)))
            {
                VRFinishingPending.RemoveAt(I); continue;
            }
            auto Carry = Hero.GetCarryComponent();
            if (!P.ImmediateFinish && (!IsValid(Carry) || Cast<UWeaponMeleeDefinition>(Carry.GetEquippedItemDefinition()) == nullptr))
            {
                VRFinishingPending.RemoveAt(I); continue;
            }
            P.Time += Delta;
            bool CutOnImpact = false;
            if (P.Phase == 0)
            {
                P.Phase = 1;
                VRFinishingPending[I] = P;
                // A verified cut already has a contact frame. Commit its stock death
                // now so FinishWitnessTick can show the part as soon as death is confirmed.
                CutOnImpact = P.Blade.Target == P.Target && P.Blade.ExactSegment && !P.Blade.Thrust &&
                    P.Blade.Speed >= 2.4f && GothicVRSeveredPart::Distal(P.Blade.Bone) != NAME_None &&
                    GothicVRPreparedParts::HasPreparedJoint(P.Target, P.Blade.Bone);
                if (P.Blade.Target==P.Target) ConfirmBladeContact(P.Blade);
                if (P.Target.IsHuman() && IsValid(P.Target.Mesh))
                {
                    WarmContactSound(3);
                    if (PlayContactSound(P.Target,FinishCry,n"head",P.Target.Mesh.GetSocketLocation(n"head"),1.0f)) FinishCrySounds++;
                }
                // A captured ragdoll keeps its hand constraint throughout the weapon hit.
                if (!CutOnImpact && !P.ImmediateFinish && !P.Blade.AfterRecovery && P.Target.IsHuman() && !Held.Contains(P.Target) && !VRFinishingMontages.IsEmpty())
                {
                    P.Montage = VRFinishingMontages[VRFinishingNext % VRFinishingMontages.Num()];
                    VRFinishingNext += 1;
                    P.Duration = P.Target.PlayAnimMontage(P.Montage, 1.0f, n"None");
                    VRFinishingMontage = P.Montage.GetPathName();
                }
                VRFinishingStatus = "reaction_started";
            }
            if (CutOnImpact || P.Blade.AfterRecovery || P.Time >= (P.ImmediateFinish ? (P.Target.IsHuman() ? 0.20f : 0.0f) : 0.65f))
            {
                VRFinishingPending.RemoveAt(I); // disarm before re-entrant game callbacks
                auto SourceASC = GothicGAS::GetAbilitySystemComponent(Hero);
                auto TargetASC = GothicGAS::GetAbilitySystemComponent(P.Target);
                if (!IsValid(SourceASC) || !IsValid(TargetASC)) continue;
                auto Combat = DataModule::GetCombatDataModule(P.Target);
                if (IsValid(Combat)) Combat.SetLastAttackerCharacter(Hero);
                auto Spec = SourceASC.MakeOutgoingSpec(UGameplayEffect_KillCharacter::StaticClass(), 0.0f, SourceASC.MakeEffectContext());
                TArray<AGothicCharacter> Witnesses;
                if (P.Target.IsHuman() && IsValid(Hero.Perception))
                {
                    for (auto Observer : Hero.Perception.GetAllPotentiallyReachableCharactersInRadiusSortedByDistance(2400.0f))
                    {
                        if (!IsValid(Observer) || Observer == Hero || Observer == P.Target ||
                            !IsValid(Observer.CharacterState) || Observer.GetWorld() != GetWorld() ||
                            Observer.IsDead() || Observer.IsDefeated() || !IsValid(Observer.Controller)) continue;
                        if (Observer.CharacterState.CanSeeCharacter(Hero.CharacterState) &&
                            Observer.CharacterState.CanSeeCharacter(P.Target.CharacterState) &&
                            Observer.Controller.LineOfSightTo(Hero) && Observer.Controller.LineOfSightTo(P.Target))
                            Witnesses.AddUnique(Observer);
                    }
                }
                P.Witnesses = Witnesses;
                P.Time = GetGameTimeSinceCreation() + 2.0f;
                PendingDeathReports.Add(P);
                WitnessRevision += 1;
                WitnessEligible = Witnesses.Num();
                WitnessDelivered = 0;
                WitnessOutcome = "awaiting_death";
                ExecutionXP = 0;
                ExecutionXPBefore = -1;
                ExecutionXPAfter = -1;
                ExecutionXPStatus = "awaiting_death";
                TargetASC.AddTag(GameplayTag::State_Dead);
                SourceASC.ApplyGameplayEffectSpecToTarget(Spec, TargetASC);
                if (!IsValid(P.Target) || P.Target.GetWorld() != GetWorld()) continue;
                auto FX = P.Target.GetFXComponent();
                if (IsValid(FX)) FX.PlayEffect(GameplayTag::FX_Death, nullptr);
                // Native death owns sound, montage and ragdoll. No forced montage replay.
                VRFinishingStatus = "finished";
                continue;
            }
            VRFinishingPending[I] = P;
        }
    }

    UPROPERTY() int ExecutionXP = 0;
    UPROPERTY() int ExecutionXPBefore = -1;
    UPROPERTY() int ExecutionXPAfter = -1;
    UPROPERTY() FString ExecutionXPStatus;

    void AwardExecutionBounty(AGothicCharacter Killer, AGothicCharacter Victim)
    {
        ExecutionXP = 0;
        ExecutionXPStatus = "unavailable";
        if (!Ready() || Killer != Hero || !IsValid(Victim) || Victim.GetWorld() != GetWorld() ||
            !Victim.IsDead() || !IsValid(Victim.CharacterState) || !IsValid(Killer.CharacterState)) return;
        auto VictimASC = Victim.GetGothicAbilitySystemComponent();
        if (!IsValid(VictimASC) || !IsValid(Killer.CharacterState.AbilitySystemComponent)) return;
        if (Victim.CharacterState.HasGameplayTag(GameplayTag::State_ExecutedBountyGranted))
        { ExecutionXPStatus = "already_granted"; return; }
        int Amount = int(Victim.CharacterState.GetXPExecutedBountyAttribute());
        if (Amount <= 0) { ExecutionXPStatus = "no_bounty"; return; }
        // Claim the separate execution bounty before GiveExperience can notify
        // listeners synchronously. The defeat bounty was handled by Gothic.
        VictimASC.AddTag(GameplayTag::State_ExecutedBountyGranted);
        ExecutionXP = Amount;
        ExecutionXPStatus = "awarded";
        ExecutionXPBefore = int(Killer.CharacterState.GetExperienceAttribute());
        Killer.CharacterState.GiveExperience(Amount);
        if (IsValid(Killer) && IsValid(Killer.CharacterState))
            ExecutionXPAfter = int(Killer.CharacterState.GetExperienceAttribute());
    }

    void ReportFinishingDeath(AGothicCharacter Killer, AGothicCharacter Victim, const TArray<AGothicCharacter>&in Witnesses)
    {
        AwardExecutionBounty(Killer, Victim);
        if (!Ready() || Killer != Hero || !IsValid(Victim) || Victim.GetWorld() != GetWorld() ||
            !IsValid(Victim.CharacterState) || !Victim.IsDead() || !Victim.IsHuman()) return;
        // Murder uses FromCriminal and a single global record per victim. A witness
        // can assess that record only after it exists, regardless of perception order.
        auto Crimes = Cast<UCrimeProcessingSubsystem_Human>(UCrimeProcessingSubsystem_Human::Get());
        int CrimeId = -1;
        if (IsValid(Crimes) && IsValid(UCrimeMemorySubsystem::Get(Killer.CharacterState)) &&
            IsValid(Crimes.GetCrimeDefinition(GameplayTag::Crime_Murder)))
        {
            auto Record = Crimes.MakeNewCrimeRegisterData(GameplayTag::Crime_Murder,
                Killer.CharacterState, nullptr, Victim.CharacterState);
            if (Record.bIsValid) CrimeId = Crimes.RegisterGlobalCrimeOnly(Record);
        }
        FRememberedPerception Event;
        Event.EventTag = GameplayTag::AIEvent_Sensed_OtherKilled;
        for (auto Observer : Witnesses)
        {
            if (!Ready() || Killer != Hero || !IsValid(Victim) || !IsValid(Victim.CharacterState) ||
                Victim.GetWorld() != GetWorld()) break;
            if (!IsValid(Observer) || !IsValid(Observer.CharacterState) || Observer.GetWorld() != GetWorld() ||
                Observer.IsDead() || Observer.IsDefeated()) continue;
            auto AI = Observer.GetCharacterAI();
            if (!IsValid(AI)) continue;
            Event.Sensing.Character = Observer;
            Event.Sensing.CharacterState = Observer.CharacterState;
            Event.Sensing.AtPosition = Observer.GetActorLocation();
            Event.Origin.Character = Victim;
            Event.Origin.CharacterState = Victim.CharacterState;
            Event.Origin.AtPosition = Victim.GetActorLocation();
            Event.Affected = Event.Origin;
            Event.Target = Event.Origin;
            Event.Instigator.Character = Killer;
            Event.Instigator.CharacterState = Killer.CharacterState;
            Event.Instigator.AtPosition = Killer.GetActorLocation();
            AI.AssessEvent(Event.EventTag, Event);
            WitnessDelivered += 1;
        }
        WitnessOutcome = CrimeId < 0 ? "crime_registration_failed" :
            (WitnessEligible == 0 ? "no_visible_witnesses" :
            (WitnessDelivered == WitnessEligible ? "assessed" : "witness_unavailable"));
    }

    UPROPERTY() TArray<FGothicVRBladeContact> CorpseCuts;
    UPROPERTY() int BladeCutsCreated=0;
    UPROPERTY() FString BladeCutStatus;

    UFUNCTION(BlueprintCallable)
    bool QueueVRCorpseBladeCut(AGothicCharacter Attacker,AActor Victim,const FHitResult&in Sweep,
        int Swing,float32 Speed,const FVector&in Start,const FVector&in End)
    {
        auto T=Cast<AGothicCharacter>(Victim);
        if (!Ready() || Attacker!=Hero || !IsValid(T) || T==Hero || T.GetWorld()!=GetWorld() ||
            !IsValid(T.CharacterState) || !T.IsDead() || !GothicVRPreparedParts::Supports(T) || T.IsPlayerControlled() ||
            !IsValid(T.Mesh) || T.HasGameplayTag(GameplayTag::State_PartOfCinematic) ||
            Speed<2.4f || Swing<0 || CorpseCuts.Num()>=4 || (Hero.GetActorLocation()-End).Size()>300 ||
            !IsValid(Hero.GetCarryComponent())) return false;
        auto W=Cast<UWeaponMeleeDefinition>(Hero.GetCarryComponent().GetEquippedItemDefinition());
        if (!GothicVRSwordContact::IsSword(W)) return false;
        for (auto Pending : CorpseCuts) { if (Pending.Target==T && Pending.Swing==Swing) return false; }
        FGothicVRBladeContact Hit;
        if (!GothicVRSwordContact::LocateSegment(T,Sweep,Start,End,Hit,true)) return false;
        FName Bone=GothicVRSeveredPart::CutFor(T,Hit.Bone);
        if (Bone==NAME_None) return false;
        auto Cuts=UGothicVRBodyCuts::Get(T);
        if (IsValid(Cuts) && (Cuts.LastSwing==Swing || Cuts.ContainsBranch(T.Mesh,Bone))) return false;
        Hit.Weapon=W;Hit.Speed=Speed;Hit.Swing=Swing;Hit.Time=GetGameTimeSinceCreation();
        CorpseCuts.Add(Hit);
        return true;
    }

    void CorpseCutTick()
    {
        auto Pending=CorpseCuts;
        CorpseCuts.Empty();
        for (auto Hit : Pending) {
            auto T=Hit.Target;
            if (Hit.KillingBlow && Ready() && IsValid(T) && T.GetWorld()==GetWorld() && IsValid(T.CharacterState) &&
                !T.IsDead() && T.GetHealthAttribute()<=0 && GetGameTimeSinceCreation()-Hit.Time<=0.20f) {
                CorpseCuts.Add(Hit);
                continue;
            }
            if (Ready() && IsValid(T) && T.GetWorld()==GetWorld() && IsValid(T.CharacterState) &&
                T.IsDead() && !T.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
                GetGameTimeSinceCreation()-Hit.Time<=0.20f && IsValid(Hero.GetCarryComponent()) &&
                Hero.GetCarryComponent().GetEquippedItemDefinition()==Hit.Weapon)
                DetachBladePart(T,Hit);
        }
    }

    void DetachBladePart(AGothicCharacter Target,const FGothicVRBladeContact&in Contact)
    {
        FName Bone=GothicVRSeveredPart::CutFor(Target,Contact.Bone);
        if (Bone==NAME_None) {BladeCutStatus="unavailable_joint";return;}
        auto Cuts=UGothicVRBodyCuts::GetOrCreate(Target);
        if (!IsValid(Cuts) || Cuts.LastSwing==Contact.Swing || Cuts.ContainsBranch(Target.Mesh,Bone))
            {BladeCutStatus="already_cut";return;}
        FName Tip=GothicVRSeveredPart::Distal(Bone);
        auto Joint=Target.Mesh.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        auto Loose=Cast<AGothicVRSeveredPart>(SpawnActor(AGothicVRSeveredPart::StaticClass(),Joint.Location,Target.Mesh.GetSocketRotation(Bone)));
        if (!IsValid(Loose)) return;
        TArray<FVector> PreviousAnchor;
        PreviousAnchor.SetNum(Held.Num());
        for (int H=0;H<Held.Num();H++) {
            if (Held[H]!=Target) continue;
            FVector At;
            PreviousAnchor[H]=PhysicalGripAnchor(H,Target,At) ? At : Hands[H].Goal;
        }
        if (!Loose.InitializeCut(Target,Bone,Tip)) {
            Loose.DestroyActor();BladeCutStatus="no_verified_part";return;
        }
        Cuts.LastSwing=Contact.Swing;Cuts.Joints.Add(Bone);
        BladeCutsCreated++;BladeCutStatus="prepared";
        if (!IsValid(LooseParts)) LooseParts=UGothicVRLooseParts::Create(this);
        if (IsValid(LooseParts)) LooseParts.RegisterPiece(Loose);
        bool Transferred=false;
        for (int I=0;I<Held.Num();I++) {
            if (Held[I]==Target && GothicVRSeveredPart::Inside(Target.Mesh,CarryAnchorBone[I],Bone)) {
                AirReleasedGrip[I]=Hands[I];
                AirReleasedGrip[I].Target=Target;AirReleasedGrip[I].GripSerial=CarryGestures[I].Serial;
                ReleaseHand(I);
                if (Hands[I].Grip && Hands[I].Target==Target && GetGameTimeSinceCreation()-Hands[I].Time<0.15f &&
                    IsValid(LooseParts) && LooseParts.TransferPiece(Loose,I,PreviousAnchor[I])) Transferred=true;
            }
        }
        if (!Transferred && Contact.ExactSegment && !Contact.TravelDirection.IsNearlyZero())
            Loose.Launch(Contact.TravelDirection,Contact.Speed,Target.Mesh.GetBoneIndex(n"spine_03")>=0 ?
                Target.Mesh.GetSocketLocation(n"spine_03") : Target.Mesh.GetBounds().Origin);
    }

    void FinishWitnessTick()
    {
        if (PendingDeathReports.IsEmpty()) return;
        float Now = GetGameTimeSinceCreation();
        for (int I = PendingDeathReports.Num() - 1; I >= 0; I--)
        {
            if (!PendingDeathReports.IsValidIndex(I)) continue;
            auto P = PendingDeathReports[I];
            bool Valid = Ready() && Hero == P.Hero && IsValid(P.Target) &&
                P.Target.GetWorld() == GetWorld() && IsValid(P.Target.CharacterState);
            bool Dead = Valid && P.Target.IsDead();
            if (Valid && !Dead && Now < P.Time) continue;
            PendingDeathReports.RemoveAt(I);
            WitnessRevision += 1;
            WitnessEligible = P.Witnesses.Num();
            WitnessDelivered = 0;
            if (Dead)
            {
                ApplyConfirmedBladeMark(P.Mark);
                if (P.Blade.Target==P.Target && P.Blade.ExactSegment && !P.Blade.Thrust && P.Blade.Speed>=2.4f)
                    DetachBladePart(P.Target,P.Blade);
                if (P.Target.IsHuman() && IsValid(P.Target.Mesh))
                {
                    WarmContactSound(4);
                    if (PlayContactSound(P.Target,DeathBreath,n"head",P.Target.Mesh.GetSocketLocation(n"head"),0.75f))
                    {
                        DeathBreathSounds++;
                        if (IsValid(HeadReaction)) HeadReaction.Exhale(P.Target);
                    }
                }
                ReportFinishingDeath(P.Hero, P.Target, P.Witnesses);
            }
            else WitnessOutcome = Valid ? "death_timeout" : "target_unavailable";
        }
    }

    UPhysicsHandleComponent Handle(int I) { return I == 0 ? LeftHandle : RightHandle; }
    // 220 crashed inside ApplyPhysicalAnimationSettingsBelow on a bridge guard.
    // Never create motors or rebuild bodies here. Gothic's Action_Ragdoll owns
    // transitions; we may only grab a body once native simulation is observed.
    FName SimulatedBone(USkeletalMeshComponent Mesh, FName Requested)
    {
        FName Bone = Requested;
        for (int I = 0; I < 24 && Mesh.GetBoneIndex(Bone) >= 0; I++)
        {
            if (Mesh.IsSimulatingPhysics(Bone)) return Bone;
            Bone = Mesh.GetParentBone(Bone);
        }
        return n"None";
    }

    bool ReactToBodyContact(AGothicCharacter Target, FGothicVRBodyInput Input, float Pressure)
    {
        if (!Target.IsHuman() || Target.IsDead() || Target.IsDefeated() || Target.IsInConversation() ||
            Target.HasGameplayTag(GameplayTag::State_Ragdoll) ||
            Target.HasGameplayTag(GameplayTag::State_PartOfCinematic)) return false;
        FVector Drive = Input.Grip ? Input.Goal - Input.Point : -Input.Normal * Pressure;
        // Pressing down on an off-centre shoulder of a bent-over NPC tilts the trunk.
        FVector Lever = Input.Point - Target.Mesh.GetSocketLocation(n"pelvis");
        Lever.Z = 0.0f;
        Drive += Lever.GetClampedToMaxSize(32.0f) * (-Drive.Z / 45.0f);
        Drive.Z = 0.0f;
        Drive = (Drive * StrengthScale * (Input.Grip ? 0.32f : 0.75f)).GetClampedToMaxSize(8.0f);
        int Index = -1;
        for (int I = 0; I < BodyReactions.Num(); I++)
            if (BodyReactions[I].Target == Target) { Index = I; break; }
        if (Index < 0)
        {
            if (Drive.Size() < 0.25f || BodyReactions.Num() >= 8) return false;
            FGothicVRBodyReaction R;
            R.Target = Target; R.Mesh = Target.Mesh;
            Index = BodyReactions.Num(); BodyReactions.Add(R); BodyReactionCount += 1;
        }
        BodyReactions[Index].Desired += Drive;
        BodyReactions[Index].LastTouch = GetGameTimeSinceCreation();
        return true;
    }

    UPROPERTY() UAnimMontage GetUpFront;
    UPROPERTY() UAnimMontage GetUpBack;
    bool RecoveryWarmed = false;

    void WarmRecovery()
    {
        if (RecoveryWarmed) return;
        RecoveryWarmed = true;
        FString Folder = "/Game/AnimLibrary/Humanoid/Man/Movement/Grounded/N/GetUp/";
        FString Front = "A_Man_N_GetUp_Front_Montage";
        FString Back = "A_Man_N_GetUp_Back_Montage";
        FSoftObjectPath F(Folder + Front + "." + Front), B(Folder + Back + "." + Back);
        GetUpFront = Cast<UAnimMontage>(F.TryLoad());
        GetUpBack = Cast<UAnimMontage>(B.TryLoad());
    }

    void RecoveryTick()
    {
        float Now = GetGameTimeSinceCreation();
        for (int I = LiveContacts.Num() - 1; I >= 0; I--)
        {
            auto C = LiveContacts[I];
            auto T = C.Target;
            if (!Ready() || !IsValid(T) || T.IsActorBeingDestroyed() ||
                T.GetWorld()!=GetWorld() || !IsValid(T.Mesh) || !IsValid(T.CharacterState) || T.IsDead())
            { LiveContacts.RemoveAt(I); continue; }
            if (C.CarryRagdoll && !T.IsDefeated())
            {
                bool Holding=false;
                for (int H=0; H<2; H++)
                    if (Held[H]==T && GripModes[H]==2 && Hands[H].Target==T &&
                        Hands[H].Grip && Now-Hands[H].Time<0.15f) Holding=true;
                if (Holding && C.ThrownFromCarry)
                {
                    C.RestingCarrySince=-1;
                    C.ThrownFromCarry=false;
                }
                if (Holding) C.LastTouch=Now;
                else if (Now-C.LastTouch>0.45f && Now>=C.NextCarryFloorCheck)
                {
                    C.NextCarryFloorCheck=Now+0.12f;
                    FName Driver=FlightDriver(T);
                    FVector Hip=Driver!=n"None" ? T.Mesh.GetCenterOfMass(Driver) : T.GetActorLocation();
                    FVector SupportNormal;
                    bool Settled=Driver!=n"None" && T.Mesh.GetPhysicsLinearVelocity(Driver).SizeSquared()<75.0f*75.0f &&
                        LandingSurface(T,Hip+FVector(0,0,3),Hip-FVector(0,0,42),SupportNormal) && SupportNormal.Z>0.45f;
                    if (!Settled) C.RestingCarrySince=-1;
                    else if (C.RestingCarrySince<0) C.RestingCarrySince=Now;
                    bool CanStand=Settled && (!C.ThrownFromCarry || Now-C.RestingCarrySince>=2.0f);
                    if (CanStand || Now-C.LastTouch>6.0f)
                    {
                        if (Settled && C.ThrownFromCarry && IsValid(C.CarryStandingMesh) && C.CarryStandingMesh==T.Mesh &&
                            IsValid(T.CapsuleComponent) && T.Mesh.GetAttachParent()==T.CapsuleComponent && CarryStateSafe(T))
                        {
                            auto Cap=T.CapsuleComponent;
                            FVector Center=Cap.GetWorldLocation(),Floor;
                            if ((Center-Hip).Size2D()<45 && RecoveryFloorAt(T,Hip,Floor) &&
                                Math::Abs(Center.Z-Floor.Z)<12)
                            {
                                C.ThrowLanding=FVector(Center.X,Center.Y,Floor.Z);
                                C.HasThrowLanding=PalmPathClear(T,C.ThrowLanding+FVector(0,0,2),C.ThrowLanding,true);
                                C.ThrowLandingAt=Now;
                            }
                            FGothicVRDownedBody Standing;
                            Standing.Target=T;Standing.Mesh=T.Mesh;
                            RegisterBodyGetup(Standing,true);
                        }
                        EndCarryRagdoll(T);
                        C.CarryRagdoll=false;
                    }
                }
                LiveContacts[I]=C;
            }
            if (T.IsDefeated())
            {
                if (C.CarryRagdoll)
                {
                    if (C.CarryStandingMesh==T.Mesh && IsValid(T.CapsuleComponent))
                    {
                        FGothicVRDownedBody Entered;
                        Entered.Target=T;Entered.Mesh=T.Mesh;
                        RegisterBodyGetup(Entered,true);
                    }
                    EndCarryRagdoll(T);
                }
                LiveContacts.RemoveAt(I);continue;
            }
            if (C.HasThrowLanding && !T.Mesh.IsAnySimulatingPhysics() && !T.HasGameplayTag(GameplayTag::State_Ragdoll))
            {
                LiveContacts[I].HasThrowLanding=false;C.HasThrowLanding=false;
                auto Cap=T.CapsuleComponent;
                auto Move=T.GetGothicMovementComponent();
                if (Now-C.ThrowLandingAt<0.25f && C.CarryStandingMesh==T.Mesh && CarryStateSafe(T) &&
                    IsValid(Cap) && T.Mesh.GetAttachParent()==Cap && IsValid(Move) && Move.UpdatedComponent==Cap &&
                    !T.IsSitting() && !T.CharacterState.IsDoingAnyInteraction())
                {
                    FVector At=Cap.GetWorldLocation(),Goal=C.ThrowLanding;
                    FVector Step=Goal-At;
                    bool Clear=Step.SizeSquared()>9 && Step.SizeSquared()<200*200 &&
                        PalmPathClear(T,Goal+FVector(0,0,2),Goal,true) && PalmPathClear(T,At,Goal);
                    for (int J=1;Clear && J<=4;J++)
                    {
                        FVector Point=At+Step*(0.25f*J),Floor;
                        Clear=RecoveryFloorAt(T,Point-FVector(0,0,Cap.GetScaledCapsuleHalfHeight()),Floor) &&
                            Math::Abs(Point.Z-Floor.Z)<10.0f;
                    }
                    if (Clear)
                    {
                        FHitResult Stop;
                        Move.MoveUpdatedComponent(Step,T.GetActorRotation(),Stop,true,false);
                        Move.bForceNextFloorCheck=true;
                        C.SafeCapsule=Cap.GetWorldLocation();C.HasSafeCapsule=true;
                        LiveContacts[I].SafeCapsule=C.SafeCapsule;LiveContacts[I].HasSafeCapsule=true;
                        FVector Returned=C.SafeCapsule-At;Returned.Z=0;
                        FVector Relative=T.Mesh.RelativeLocation;
                        FVector Base=T.GetBaseTranslationOffset();
                        FVector Residual=Relative-Base;Residual.Z=0;
                        FVector WorldError=Cap.GetWorldTransform().TransformVector(Residual);WorldError.Z=0;
                        float Distance=float(Returned.Size());
                        if (!Stop.bStartPenetrating && (C.SafeCapsule-Goal).SizeSquared()<9 &&
                            Distance>8 && WorldError.GetSafeNormal().DotProduct(Returned.GetSafeNormal())< -0.94f &&
                            (WorldError+Returned).Size()<=Math::Max(6.0f,0.20f*Distance))
                        {
                            T.Mesh.SetRelativeLocation(FVector(Base.X,Base.Y,Relative.Z));
                        }
                    }
                }
            }
            if (Now-C.LastTouch>12.0f) { LiveContacts.RemoveAt(I); continue; }
            if (!C.RecoveryPending) continue;
            if (T.Mesh.IsSimulatingPhysics(n"pelvis"))
            {
                C.WasDown = true;
                FVector Right = T.Mesh.GetSocketLocation(n"clavicle_r") - T.Mesh.GetSocketLocation(n"clavicle_l");
                FVector Up = T.Mesh.GetSocketLocation(n"head") - T.Mesh.GetSocketLocation(n"pelvis");
                C.FaceUp = Right.CrossProduct(Up).Z >= 0.0f;
                LiveContacts[I] = C; continue;
            }
            if (!C.WasDown || T.HasGameplayTag(GameplayTag::State_Ragdoll)) continue;
            if (C.HasSafeCapsule) RestoreBuriedCapsule(T,C.SafeCapsule);
            LiveContacts[I].RecoveryPending = false;
            LiveContacts[I].RecoverUntil = Now + 1.0f;
            auto Anim = T.Mesh.GetAnimInstance();
            auto Montage = C.FaceUp ? GetUpBack : GetUpFront;
            float RecoveryGap;
            auto Movement = T.GetGothicMovementComponent();
            if (!IsValid(Anim) || !IsValid(Montage) || IsValid(T.GetCurrentMontage()) ||
                !IsValid(Movement) || !CapsuleFloor(T,Movement,T.GetActorLocation(),RecoveryGap) ||
                T.IsInConversation() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic)) continue;
            float Length = Anim.Montage_Play(Montage, 1.0f, EMontagePlayReturnType::MontageLength, 0.0f, false);
            LiveContacts[I].RecoverUntil = Now + Math::Clamp(Length, 0.5f, 4.0f);
        }
    }

    void BodyLeanTick(float Delta)
    {
        float Now = GetGameTimeSinceCreation();
        for (int I = BodyReactions.Num() - 1; I >= 0; I--)
        {
            auto R = BodyReactions[I];
            if (!IsValid(R.Mesh) || !IsValid(R.Target) || !IsValid(R.Target.CharacterState) || R.Target.GetWorld() != GetWorld() || R.Target.Mesh != R.Mesh)
            { BodyReactions.RemoveAt(I); continue; }
            bool Physical = R.Target.IsDead() || R.Target.IsDefeated() ||
                R.Target.HasGameplayTag(GameplayTag::State_Ragdoll) || R.Mesh.IsSimulatingPhysics(n"pelvis");
            FRotator Current = R.Mesh.RelativeRotation;
            bool Own = R.Applied && Current.Equals(R.Written, 0.02f);
            if (!Own) R.Base = Current;
            bool Stop = Physical || !Ready() || R.Target.IsInConversation() ||
                R.Target.HasGameplayTag(GameplayTag::State_PartOfCinematic);
            if (Stop || (Now - R.LastTouch > 0.12f && R.Drive.Size() < 0.06f))
            {
                // The defeat tag can arrive before Chaos takes the pelvis.
                // Release our exact lean in that kinematic interval so Gothic
                // cannot capture a VR tilt as its recovery pose.
                if (Own && (!Physical || (!R.Target.IsDead() && !R.Mesh.IsSimulatingPhysics(n"pelvis") &&
                    !R.Target.HasGameplayTag(GameplayTag::State_Ragdoll) && R.Mesh.GetAttachParent()==R.Target.CapsuleComponent)))
                    R.Mesh.SetRelativeRotation(R.Base);
                BodyReactions.RemoveAt(I); continue;
            }
            // Hold across a missed sample. Apply a single offset per actor after both hands.
            if (R.Desired.Size() > 0.01f || Now - R.LastTouch > 0.12f)
                R.Drive += (R.Desired.GetClampedToMaxSize(8.0f) - R.Drive) * (1.0f - Math::Exp(-10.0f * Delta));
            R.Desired = FVector::ZeroVector;
            FRotator Next = R.Base;
            Next.Pitch -= R.Drive.DotProduct(R.Mesh.GetForwardVector());
            Next.Roll += R.Drive.DotProduct(R.Mesh.GetRightVector());
            R.Mesh.SetRelativeRotation(Next);
            R.Written = R.Mesh.RelativeRotation; R.Applied = true;
            BodyReactions[I] = R;
            BodyReactionStatus = "continuous_lean";
        }
    }

    UPROPERTY() TArray<FVRLandingObservation> LandingActors;
    float NextLandingScan = 0.0f;
    UPROPERTY() int BodyLandingObserved = 0;
    UPROPERTY() int BodyLandingReleased = 0;
    UPROPERTY() FString LastBodyLanding = "idle";
    UPROPERTY() FName LastBodyLandingBone;

    bool LandingSurface(AGothicCharacter T,FVector From,FVector To,FVector&out Normal)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(UCollisionProfile::ConvertToObjectType(ECollisionChannel::ECC_PhysicsBody));
        TArray<AActor> Ignore; Ignore.Add(T); Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::SphereTraceMultiForObjects(From,To,2.5f,Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto Comp=Hit.Component;
            if (!IsValid(Comp) || IsValid(Cast<AGothicCharacter>(Comp.GetOwner())) ||
                (int(Comp.GetCollisionEnabled())!=2 && int(Comp.GetCollisionEnabled())!=3) ||
                Comp.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                T.Mesh.GetCollisionResponseToChannel(Comp.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            Normal=Hit.Normal.GetSafeNormal();
            if (Normal.SizeSquared()>0.9f) return true;
        }
        return false;
    }

    void LandingTick()
    {
        float Now=GetGameTimeSinceCreation();
        if (Now>=NextLandingScan)
        {
            NextLandingScan=Now+0.35f;
            TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::Pawn);
            Types.Add(UCollisionProfile::ConvertToObjectType(ECollisionChannel::ECC_PhysicsBody));
            TArray<AActor> Ignore; Ignore.Add(Hero);
            TArray<AActor> Nearby;
            System::SphereOverlapActors(Hero.GetActorLocation(),550.0f,Types,AGothicCharacter::StaticClass(),Ignore,Nearby);
            for (auto Actor : Nearby)
            {
                auto T=Cast<AGothicCharacter>(Actor);
                if (!IsValid(T) || T.IsActorBeingDestroyed() || T==Hero || !IsValid(T.Mesh) || !IsValid(T.CharacterState)) continue;
                int Slot=-1;
                for (int J=0; J<LandingActors.Num(); J++) if (LandingActors[J].Target==T) { Slot=J; break; }
                if (Slot<0)
                {
                    if (LandingActors.Num()>=16)
                    {
                        if (T.IsDead()) continue;
                        for (int J=0; J<LandingActors.Num(); J++)
                            if (LandingActors[J].State==2 && Now>=LandingActors[J].Until)
                            { LandingActors.RemoveAt(J); break; }
                        if (LandingActors.Num()>=16) continue;
                    }
                    FVRLandingObservation W; W.Target=T;
                    Slot=LandingActors.Num(); LandingActors.Add(W);
                }
                LandingActors[Slot].Seen=Now;
            }
        }
        for (int I=LandingActors.Num()-1; I>=0; I--)
        {
            if (Now<LandingActors[I].NextSample) continue;
            auto T=LandingActors[I].Target;
            if (!IsValid(T) || T.IsActorBeingDestroyed() || !IsValid(T.Mesh) || !IsValid(T.CharacterState) || T.GetWorld()!=GetWorld() ||
                (Now-LandingActors[I].Seen>2.5f && Now>LandingActors[I].Until))
            { LandingActors.RemoveAt(I); continue; }
            LandingActors[I].NextSample=Now+(Now<LandingActors[I].Until?0.08f:0.24f);
            int State=T.IsDead()?2:(T.IsDefeated() || T.HasGameplayTag(GameplayTag::State_Ragdoll)?1:0);
            auto Mesh=T.Mesh;
            if (State!=LandingActors[I].State)
            {
                int Previous=LandingActors[I].State;
                LandingActors[I].State=State;
                LandingActors[I].Until=0.0f;
                if (State==0) continue;
                FName Driver=n"pelvis";
                if (Mesh.GetBoneIndex(Driver)<0)
                {
                    FVector P,N; float32 Distance;
                    if (!Mesh.GetClosestPointOnPhysicsAsset(T.GetActorLocation(),P,N,Driver,Distance)) continue;
                }
                if (Previous<0 && (!Mesh.IsSimulatingPhysics(Driver) || Mesh.GetPhysicsLinearVelocity(Driver).SizeSquared()<30.0f*30.0f)) continue;
                LandingActors[I].Driver=Driver;
                LandingActors[I].Until=Now+2.0f;
                LandingActors[I].NextSample=Now+0.06f;
                LandingActors[I].Releases=0;
                LandingActors[I].MomentumUntil=0.0f;
                LandingActors[I].Limbs.Empty();
                TArray<FName> Candidates;
                Candidates.Add(n"hand_l"); Candidates.Add(n"hand_r"); Candidates.Add(n"foot_l"); Candidates.Add(n"foot_r");
                Candidates.Add(n"lowerarm_l"); Candidates.Add(n"lowerarm_r"); Candidates.Add(n"calf_l"); Candidates.Add(n"calf_r");
                Candidates.Add(n"head"); Candidates.Add(n"upperarm_l"); Candidates.Add(n"upperarm_r");
                Candidates.Add(n"thigh_l"); Candidates.Add(n"thigh_r");
                for (auto B : Candidates)
                    if (Mesh.GetBoneIndex(B)>=0) LandingActors[I].Limbs.Add(B);
                LandingActors[I].Span.Empty(); LandingActors[I].Lag.Empty();
                LandingActors[I].ParentSpan.Empty(); LandingActors[I].ParentSpan.SetNum(LandingActors[I].Limbs.Num());
                LandingActors[I].Span.SetNum(LandingActors[I].Limbs.Num()); LandingActors[I].Lag.SetNum(LandingActors[I].Limbs.Num());
                LastBodyLanding=State==2?"death_observed":"fall_observed"; BodyLandingObserved++;
            }
            if (Now>=LandingActors[I].Until || LandingActors[I].Releases>=4 || State==0 || !Mesh.IsSimulatingPhysics(LandingActors[I].Driver) ||
                T.IsInConversation() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic)) continue;
            if (Held.Contains(T)) { LandingActors[I].Until=0.0f; continue; }
            FVector Hip=Mesh.GetCenterOfMass(LandingActors[I].Driver);
            FVector DriverVelocity=Mesh.GetPhysicsLinearVelocity(LandingActors[I].Driver);
            if (DriverVelocity.SizeSquared()>18.0f*18.0f)
            { LandingActors[I].RecentVelocity=DriverVelocity; LandingActors[I].MomentumUntil=Now+0.22f; }
            for (int J=0; J<LandingActors[I].Limbs.Num() && LandingActors[I].Releases<4; J++)
            {
                FName B=LandingActors[I].Limbs[J];
                if (LandingActors[I].Lag[J]<0 || !Mesh.IsSimulatingPhysics(B)) continue;
                FVector Point=Mesh.GetCenterOfMass(B);
                FVector Reach=Hip-Point;
                float Previous=LandingActors[I].Span[J];
                float Dist=float(Reach.Size());
                LandingActors[I].Span[J]=Dist;
                FVector LimbV=Mesh.GetPhysicsLinearVelocity(B);
                // A grounded pelvis can support the torso while the adjacent
                // forearm or shin is still drawing a planted extremity away.
                FName Parent=Mesh.GetParentBone(B);
                bool LoadedJoint=false;
                FVector JointMotion=FVector::ZeroVector;
                if (Parent!=n"None" && Parent!=LandingActors[I].Driver && Mesh.IsSimulatingPhysics(Parent))
                {
                    FVector Link=Mesh.GetCenterOfMass(Parent)-Point;
                    float Was=LandingActors[I].ParentSpan[J];
                    LandingActors[I].ParentSpan[J]=float(Link.Size());
                    JointMotion=Mesh.GetPhysicsLinearVelocity(Parent);
                    LoadedJoint=Was>3.0f && Link.Size()-Was>0.45f && JointMotion.DotProduct(Link.GetSafeNormal())>18.0f;
                }
                // A torso may stop on an edge a sample before a planted hand
                // releases. Require prior observed extension on that same limb.
                bool Residual=LandingActors[I].Lag[J]>0 && Now<LandingActors[I].MomentumUntil &&
                    DriverVelocity.SizeSquared()<12.0f*12.0f && Dist>=Previous-0.15f;
                FVector Motion=LoadedJoint?JointMotion:(Residual?LandingActors[I].RecentVelocity:DriverVelocity);
                if (Previous<=0.0f || Dist<15.0f || LimbV.SizeSquared()>8.0f*8.0f ||
                    (!LoadedJoint && ((!Residual && Dist-Previous<0.5f) || Motion.DotProduct(Reach.GetSafeNormal())<18.0f)))
                { LandingActors[I].Lag[J]=0; continue; }
                LandingActors[I].Lag[J]+=1;
                if (LandingActors[I].Lag[J]<2) continue;
                FVector Normal;
                if (!LandingSurface(T,Point,Point-FVector(0,0,10.0f),Normal) &&
                    !LandingSurface(T,Point,Point-Reach.GetSafeNormal()*10.0f,Normal) &&
                    !LandingSurface(T,Point,Point+FVector(10,0,0),Normal) &&
                    !LandingSurface(T,Point,Point-FVector(10,0,0),Normal) &&
                    !LandingSurface(T,Point,Point+FVector(0,10,0),Normal) &&
                    !LandingSurface(T,Point,Point-FVector(0,10,0),Normal)) continue;
                FVector Free=Motion-Normal*Math::Min(0.0f,Motion.DotProduct(Normal));
                FVector Step=(Free-LimbV).GetClampedToMaxSize(40.0f);
                Step-=Normal*Math::Min(0.0f,Step.DotProduct(Normal));
                if (Step.SizeSquared()<6.0f*6.0f) continue;
                LandingActors[I].Lag[J]=-1;
                LandingActors[I].Releases+=1;
                Mesh.WakeRigidBody(B);
                Mesh.SetPhysicsLinearVelocity(Step,true,B);
                BodyLandingReleased++; LastBodyLandingBone=B;
                LastBodyLanding=State==2?"death_limb_released":"downed_limb_released";
            }
        }
    }

    UPROPERTY() TArray<FGothicVRProneProjectile> ProneProjectiles;
    UPROPERTY() int ProjectileDeathRequests=0;
    UPROPERTY() int ProjectileDeathBodies=0;

    // Called while constructing the stock damage execution. Only record a candidate here.
    void ObserveProneProjectile(AGothicCharacter Target,bool Finishing=false)
    {
        if (!IsValid(Target) || Target==Hero || Target.IsPlayerControlled() || !Target.IsHuman() ||
            Target.GetWorld()!=GetWorld() || !OwnDownedPose(Target,Target.Mesh) ||
            Target.IsInConversation() || !IsValid(Target.Mesh) ||
            Target.Mesh.GetBoneIndex(n"head")<0 || Target.Mesh.GetBoneIndex(n"pelvis")<0) return;
        FVector Axis=Target.Mesh.GetSocketLocation(n"head")-Target.Mesh.GetSocketLocation(n"pelvis");
        if (Axis.SizeSquared()<400 || Math::Abs(Axis.GetSafeNormal().Z)>0.82f) return;
        // The melee finisher waits for its stock death callback. A projectile that
        // independently caused ordinary damage only has a short correlation window.
        float Until=GetGameTimeSinceCreation()+(Finishing ? 2.4f : 0.35f);
        for(int I=0;I<ProneProjectiles.Num();I++) {
            if(ProneProjectiles[I].Target!=Target) continue;
            if(Finishing && !ProneProjectiles[I].Requested) {
                ProneProjectiles[I].Finishing=true;
                ProneProjectiles[I].Until=Math::Max(ProneProjectiles[I].Until,Until);
            }
            return;
        }
        if(ProneProjectiles.Num()>=4) return;
        FGothicVRProneProjectile P;
        P.Target=Target;P.Mesh=Target.Mesh;P.Until=Until;P.Finishing=Finishing;
        ProneProjectiles.Add(P);
    }

    void ProjectileDeathTick()
    {
        float Now=GetGameTimeSinceCreation();
        for(int I=ProneProjectiles.Num()-1;I>=0;I--){
            auto P=ProneProjectiles[I];
            if(!Ready() || Now>P.Until || !IsValid(P.Target) || P.Target.IsActorBeingDestroyed() ||
                P.Target.GetWorld()!=GetWorld() || !IsValid(P.Target.CharacterState) ||
                !IsValid(P.Mesh) || P.Mesh!=P.Target.Mesh || P.Target.HasGameplayTag(GameplayTag::State_PartOfCinematic)){
                ProneProjectiles.RemoveAt(I);continue;
            }
            if(!P.Target.IsDead()) {
                // Start in the existing floor pose before stock can choose a standing death montage.
                if(P.Finishing && !P.Prepared && OwnDownedPose(P.Target,P.Mesh)){
                    ProneProjectiles[I].Prepared=true;
                    if(!P.Mesh.IsSimulatingPhysics(n"pelvis")){
                        int Slot=BeginDowned(P.Target,Now);
                        if(Slot>=0) {
                            EnableDownedTorso(P.Target,Slot);
                            DownedBodies[Slot].ReleasePoseTethers=DownedBodies[Slot].OwnPelvis;
                        }
                    }
                }
                continue;
            }
            if(P.DeadSince<0) {
                ProneProjectiles[I].DeadSince=Now;
                ProneProjectiles[I].Until=Now+1.25f;
            }
            if(P.Mesh.IsSimulatingPhysics(n"pelvis")){
                if(!P.SawSimulation){ProjectileDeathBodies++;ProneProjectiles[I].SawSimulation=true;}
                continue;
            }
            // Give the native death callback two or more frames to establish its own bodies.
            if(!P.Requested && P.DeadSince>=0 && Now-P.DeadSince>=0.10f){
                ProneProjectiles[I].Requested=true;
                ProjectileDeathRequests++;
                WakeCorpseContact(P.Target,n"pelvis");
            }
        }
    }

    void WakeCorpseContact(AGothicCharacter Target, FName ContactBone)
    {
        // Only a confirmed corpse, in an engine-owned Tick. Let Gothic own the
        // skeleton and its death state; never rebuild constraints or force a mesh
        // into simulation. Action_Ragdoll is the game's own restart event.
        if (!Target.IsDead() || !IsValid(Target.Mesh) || Target.IsPlayerControlled()) return;
        auto Mesh = Target.Mesh;
        float Now = GetGameTimeSinceCreation();
        int Index = -1;
        for (int I = 0; I < CorpseContacts.Num(); I++)
            if (CorpseContacts[I].Target == Target) { Index = I; break; }
        if (Index < 0)
        {
            if (CorpseContacts.Num() >= 8) CorpseContacts.RemoveAt(0);
            FGothicVRCorpseContact Entry; Entry.Target = Target;
            Index = CorpseContacts.Num(); CorpseContacts.Add(Entry);
        }
        auto C = CorpseContacts[Index];
        C.LastTouch = Now;
        CorpseTarget = Target.GetPathName();
        // Hair/secondary bodies can remain simulated after the actual corpse
        // froze. Test the contacted chain, not merely IsAnySimulatingPhysics.
        CorpseSimulating = SimulatedBone(Mesh, ContactBone) != n"None";
        CorpseAnySimulation = Mesh.IsAnySimulatingPhysics();
        CorpseAwake = Mesh.IsAnyRigidBodyAwake();
        CorpseCollision = int(Mesh.GetCollisionEnabled());
        CorpseRagdollTag = Target.HasGameplayTag(GameplayTag::State_Ragdoll);
        if (CorpseSimulating)
        {
            if (!C.ObservedSimulation && C.NextRagdoll > 0.0f) CorpseResumeCount += 1;
            C.ObservedSimulation = true;
            if (Now >= C.NextWake)
            {
                C.NextWake = Now + 0.25f;
                Mesh.WakeAllRigidBodies();
                CorpseWakeRequests += 1;
            }
            CorpseStatus = "native_body_active";
        }
        else if (Now >= C.NextRagdoll)
        {
            C.ObservedSimulation = false;
            C.NextRagdoll = Now + 2.0f;
            CorpseContacts[Index] = C;
            FGameplayEventData Event;
            GothicGAS::AddTargetRagdollData(Event, 3.0f);
            GothicGAS::SendGameplayEvent(Target, GameplayTag::Action_Ragdoll, Event);
            CorpseRagdollRequests += 1;
            CorpseStatus = "native_ragdoll_requested";
            // Observe on the next frame. Sending an event is not confirmation.
            return;
        }
        else CorpseStatus = "waiting_for_native_ragdoll";
        CorpseContacts[Index] = C;
    }

    bool StandingLimbGrip(AGothicCharacter Target,FName Bone) const
    {
        return HandStrength<100.0f && IsValid(Target) && Target!=Hero && !Target.IsPlayerControlled() &&
            Target.IsHuman() && !Target.IsDead() && !Target.IsDefeated() && !Target.IsSitting() &&
            CarryStateSafe(Target) && IsValid(Target.Mesh) && !Target.HasGameplayTag(GameplayTag::State_Ragdoll) &&
            !Target.Mesh.IsSimulatingPhysics(n"pelvis") && IsValid(Target.CharacterMovement) &&
            (Target.CharacterMovement.IsMovingOnGround() || Target.CharacterMovement.MovementMode==EMovementMode::MOVE_Custom) &&
            IsCarryLimb(Bone) && Bone!=n"clavicle_l" && Bone!=n"clavicle_r";
    }

    FName ArmRoot(USkeletalMeshComponent Mesh, FName ContactBone, bool IncludeLeg=false)
    {
        FName Bone = ContactBone;
        for (int Depth = 0; Depth < 16 && Mesh.GetBoneIndex(Bone) >= 0; Depth++)
        {
            if (Bone == n"upperarm_l" || Bone == n"upperarm_r") return Bone;
            if (IncludeLeg && (Bone==n"thigh_l" || Bone==n"thigh_r")) return Bone;
            Bone = Mesh.GetParentBone(Bone);
        }
        return n"None";
    }

    void EndArm(int I, bool Restore)
    {
        auto Arm = ArmDrives[I];
        FGothicVRArmDrive Empty;
        ArmDrives[I] = Empty;
        if (GripModes[I] == 2 && Held[I] == Arm.Target) ReleaseHand(I);
        if (Restore && IsValid(Arm.Mesh))
        {
            Arm.Mesh.SetAllBodiesBelowPhysicsBlendWeight(Arm.Root, 0.0f, false, true);
            Arm.Mesh.SetAllBodiesBelowSimulatePhysics(Arm.Root, false, true);
        }
    }

    void ArmTick(float Delta)
    {
        float Now = GetGameTimeSinceCreation();
        for (int I = 0; I < ArmDrives.Num(); I++)
        {
            auto Arm = ArmDrives[I];
            if (!IsValid(Arm.Mesh)) continue;
            bool Native = !IsValid(Arm.Target) || !IsValid(Arm.Target.CharacterState) ||
                Arm.Target.GetWorld() != GetWorld() || Arm.Target.Mesh != Arm.Mesh || Arm.Target.IsDead() ||
                Arm.Target.IsDefeated() || Arm.Target.HasGameplayTag(GameplayTag::State_Ragdoll) || Arm.Mesh.IsSimulatingPhysics(n"pelvis");
            if (Native) { EndArm(I, false); continue; }
            bool Active = Ready() && Hands[I].Target == Arm.Target && Hands[I].Grip && Now - Hands[I].Time < 0.15f &&
                Now - Arm.LastTouch < 0.15f;
            float Want = Active ? 0.85f : 0.0f;
            float Weight = Arm.Weight + (Want - Arm.Weight) * (1.0f - Math::Exp(-12.0f * Delta));
            if (!Active && Weight < 0.025f) { EndArm(I, true); continue; }
            Arm.Mesh.SetAllBodiesBelowPhysicsBlendWeight(Arm.Root, Weight, false, true);
            ArmDrives[I].Weight = Weight;
        }
    }

    UPROPERTY() FString ArmGripStatus = "idle";
    UPROPERTY() FName ArmGripBone;
    UPROPERTY() int ArmGripStarts = 0;
    bool DriveArm(int I, FGothicVRBodyInput Input)
    {
        auto Target = Input.Target;
        if (!Input.Grip || !Target.IsHuman() || Target.IsDead() || Target.IsDefeated() || Target.IsInConversation() ||
            Target.HasGameplayTag(GameplayTag::State_Ragdoll) || Target.HasGameplayTag(GameplayTag::State_PartOfCinematic)) return false;
        auto Mesh = Target.Mesh;
        ArmGripBone = Input.Bone;
        bool Local=StandingLimbGrip(Target,Input.Bone);
        FName RootBone = ArmRoot(Mesh, Input.Bone, Local);
        if (RootBone == n"None") { ArmGripStatus = "outside_arm"; return false; }
        if (ArmDrives[I].Mesh == Mesh && ArmDrives[I].Root == RootBone)
        { ArmDrives[I].LastTouch = GetGameTimeSinceCreation(); return true; }
        if (IsValid(ArmDrives[I].Mesh) || (ArmDrives[1-I].Mesh == Mesh && ArmDrives[1-I].Root == RootBone)) return false;
        if (Mesh.IsSimulatingPhysics(n"pelvis") ||
            !(int(Mesh.GetCollisionEnabled()) == 2 || int(Mesh.GetCollisionEnabled()) == 3)) { ArmGripStatus = "mesh_collision_or_pelvis"; return false; }
        FVector Closest, Normal;
        FName ClosestBone;
        float32 Distance = 0.0f;
        if (!Mesh.GetClosestPointOnPhysicsAsset(Input.Point, Closest, Normal, ClosestBone, Distance)) { ArmGripStatus = "no_physics_surface"; return false; }
        if (Local && (ArmRoot(Mesh,ClosestBone,true)!=RootBone || (Closest-Input.Point).SizeSquared()>8.0f*8.0f))
        { ArmGripStatus="outside_limb_surface";return false; }
        // Only claim an entirely kinematic arm. The shoulder stays attached to the animated chest.
        for (int J = Mesh.GetBoneIndex(RootBone); J < Mesh.GetNumBones(); J++)
        {
            FName Bone = Mesh.GetBoneName(J);
            if (Mesh.IsSimulatingPhysics(Bone) && ArmRoot(Mesh, Bone, Local) == RootBone) return false;
        }
        Mesh.SetAllBodiesBelowSimulatePhysics(RootBone, true, true);
        Mesh.SetAllBodiesBelowPhysicsBlendWeight(RootBone, 0.0f, false, true);
        ArmDrives[I].Target = Target; ArmDrives[I].Mesh = Mesh; ArmDrives[I].Root = RootBone;
        ArmDrives[I].StartAnchor = Input.Point - Target.GetActorLocation();
        ArmDrives[I].LastTouch = GetGameTimeSinceCreation();
        if (SimulatedBone(Mesh, Input.Bone) == n"None") { ArmGripStatus = "no_simulated_arm"; EndArm(I, true); GripRetry[I] = GetGameTimeSinceCreation() + 0.6f; return false; }
        ArmGripStarts += 1; ArmGripStatus = "arm_started";
        return true;
    }

    bool IsFaceContact(AGothicCharacter Target, FGothicVRBodyInput Hit)
    {
        if (!IsValid(Target.Mesh) || Target.Mesh.GetBoneIndex(n"head") < 0) return false;
        FVector Offset = Hit.Point - Target.Mesh.GetSocketLocation(n"head");
        return Offset.SizeSquared() <= 19.0f*19.0f && Offset.DotProduct(Target.GetActorForwardVector()) >= -2.0f;
    }

    void QueueFaceLaunch(FGothicVRBodyInput Hit, float Now)
    {
        auto Target = Hit.Target;
        // GAS owns damage and defeat. Do not replace a defeat or an existing ragdoll.
        if (!Target.IsDead() && !Target.IsDefeated() && Target.GetHealthAttribute() > 1.0f &&
            !Target.Mesh.IsSimulatingPhysics(n"pelvis") &&
            !Target.HasGameplayTag(GameplayTag::State_Ragdoll))
            RequestLiveRagdoll(Target, Now, true);
        for (int J=0; J<FaceLaunches.Num(); J++)
            if (FaceLaunches[J].Target==Target) return;
        FaceLaunches.Add(Hit);
        if (Hit.PalmLaunchSpeed<=0) FaceLaunchQueued += 1;
    }

    bool CanOverpower(AGothicCharacter Target) const
    {
        if (!IsValid(Hero) || !IsValid(Hero.CharacterState) || !IsValid(Target) ||
            Target==Hero || Target.IsPlayerControlled() || Target.GetWorld()!=GetWorld() ||
            !IsValid(Target.CharacterState)) return false;
        float Opponent=Target.CharacterState.GetStrengthAttribute(-1.0f);
        return Opponent>=0 && Hero.CharacterState.GetStrengthAttribute(-1.0f)>=Opponent;
    }

    bool CanStrongRagdoll(AGothicCharacter Target)
    {
        return IsValid(Target.Mesh) && Target.Mesh.GetNumBones()>0 && CarryStateSafe(Target);
    }

    bool CarryStateSafe(AGothicCharacter Target) const
    {
        return !Target.IsInConversation() && !Target.IsClimbingLadderOrWall() &&
            !Target.IsSwimming() && !Target.IsDiving() && !Target.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
            !Target.HasGameplayTag(GameplayTag::State_UnKillable) && !Target.HasGameplayTag(GameplayTag::State_Invulnerable);
    }

    UPROPERTY() TArray<FGothicVRCarryGesture> CarryGestures;
    bool IsCarryTorso(FName Bone)
    {
        FString Part=Bone.ToString().ToLower();
        return Part=="pelvis" || Part=="hips" || Part=="hip" || Part=="chest" ||
            Part=="torso" || Part.StartsWith("spine") || Part.StartsWith("bip01 spine") || Part=="bip01 pelvis";
    }
    bool IsCarryLimb(FName Bone) const
    {
        return Bone==n"clavicle_l" || Bone==n"clavicle_r" || Bone==n"upperarm_l" || Bone==n"upperarm_r" || Bone==n"lowerarm_l" || Bone==n"lowerarm_r" || Bone==n"hand_l" || Bone==n"hand_r" ||
            Bone==n"thigh_l" || Bone==n"thigh_r" || Bone==n"calf_l" || Bone==n"calf_r" || Bone==n"foot_l" || Bone==n"foot_r" || Bone==n"ball_l" || Bone==n"ball_r" ||
            Bone==n"b_legup_l" || Bone==n"b_legup_r" || Bone==n"b_legdown_l" || Bone==n"b_legdown_r" || Bone==n"b_ankle_l" || Bone==n"b_ankle_r" || Bone==n"b_toe_l" || Bone==n"b_toe_r" ||
            Bone==n"paw_l" || Bone==n"paw_r" || Bone==n"foreleg_l" || Bone==n"foreleg_r" || Bone==n"hindleg_l" || Bone==n"hindleg_r" || Bone==n"wing_l" || Bone==n"wing_r" ||
            Bone==n"wing_01_l" || Bone==n"wing_01_r" || Bone==n"wing_02_l" || Bone==n"wing_02_r" || Bone==n"wing_03_l" || Bone==n"wing_03_r" || Bone==n"wing_04_l" || Bone==n"wing_04_r";
    }
    bool CarryColliderAllowed(FName Requested,FName Collider,bool StrongPull)
    {
        if (IsCarryTorso(Requested)) return IsCarryTorso(Collider);
        return StrongPull && IsCarryLimb(Requested) && IsCarryLimb(Collider);
    }
    void UpdateCarryGesture(int Hand,FGothicVRBodyInput Input,bool Active)
    {
        auto G=CarryGestures[Hand];
        if (!Active || !Input.Grip)
        {
            if (IsValid(G.Target)) { FGothicVRCarryGesture Empty; CarryGestures[Hand]=Empty; }
            return;
        }
        FVector P=Input.Goal-Hero.GetActorLocation();
        if (G.Target!=Input.Target || G.Serial!=Input.GripSerial || Input.Time-G.LastTime>0.10f)
        {
            FGothicVRCarryGesture NewGrip;
            NewGrip.Target=Input.Target;NewGrip.Serial=Input.GripSerial;NewGrip.FirstPoint=Input.Point;
            NewGrip.Start=P;NewGrip.Last=P;NewGrip.LastTime=Input.Time;NewGrip.StartTime=Input.Time;
            NewGrip.Allowed=IsCarryTorso(Input.Bone);CarryGestures[Hand]=NewGrip;return;
        }
        float Dt=Input.Time-G.LastTime;
        if (Dt<=0) return;
        FVector Step=P-G.Last;
        if (!G.Allowed && IsCarryLimb(Input.Bone))
        {
            FVector Travel=P-G.Start;
            if (Step.Size()>24.0f || Input.Time-G.StartTime>0.22f || Step.Size()<65.0f*Dt ||
                Step.DotProduct(Travel)<0 || Input.Velocity.DotProduct(Travel.GetSafeNormal())<85.0f)
            { G.Start=P;G.StartTime=Input.Time;G.Samples=0; }
            else
            {
                G.Samples++;
                if (G.Samples>=3 && Travel.Size()>=16.0f && Travel.Size()>=100.0f*(Input.Time-G.StartTime))
                { G.StrongPull=true;G.Allowed=true; }
            }
        }
        G.Last=P;G.LastTime=Input.Time;CarryGestures[Hand]=G;
    }
    bool LiveContactRagdoll(AGothicCharacter Target, FGothicVRBodyInput Input, float Pressure, int Hand)
    {
        // Full native knockdown for a deliberate pull/shove. This is not a
        // balanced physical-animation puppet: the NPC can fall and get up.
        // Never touch the unsafe PhysicalAnimationComponent path from 220.
        bool CreatureCarry=!Target.IsHuman() && Input.Grip && CarryGestures[Hand].Allowed &&
            HandStrength>=100.0f && IsValid(Target.Mesh) && Target.Mesh.GetBoneIndex(Input.Bone)>=0 && CarryStateSafe(Target);
        if (Target.IsDead() || Target.IsDefeated() || (!CreatureCarry && !CanStrongRagdoll(Target))) return false;
        float Now = GetGameTimeSinceCreation();
        int Index = -1;
        for (int I = 0; I < LiveContacts.Num(); I++)
            if (LiveContacts[I].Target == Target) { Index = I; break; }
        bool Physical = SimulatedBone(Target.Mesh, Input.Bone) != n"None";
        bool DrivenArm = ArmDrives[Hand].Target == Target && ArmDrives[Hand].Root == ArmRoot(Target.Mesh, Input.Bone);
        if (Physical && !DrivenArm)
        {
            if (Index >= 0 && !LiveContacts[Index].ObservedSimulation)
            {
                LiveContacts[Index].ObservedSimulation = true;
                LiveRagdollResumes += 1;
            }
            LiveRagdollStatus = "native_body_active";
            return true;
        }
        float Approach = Math::Max(0.0f, -Input.Velocity.DotProduct(Input.Normal));
        FVector Pull = Input.Goal - Input.Point;
        if (DrivenArm) Pull = Input.Goal - Target.GetActorLocation() - ArmDrives[Hand].StartAnchor;
        float PullSpeed = Input.Velocity.DotProduct(Pull.GetSafeNormal());
        // Count inward travel from distinct controller samples on the same NPC.
        auto Prev = PushSamples[Hand];
        float Gap = Input.Time - Prev.Time;
        bool Fast = !Input.Grip && Approach >= 200.0f && Approach * StrengthScale >= 315.0f;
        if (!Fast || Prev.Target != Target || Prev.Grip || Gap > 0.065f) PushTravel[Hand] = 0.0f;
        else if (Gap > 0.0001f)
        {
            float Step = -(Input.Goal - Prev.Goal).DotProduct(Input.Normal);
            if (Step <= 0.0f || Step > 28.0f) PushTravel[Hand] = 0.0f;
            else PushTravel[Hand] += Math::Min(Step, 5.0f);
        }
        PushSamples[Hand] = Input;
        bool Strong = Input.Grip ? (Pull.Size() >= 38.0f && PullSpeed >= 155.0f && PullSpeed * StrengthScale >= 240.0f) :
            (Fast && Pressure >= 7.0f && PushTravel[Hand] >= 7.0f);
        bool StrongLift = HandStrength >= 100.0f && Input.Grip && Pull.Z >= 12.0f;
        if (CreatureCarry && !StrongLift) return false;
        if (Input.Grip && !CarryGestures[Hand].Allowed) return false;
        if (StrongLift) Strong = true;
        if (Index >= 0 && Now < LiveContacts[Index].NextRagdoll)
        {
            LiveRagdollStatus = "awaiting_native_body";
            return true; // never compete with native knockdown using capsule motion
        }
        if (Target.HasGameplayTag(GameplayTag::State_Ragdoll)) return true;
        if (!Strong) return false;
        if (!CanOverpower(Target))
            return false;
        return RequestLiveRagdoll(Target, Now, StrongLift, StrongLift);
    }

    bool RequestLiveRagdoll(AGothicCharacter Target, float Now, bool CheckNavFloor, bool Carry = false)
    {
        int Index = -1;
        for (int I = 0; I < LiveContacts.Num(); I++)
            if (LiveContacts[I].Target == Target) { Index = I; break; }
        if (Index >= 0 && Now < LiveContacts[Index].NextRagdoll) return true;
        auto Movement = Target.GetGothicMovementComponent();
        if (!Target.IsSitting() && !Target.HasGameplayTag(GameplayTag::State_Ragdoll) &&
            (!IsValid(Movement) || !CanDisplaceBody(Target, Movement,true)))
        {
            if (!CheckNavFloor || !NavFloorForStrongRagdoll(Target,Movement,BodyFloorDistance)) return false;
            BodyEligibility = "nav_floor_native_ragdoll";
        }
        if (Index < 0)
        {
            if (LiveContacts.Num() >= 8)
            {
                int Oldest=0;
                while (Oldest<LiveContacts.Num() && LiveContacts[Oldest].CarryRagdoll) Oldest++;
                if (Oldest==LiveContacts.Num()) return false;
                LiveContacts.RemoveAt(Oldest);
            }
            FGothicVRCorpseContact Entry; Entry.Target = Target;
            Index = LiveContacts.Num(); LiveContacts.Add(Entry);
        }
        LiveContacts[Index].LastTouch = Now;
        LiveContacts[Index].NextRagdoll = Now + 2.0f;
        LiveContacts[Index].ObservedSimulation = false;
        LiveContacts[Index].SafeCapsule = Target.GetActorLocation();
        float FloorGap;
        LiveContacts[Index].HasSafeCapsule = IsValid(Movement) && CapsuleFloor(Target,Movement,Target.GetActorLocation(),FloorGap);
        LiveContacts[Index].RecoveryPending = Target.IsHuman(); LiveContacts[Index].WasDown = false;
        LiveContacts[Index].CarryRagdoll=Carry;
        LiveContacts[Index].CarryStandingMesh=nullptr;
        if (Carry && !Target.IsSitting() && !Target.Mesh.IsSimulatingPhysics(n"pelvis") &&
            Target.Mesh.GetAttachParent()==Target.CapsuleComponent &&
            (Target.Mesh.RelativeLocation-Target.GetBaseTranslationOffset()).SizeSquared()<9.0f &&
            Target.Mesh.RelativeRotation.Equals(Target.GetBaseRotationOffset(),2.0f))
            LiveContacts[Index].CarryStandingMesh=Target.Mesh;
        LiveContacts[Index].NextCarryFloorCheck=Now;
        LiveContacts[Index].ThrownFromCarry=false;
        LiveContacts[Index].RestingCarrySince=-1;
        for (int I = 0; I < BodyMotions.Num(); I++)
            if (BodyMotions[I].Target == Target) ClearBodyMotion(I);
        for (int J = 0; J < ArmDrives.Num(); J++)
            if (ArmDrives[J].Target == Target) EndArm(J, true);
        LiveRagdollTarget = Target.GetPathName();
        LiveRagdollStatus = "native_ragdoll_requested";
        LiveRagdollRequests += 1;
        FGameplayEventData Event;
        // A drag uses an explicit end event on release/landing; the native
        // timeout also bounds recovery if the world owner disappears.
        if (Carry) GothicGAS::AddTargetRagdollData(Event, 600.0f);
        else GothicGAS::AddTargetRagdollData(Event, 3.0f);
        GothicGAS::SendGameplayEvent(Target, GameplayTag::Action_Ragdoll, Event);
        return true;
    }

    void EndCarryRagdoll(AGothicCharacter T)
    {
        if (!IsValid(T) || T.IsActorBeingDestroyed() || T.GetWorld()!=GetWorld() || !IsValid(T.CharacterState) ||
            T.IsDead() || !T.HasGameplayTag(GameplayTag::State_Ragdoll)) return;
        FGameplayEventData Event;
        GothicGAS::SendGameplayEvent(T,GameplayTag::End_Action_Ragdoll,Event);
    }

    UFUNCTION(BlueprintCallable)
    void ReleaseStrongBody(int Hand, AActor Actor, FVector HandVelocity)
    {
        if (Hand < 0 || Hand >= BodyReleases.Num() || !Ready() || !IsValid(Actor) ||
            Held[Hand] != Actor || GripModes[Hand] != 2 || !CarryGestures[Hand].Allowed || HandStrength < 100.0f || !CanOverpower(Held[Hand])) return;
        FGothicVRBodyInput Req;
        Req.Target = Held[Hand]; Req.Time = GetGameTimeSinceCreation();
        Req.Velocity = HandVelocity.GetClampedToMaxSize(600.0f);
        BodyReleases[Hand] = Req;
    }

    bool CanTakeThrowImpact(AGothicCharacter T) const
    {
        return Ready() && IsValid(T) && IsValid(T.CharacterState) && IsValid(T.Mesh) &&
            T.GetWorld()==GetWorld() && T!=Hero && !T.IsPlayerControlled() &&
            !T.IsDead() && !T.IsInConversation() && !Hero.IsInConversation() &&
            !T.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
            !T.HasGameplayTag(GameplayTag::State_Immortal) &&
            !T.HasGameplayTag(GameplayTag::State_IgnoreAllDamage) &&
            !T.HasGameplayTag(GameplayTag::State_Invulnerable) &&
            !T.HasGameplayTag(GameplayTag::State_UnKillable) && FinishingDamageFilterAllows(T);
    }

    void WatchThrowImpact(AGothicCharacter T,FVector VelocityChange,float Now)
    {
        if (!CanTakeThrowImpact(T)) return;
        for (int I=ThrowFlights.Num()-1; I>=0; --I)
            if (ThrowFlights[I].Target==T) ThrowFlights.RemoveAt(I);
        FGothicVRThrowFlight Flight;
        Flight.Target=T; Flight.Health=T.GetHealthAttribute(); Flight.Expires=Now+2.5f;
        TArray<FName> Parts;
        Parts.Add(n"pelvis"); Parts.Add(n"spine_03"); Parts.Add(n"head");
        Parts.Add(n"foot_l"); Parts.Add(n"foot_r"); Parts.Add(n"hand_l"); Parts.Add(n"hand_r");
        for (FName Bone : Parts)
        {
            if (!T.Mesh.IsSimulatingPhysics(Bone)) continue;
            FGothicVRImpactSample Sample;
            Sample.Bone=Bone; Sample.Center=T.Mesh.GetCenterOfMass(Bone);
            Sample.Velocity=T.Mesh.GetPhysicsLinearVelocity(Bone)+VelocityChange;
            Flight.Samples.Add(Sample);
        }
        if (Flight.Samples.Num()>0) ThrowFlights.Add(Flight);
    }

    void ThrowImpactTick(float Now)
    {
        for (int I=ThrowFlights.Num()-1; I>=0; --I)
        {
            auto T=ThrowFlights[I].Target;
            if (Now>ThrowFlights[I].Expires || !CanTakeThrowImpact(T) || Held.Contains(T) ||
                !T.Mesh.IsSimulatingPhysics(n"pelvis") || T.GetHealthAttribute()<ThrowFlights[I].Health)
            { ThrowFlights.RemoveAt(I); continue; }
            for (int J=0; J<ThrowFlights[I].Samples.Num(); ++J)
            {
                auto Prev=ThrowFlights[I].Samples[J];
                if (!T.Mesh.IsSimulatingPhysics(Prev.Bone)) continue;
                FVector Center=T.Mesh.GetCenterOfMass(Prev.Bone);
                FVector Current=T.Mesh.GetPhysicsLinearVelocity(Prev.Bone);
                ThrowFlights[I].Samples[J].Center=Center;
                ThrowFlights[I].Samples[J].Velocity=Current;
                FVector Change=Current-Prev.Velocity;
                if (Prev.Velocity.SizeSquared()<260*260 || Change.SizeSquared()<90*90) continue;
                // A constraint alone can slow a limb. Require a solid near this particular body.
                FHitResult Wall;
                if (!GripPathBlocked(T,Prev.Center,Center+Prev.Velocity.GetSafeNormal()*32.0f,true,Wall,true)) continue;
                FVector Normal=Wall.ImpactNormal.GetSafeNormal();
                float Speed=float(-Prev.Velocity.DotProduct(Normal));
                if (Speed<260.0f || Change.DotProduct(Normal)<Math::Max(90.0f,Speed*0.23f)) continue;
                FVector Surface;
                float Gap=T.Mesh.GetClosestPointOnCollision(Wall.ImpactPoint,Surface,Prev.Bone);
                if (Gap<0 || Gap>8.0f) continue;
                ThrowFlights.RemoveAt(I);
                FGameplayEffectContext_HitResponse Data;
                Data.Impact=GameplayTag::Combat_HitType_Dot;
                Data.WeaponUsed=UWorldFallImpactWeapon::StaticClass();
                Data.SourceDirection=GameplayTag::Combat_Direction_Undirectional;
                Data.MultiplierDamages.Add(GameplayTag::Item_Damage_Impact_Falling,float32(Math::Clamp((Speed-220.0f)*0.11f,4.0f,85.0f)));
                FHitResult Strike;
                Strike.SetActor(T); Strike.SetComponent(T.Mesh); Strike.BoneName=Prev.Bone;
                Strike.Location=Wall.ImpactPoint; Strike.ImpactPoint=Wall.ImpactPoint; Strike.ImpactNormal=Normal;
                float Before=T.GetHealthAttribute();
                ThrowImpactCalls++; LastThrowImpactSpeed=Speed;
                GothicGAS::ApplyDamageTo(Hero.GetGothicAbilitySystemComponent(),Hero,nullptr,T.GetGothicAbilitySystemComponent(),Data,Strike);
                if (IsValid(T) && IsValid(T.CharacterState)) LastThrowImpactLoss=Before-T.GetHealthAttribute();
                break;
            }
        }
    }

    void ObserveBodyFlight(AGothicCharacter T,float Now)
    {
        for (int J=0;J<DownedBodies.Num();J++)
        {
            if (DownedBodies[J].Target!=T || !DownedBodies[J].OwnPelvis || !T.Mesh.IsSimulatingPhysics(n"pelvis")) continue;
            DownedBodies[J].ObserveReleasedHip=true;
            DownedBodies[J].WaitingForStandingRoom=false;
            DownedBodies[J].HasReleasedStand=false;
            DownedBodies[J].HipReleasedAt=Now;
            DownedBodies[J].HipSampleAt=Now;
            DownedBodies[J].HipQuietSince=Now;
            DownedBodies[J].ReleasedHip=T.Mesh.GetCenterOfMass(n"pelvis");
            DownedBodies[J].ObservedHip=DownedBodies[J].ReleasedHip;
            DownedBodies[J].QuietHip=DownedBodies[J].ReleasedHip;
        }
    }

    void StrongBodyTick(float Now)
    {
        ThrowImpactTick(Now);
        for (int I = 0; I < BodyReleases.Num(); I++)
        {
            auto Release = BodyReleases[I];
            if (!IsValid(Release.Target)) continue;
            FGothicVRBodyInput Empty;
            BodyReleases[I] = Empty;
            auto T = Release.Target;
            if (!Ready() || HandStrength < 100.0f || !CanOverpower(T) || Now-Release.Time > 0.15f ||
                Held[I] != T || GripModes[I] != 2 || T.GetWorld()!=GetWorld() || !IsValid(T.Mesh) ||
                !IsValid(T.CharacterState)) continue;
            FName Driver=FlightDriver(T);
            if (Driver==n"None") continue;
            ReleaseHand(I);
            if (Held[1-I]!=T && !T.IsDead() && T.IsDefeated())
                for (int J=0;J<DownedRecovery.Num();J++) {
                    if (DownedRecovery[J].Target!=T) continue;
                    // This is only the mod's stay-down effect. The native defeat timer
                    // still controls when standing is possible once that effect is gone.
                    DownedRecovery[J].Until=Math::Min(DownedRecovery[J].Until,Now+5.0f);
                    break;
                }
            if (Held[1-I] == T || Release.Velocity.SizeSquared() < 35.0f*35.0f) continue;
            // Half effective mass for the hand impulse. Leave every Chaos body's real mass
            // and the gravitational acceleration alone once the player releases the NPC.
            float Scale=2.0f*(1.0f+0.005f*(HandStrength-100.0f));
            FVector Desired=Release.Velocity*Scale;
            FVector Planar=Release.Velocity; Planar.Z=0;
            float Speed=float(Planar.Size());
            if (Speed>=65.0f && Release.Velocity.Z>=-0.35f*Speed)
            {
                // Extend the measured stroke in its own direction; preserve downward slams.
                Desired+=Planar*(0.65f*Scale);
                Desired.Z+=Math::Min(0.30f*Speed,105.0f);
            }
            Desired=Desired.GetClampedToMaxSize(1500.0f);
            FVector Change = Desired - T.Mesh.GetPhysicsLinearVelocity(Driver);
            if (Release.Velocity.SizeSquared()>=130.0f*130.0f) WatchThrowImpact(T,Change,Now);
            T.Mesh.AddImpulseToAllBodiesBelow(Change, T.Mesh.GetBoneName(0), true, true);
            for (int J=0;J<LiveContacts.Num();J++)
            {
                if (LiveContacts[J].Target!=T || !LiveContacts[J].CarryRagdoll) continue;
                LiveContacts[J].ThrownFromCarry=true;
                LiveContacts[J].RestingCarrySince=-1;
                LiveContacts[J].LastTouch=Now;
                break;
            }
            if (Release.Velocity.SizeSquared()>=130.0f*130.0f) ObserveBodyFlight(T,Now);
            StrongBodyThrows += 1;
        }
        for (int I = FaceLaunches.Num()-1; I >= 0; I--)
        {
            auto Hit = FaceLaunches[I];
            auto T = Hit.Target;
            if (!Ready() || !IsValid(T) || T.GetWorld()!=GetWorld() || !IsValid(T.Mesh) ||
                !IsValid(T.CharacterState) || !CanOverpower(T) || Now-Hit.Time > 1.4f)
            { FaceLaunches.RemoveAt(I); continue; }
            if (T.IsDead() || T.IsInConversation() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic)) continue;
            if (T.IsDefeated() && !T.Mesh.IsSimulatingPhysics(n"pelvis") && OwnDownedPose(T,T.Mesh))
            {
                int Slot = BeginDowned(T,Now);
                if (Slot >= 0) EnableDownedTorso(T,Slot);
            }
            if (FlightDriver(T,Hit.PalmLaunchSpeed<=0)==n"None") continue;
            FVector Kick = Hit.Velocity * (0.85f + 0.006f * HandStrength);
            if (Hit.PalmLaunchSpeed<=0)
            {
                float Advantage=Math::Max(0.0f,Hero.CharacterState.GetStrengthAttribute(-1.0f)-T.CharacterState.GetStrengthAttribute(-1.0f));
                Kick*=0.50f + 0.90f*Advantage/(Advantage+40.0f);
            }
            if (Hit.PalmLaunchSpeed>0)
            {
                Kick=Hit.Velocity.GetSafeNormal()*Hit.PalmLaunchSpeed;
                PalmLaunches++;
            }
            Kick.Z = Math::Max(Kick.Z, 76.0f);
            T.Mesh.AddImpulseToAllBodiesBelow(Kick.GetClampedToMaxSize(900.0f), T.Mesh.GetBoneName(0), true, true);
            FaceLaunches.RemoveAt(I);
            if (Hit.PalmLaunchSpeed<=0) FaceLaunchCount += 1;
        }
    }

    UFUNCTION(BlueprintCallable)
    bool IsBodyGripActive(int Hand, AActor Target) const
    {
        return Hand >= 0 && Hand < Held.Num() && Ready() && Held[Hand] == Target &&
            GripModes[Hand] > 0 && GetGameTimeSinceCreation() - GripTime[Hand] < 0.15f;
    }

    bool PhysicalGripAnchor(int Hand,AGothicCharacter Target,FVector&out Anchor)
    {
        if (Hand<0 || Hand>=Held.Num() || Held[Hand]!=Target || GripModes[Hand]!=2 ||
            CarryAnchorBone[Hand]==n"None" || !IsValid(Target) || !IsValid(Target.Mesh)) return false;
        auto Mesh=Target.Mesh;
        FName Bone=CarryAnchorBone[Hand];
        if (Handle(Hand).GetGrabbedComponent()!=Mesh || !Mesh.IsSimulatingPhysics(Bone)) return false;
        auto Frame=Mesh.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        Anchor=Mesh.GetCenterOfMass(Bone)+(Frame.TransformPosition(CarryAnchorOffset[Hand])-Frame.TransformPosition(FVector::ZeroVector));
        return true;
    }

    UFUNCTION(BlueprintCallable)
    FVector GetVRGripPoint(int Hand,AActor Actor,FVector Fallback)
    {
        FVector Anchor;
        if (PhysicalGripAnchor(Hand,Cast<AGothicCharacter>(Actor),Anchor)) return Anchor;
        return Fallback;
    }

    UFUNCTION(BlueprintCallable)
    bool PhysicalGripInReach(int Hand,AActor Actor,FVector Goal)
    {
        FVector Anchor;
        return PhysicalGripAnchor(Hand,Cast<AGothicCharacter>(Actor),Anchor) && (Goal-Anchor).SizeSquared()<=100.0f*100.0f;
    }

    void ReleaseHand(int I)
    {
        CarryAnchorBone[I]=n"None";
        CarryLoadKg[I]=0;
        CarryTurn[I]=false;
        if (CarrySupport[I] || CarryLiftAssist[I])
        {
            CarrySupport[I]=false;
            CarryLiftAssist[I]=false;
            Handle(I).SetLinearStiffness(2400.0f);
            Handle(I).SetLinearDamping(180.0f);
        }
        if (GripModes[I] == 2) Handle(I).ReleaseComponent();
        Held[I] = nullptr;
        GripModes[I] = 0;
    }

    void ClearBodyMotion(int I)
    {
        for (int Hand = 0; Hand < Held.Num(); Hand++)
        {
            if (GripModes[Hand] == 1 && Held[Hand] == BodyMotions[I].Target) ReleaseHand(Hand);
        }
        if (IsValid(BodyMotions[I].Movement)) RemoveTickPrerequisiteComponent(BodyMotions[I].Movement);
        FGothicVRBodyMotion Empty;
        BodyMotions[I] = Empty;
    }

    UPROPERTY() int BodyRootMotionSkips = 0;
    UPROPERTY() int BodyUnsafeSteps = 0;
    UPROPERTY() int BodyFloorRecoveries = 0;
    UPROPERTY() int BodyGetupWatches = 0;
    UPROPERTY() int BodyGetupMoves = 0;
    UPROPERTY() FString LastBodyGetup = "idle";
    UPROPERTY() FString LastBodyGetupTarget;
    UPROPERTY() FVector LastBodyGetupAnchor;
    UPROPERTY() FVector LastBodyGetupRoot;
    UPROPERTY() FVector LastBodyGetupHip;
    UPROPERTY() TArray<FGothicVRGetupWatch> GetupWatches;

    bool CapsuleFloor(AGothicCharacter T, UGothicMovementComponent M, FVector At, float&out Gap)
    {
        Gap = -1000.0f;
        auto Cap = T.CapsuleComponent;
        if (!IsValid(Cap) || M.UpdatedComponent!=Cap || T.RootComponent!=Cap ||
            (int(Cap.GetCollisionEnabled())!=1 && int(Cap.GetCollisionEnabled())!=3) ||
            Cap.GetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic)!=ECollisionResponse::ECR_Block) return false;
        FFindFloorResult Floor;
        M.FindFloor(At,Floor);
        Gap = Floor.bLineTrace ? Floor.LineDist : Floor.FloorDist;
        return Floor.bBlockingHit && Floor.bWalkableFloor && !Floor.HitResult.bStartPenetrating && Gap>=-1.0f && Gap<=8.0f;
    }

    // NavWalking NPCs can overlap the static world with their navigation capsule.
    // This observation only permits Gothic's ragdoll event at the current spot.
    // Capsule moves and get-up placement still require their own blocking sweeps.
    bool NavFloorForStrongRagdoll(AGothicCharacter T, UGothicMovementComponent M, float&out Gap, FVector Offset=FVector::ZeroVector)
    {
        Gap=-1000.0f;
        auto C=T.CapsuleComponent;
        if (!IsValid(M) || !IsValid(C) || M.MovementMode!=EMovementMode::MOVE_NavWalking ||
            M.UpdatedComponent!=C || T.RootComponent!=C || !M.IsMovingOnGround()) return false;
        FVector Foot=C.GetWorldLocation()+Offset-FVector(0,0,C.GetScaledCapsuleHalfHeight());
        float Radius=C.GetScaledCapsuleRadius();
        TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::WorldStatic);
        TArray<AActor> Ignore; Ignore.Add(T); Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Foot+FVector(0,0,12),Foot-FVector(0,0,12+Radius),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto Ground=Hit.Component;
            if (!IsValid(Ground) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.7f ||
                int(Ground.GetCollisionEnabled())!=3 ||
                Ground.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)!=ECollisionResponse::ECR_Block) continue;
            float Separation=float(Foot.Z-Hit.ImpactPoint.Z-Radius*(1.0f/Hit.ImpactNormal.Z-1.0f));
            if (Separation < -1.0f || Separation > 8.0f) continue;
            Gap=Separation;
            return true;
        }
        return false;
    }

    bool CapsulePathClear(AGothicCharacter T,FVector Start,FVector End,bool IncludePawns=false)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        if (IncludePawns) Types.Add(EObjectTypeQuery::Pawn);
        TArray<AActor> Ignore; Ignore.Add(T);
        auto Cap=T.CapsuleComponent;
        TArray<FHitResult> Hits;
        // Clearance for ground skin and uneven floors. The actual move still sweeps the full capsule.
        System::CapsuleTraceMultiForObjects(Start,End,Cap.GetScaledCapsuleRadius(),
            Math::Max(float(Cap.GetScaledCapsuleRadius()),float(Cap.GetScaledCapsuleHalfHeight())-1.0f),
            Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (IsValid(C) && Cap.GetCollisionResponseToChannel(C.GetCollisionObjectType())==ECollisionResponse::ECR_Block &&
                C.GetCollisionResponseToChannel(Cap.GetCollisionObjectType())==ECollisionResponse::ECR_Block) return false;
        }
        return true;
    }

    bool SupportedBodyStep(AGothicCharacter T,UGothicMovementComponent M,FVector& Step,bool Palm=false)
    {
        FVector Start=T.GetActorLocation();
        float A,B;
        if (!CapsuleFloor(T,M,Start,A) || !CapsuleFloor(T,M,Start+Step,B) || Math::Abs(A-B)>4.0f)
        { BodyUnsafeSteps+=1; return false; }
        Step.Z += A-B;
        if (!(Palm ? PalmPathClear(T,Start,Start+Step) : CapsulePathClear(T,Start,Start+Step)))
        { BodyUnsafeSteps+=1; return false; }
        return true;
    }

    bool HipFloorCenter(AGothicCharacter T,FVector Hip,FVector&out Center,bool ForSimulation=false)
    {
        TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(UCollisionProfile::ConvertToObjectType(ECollisionChannel::ECC_PhysicsBody));
        TArray<AActor> Ignore; Ignore.Add(T); Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Hip+FVector(0,0,10),Hip-FVector(0,0,95),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        float Best=-1000000000.0f;
        for (auto Hit : Hits)
        {
            auto Ground=Hit.Component;
            if (!IsValid(Ground) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<(ForSimulation?0.2f:0.65f) ||
                (int(Ground.GetCollisionEnabled())!=2 && int(Ground.GetCollisionEnabled())!=3) ||
                Hit.ImpactPoint.Z>Hip.Z+1.0f ||
                (!ForSimulation && Ground.GetCollisionResponseToChannel(T.CapsuleComponent.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) ||
                Ground.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                T.Mesh.GetCollisionResponseToChannel(Ground.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                Hit.ImpactPoint.Z<=Best) continue;
            Best=Hit.ImpactPoint.Z;
            float Radius=T.CapsuleComponent.GetScaledCapsuleRadius();
            Center=Hit.ImpactPoint+FVector(0,0,T.CapsuleComponent.GetScaledCapsuleHalfHeight()+Radius*(1.0f/Hit.ImpactNormal.Z-1.0f)+2.0f);
        }
        return Best>-1000000000.0f;
    }

    UPROPERTY() int BodyGetupAlignments = 0;
    UPROPERTY() int DownedSupportMisses = 0;
    UPROPERTY() int DownedPlaneCorrections = 0;
    UPROPERTY() int DownedGripRemaps = 0;
    UPROPERTY() int DownedRestReleases = 0;
    UPROPERTY() float LastGetupFootGap = -1.0f;
    UPROPERTY() float LastGetupMeshOffset = -1.0f;

    void RegisterBodyGetup(FGothicVRDownedBody P,bool CarryAttachmentOnly=false)
    {
        if (!Ready() || !IsValid(P.Target.CapsuleComponent) || P.Target.IsDead()) return;
        int Slot=-1;
        for (int J=0; J<GetupWatches.Num(); J++)
            if (GetupWatches[J].Target==P.Target && GetupWatches[J].Mesh==P.Mesh) { Slot=J; break; }
        if (Slot<0)
        {
            if (GetupWatches.Num()>=12) return;
            FGothicVRGetupWatch W;
            W.CarryAttachmentOnly=CarryAttachmentOnly;
            W.Target=P.Target; W.Mesh=P.Mesh;
            W.Anchor=P.Target.CapsuleComponent.GetWorldLocation();
            W.HalfHeight=P.Target.CapsuleComponent.GetScaledCapsuleHalfHeight();
            Slot=GetupWatches.Num(); GetupWatches.Add(W); BodyGetupWatches+=1;
            LastBodyGetup="downed_contact"; LastBodyGetupTarget=P.Target.GetPathName();
        }
        if (!CarryAttachmentOnly) GetupWatches[Slot].CarryAttachmentOnly=false;
        if (P.HasSafeCapsule)
        {
            GetupWatches[Slot].Anchor=P.SafeCapsule; GetupWatches[Slot].HalfHeight=P.AnchorHalfHeight;
            GetupWatches[Slot].Entry=P.EntryCapsule; GetupWatches[Slot].EntryHalfHeight=P.EntryHalfHeight;
        }
    }

    void AlignStandingBody(AGothicCharacter T,UGothicMovementComponent M,int Slot)
    {
        auto Mesh=T.Mesh; auto Cap=T.CapsuleComponent;
        bool Falling=M.MovementMode==EMovementMode::MOVE_Falling;
        if ((!M.IsMovingOnGround() && !Falling) || (T.IsPlayingRootMotion() && (Falling || M.Velocity.SizeSquared()>9.0f)) || T.IsSitting() ||
            T.CharacterState.IsDoingAnyInteraction() || Mesh.GetAttachParent()!=Cap)
        { GetupWatches[Slot].HoverStart=-1.0f; return; }
        auto Clip=T.GetCurrentMontage();
        if (IsValid(Clip) && (Clip.GetName().ToString().Contains("GetUp") || Clip.GetName().ToString().Contains("Defeated")))
        { GetupWatches[Slot].HoverStart=-1.0f; return; }
        FVector Center=Cap.GetWorldLocation();
        if (Falling)
        {
            if (GetupWatches[Slot].HoverSettled || !M.IsComponentTickEnabled() || T.IsJumpProvidingForce() ||
                T.IsSwimming() || T.IsDiving() || T.IsClimbingLadderOrWall() || M.Velocity.SizeSquared()>4.0f)
            { GetupWatches[Slot].HoverStart=-1.0f; return; }
            float Now=GetGameTimeSinceCreation();
            if (GetupWatches[Slot].HoverStart<0.0f || (Center-GetupWatches[Slot].HoverOrigin).SizeSquared()>1.0f)
            { GetupWatches[Slot].HoverStart=Now; GetupWatches[Slot].HoverOrigin=Center; return; }
            if (Now-GetupWatches[Slot].HoverStart<0.75f) return;
        }
        else GetupWatches[Slot].HoverStart=-1.0f;
        GetupWatches[Slot].StandingSamples+=1;
        if (GetupWatches[Slot].StandingSamples<2) return;
        float Half=Cap.GetScaledCapsuleHalfHeight();
        TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<AActor> Ignore; Ignore.Add(T); Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Center,Center-FVector(0,0,Half+110.0f),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto Ground=Hit.Component;
            if (!IsValid(Ground) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.65f ||
                Ground.GetCollisionResponseToChannel(Cap.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                Cap.GetCollisionResponseToChannel(Ground.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            float WantZ=Hit.ImpactPoint.Z+Half+Cap.GetScaledCapsuleRadius()*(1.0f/Hit.ImpactNormal.Z-1.0f)+2.0f;
            float Gap=float(Center.Z-WantZ);
            LastGetupFootGap=Gap;
            if (Falling)
            {
                if (Gap<6.0f || Gap>80.0f || !CapsulePathClear(T,Center,Center-FVector(0,0,Gap-0.1f))) return;
                FHitResult Stop;
                GetupWatches[Slot].HoverSettled=true;
                M.MoveUpdatedComponent(FVector(0,0,-Gap),T.GetActorRotation(),Stop,true,false);
                M.bForceNextFloorCheck=true;
                LastBodyGetup=Stop.bStartPenetrating?"hover_step_blocked":"hover_step_swept";
                return;
            }
            FRotator Upright=T.GetActorRotation();
            bool Tilt=Math::Abs(Upright.Pitch)>1.5f || Math::Abs(Upright.Roll)>1.5f;
            Upright.Pitch=0.0f; Upright.Roll=0.0f;
            if (Gap< -4.0f || Gap>105.0f) return;
            FVector Desired=Gap>3.0f?Center-FVector(0,0,Gap):Center;
            if (Tilt || Gap>3.0f)
            {
                if (!CapsulePathClear(T,Center,Desired+FVector(0,0,0.1f))) return;
                FHitResult Stop;
                M.MoveUpdatedComponent(Desired-Center,Upright,Stop,true,false);
                if (Stop.bStartPenetrating) return;
                M.bForceNextFloorCheck=true;
            }
            FVector Base=T.GetBaseTranslationOffset();
            FRotator Rotation=T.GetBaseRotationOffset();
            LastGetupMeshOffset=float((Mesh.RelativeLocation-Base).Size());
            // Only the component's standing attachment offsets; keep animated
            // bones, authored mesh yaw and the character's facing direction.
            if (LastGetupMeshOffset<=180.0f && LastGetupMeshOffset>3.0f) Mesh.SetRelativeLocation(Base);
            bool MeshTilt=!Mesh.RelativeRotation.Equals(Rotation,1.0f);
            if (MeshTilt) Mesh.SetRelativeRotation(Rotation);
            FRotator Actual=T.GetActorRotation();
            GetupWatches[Slot].Aligned=Math::Abs(Actual.Pitch)<=1.5f && Math::Abs(Actual.Roll)<=1.5f &&
                Mesh.RelativeRotation.Equals(Rotation,1.0f) && (Mesh.RelativeLocation-Base).SizeSquared()<=9.0f;
            if (Tilt || MeshTilt || Gap>3.0f || LastGetupMeshOffset>3.0f) BodyGetupAlignments+=1;
            LastBodyGetup="standing_attachment_checked";
            return;
        }
    }

    void ClearExitLift(int I)
    {
        auto W=GetupWatches[I];
        if (W.ExitLift>0 && IsValid(W.Target) && IsValid(W.Mesh) && W.Target.Mesh==W.Mesh &&
            !W.Mesh.IsAnySimulatingPhysics() && W.Mesh.GetAttachParent()==W.Target.CapsuleComponent &&
            (W.Mesh.RelativeLocation-W.ExitWritten).SizeSquared()<0.01f)
            W.Mesh.SetRelativeLocation(W.Target.GetBaseTranslationOffset());
        GetupWatches[I].ExitLift=0;
    }

    UPROPERTY() float PeakExitLift=0;
    bool ObserveExitMesh(USkeletalMeshComponent Mesh)
    {
        for (int I=0;I<GetupWatches.Num();I++)
        {
            auto W=GetupWatches[I];
            if (W.Mesh!=Mesh || !W.WatchOwnedExit) continue;
            auto T=W.Target;
            if (!Ready() || !IsValid(T) || T.IsActorBeingDestroyed() || T.Mesh!=Mesh ||
                !IsValid(T.CharacterState) || !IsValid(T.CapsuleComponent) || T.IsDead() ||
                T.IsInConversation() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic)) return false;
            WatchExitSurface(I,GetGameTimeSinceCreation());return true;
        }
        return false;
    }
    float ExitSlopeSpan(FGothicVRDownedBody P,FVector Hip,FHitResult&out Support)
    {
        if (!P.OwnPelvis || !P.Mesh.IsSimulatingPhysics(n"pelvis") ||
            !RestingFootFloor(P.Target,Hip,nullptr,Support) || Support.ImpactNormal.Z>0.996f) return 0;
        float Low=float(Support.ImpactPoint.Z),High=Low;
        TArray<FName> Parts;Parts.Add(n"head");Parts.Add(n"foot_l");Parts.Add(n"foot_r");
        for (FName Bone : Parts)
        {
            if (!P.Mesh.IsSimulatingPhysics(Bone)) continue;
            FVector Point=P.Mesh.GetCenterOfMass(Bone);
            FHitResult Floor;
            if ((Point-Hip).SizeSquared()>170*170 || !RestingFootFloor(P.Target,Point,Support.Component,Floor) ||
                Floor.ImpactNormal.DotProduct(Support.ImpactNormal)<0.97f ||
                Math::Abs((Floor.ImpactPoint-Support.ImpactPoint).DotProduct(Support.ImpactNormal))>3) continue;
            Low=Math::Min(Low,float(Floor.ImpactPoint.Z));High=Math::Max(High,float(Floor.ImpactPoint.Z));
        }
        return Math::Min(12.0f,High-Low);
    }
    void WatchExitSurface(int I,float Now)
    {
        auto W=GetupWatches[I];auto T=W.Target;auto Mesh=W.Mesh;
        if (!W.WatchOwnedExit || Now<W.ExitCheckAt) return;
        GetupWatches[I].ExitCheckAt=Now+0.01f;
        auto Clip=T.GetCurrentMontage();
        FString Label="";
        if (IsValid(Clip)) Label=Clip.GetName().ToString();
        bool Out=Label.Contains("_GetUp_") || (Label.Contains("_Defeated_") && Label.Contains("_Out_"));
        if (!Out && !W.SawOwnedExit && W.ExitLift>0 && Now<W.SeedUntil &&
            !Mesh.IsAnySimulatingPhysics() && Mesh.GetAttachParent()==T.CapsuleComponent &&
            !T.HasGameplayTag(GameplayTag::State_Ragdoll)) return;
        if (!Out || Mesh.IsAnySimulatingPhysics() || Mesh.GetAttachParent()!=T.CapsuleComponent ||
            T.HasGameplayTag(GameplayTag::State_Ragdoll))
        {
            ClearExitLift(I);
            if (W.SawOwnedExit) GetupWatches[I].WatchOwnedExit=false;
            return;
        }
        GetupWatches[I].SawOwnedExit=true;
        FVector Base=T.GetBaseTranslationOffset();
        FVector Expected=W.ExitLift>0 ? W.ExitWritten : Base;
        if ((Mesh.RelativeLocation-Expected).SizeSquared()>0.01f) {ClearExitLift(I);return;}
        auto Cap=T.CapsuleComponent;
        if (Cap.GetUpVector().Z<0.995f) {ClearExitLift(I);return;}
        TArray<FName> Bones;
        Bones.Add(n"pelvis");Bones.Add(n"head");Bones.Add(n"foot_l");Bones.Add(n"foot_r");Bones.Add(n"ball_l");Bones.Add(n"ball_r");
        TArray<EObjectTypeQuery> Types; Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<AActor> Ignore;Ignore.Add(T);Ignore.Add(Hero);
        FVector CapsuleBase=Cap.GetWorldLocation()-FVector(0,0,Cap.GetScaledCapsuleHalfHeight());
        float MaxCorrection=float(Cap.GetScaledCapsuleHalfHeight()*0.65f);
        float Needed=0;
        for (FName Bone : Bones)
        {
            if (Mesh.GetBoneIndex(Bone)<0) continue;
            FVector Point=Mesh.GetSocketLocation(Bone);
            TArray<FHitResult> Hits;
            System::LineTraceMultiForObjects(Point+FVector(0,0,MaxCorrection+3),Point-FVector(0,0,35),Types,true,Ignore,EDrawDebugTrace::None,Hits,true);
            for (auto Hit : Hits)
            {
                auto C=Hit.Component;
                if (!IsValid(C) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.7f ||
                    IsValid(Cast<AVolume>(C.GetOwner())) ||
                    (int(C.GetCollisionEnabled())!=2 && int(C.GetCollisionEnabled())!=3) ||
                    C.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)!=ECollisionResponse::ECR_Block ||
                    Math::Abs(Hit.ImpactPoint.Z-CapsuleBase.Z)>Cap.GetScaledCapsuleRadius()+8) continue;
                float Gap=float(Point.Z-Hit.ImpactPoint.Z);
                Needed=Math::Max(Needed,W.ExitLift-Gap);
                break;
            }
        }
        // A fast rise in the stock montage can recover as much height as the
        // preceding frame lost. Do not retain that already recovered height.
        float Remaining=Now<W.SeedUntil && !W.SawOwnedExit ? W.ExitLift : 0.0f;
        float Lift=Math::Clamp(Math::Max(Needed,Remaining),0.0f,MaxCorrection);
        if (Lift<0.1f) Lift=0;
        if (Math::Abs(Lift-W.ExitLift)<0.02f) return;
        FVector Relative=Base+FVector(0,0,Lift);
        Mesh.SetRelativeLocation(Relative);
        GetupWatches[I].ExitWritten=Relative;GetupWatches[I].ExitLift=Lift;
        PeakExitLift=Math::Max(PeakExitLift,Lift);
    }

    void GetupWatchTick()
    {
        float Now=GetGameTimeSinceCreation();
        for (int I=GetupWatches.Num()-1; I>=0; I--)
        {
            auto W=GetupWatches[I];
            auto T=W.Target;
            if (!Ready() || !IsValid(T) || T.IsActorBeingDestroyed() || T.GetWorld()!=GetWorld() || !IsValid(T.CharacterState) ||
                !IsValid(W.Mesh) || T.Mesh!=W.Mesh || !IsValid(T.CapsuleComponent) ||
                (T.GetActorLocation()-Hero.GetActorLocation()).SizeSquared()>3000.0f*3000.0f || T.IsDead() ||
                T.HasGameplayTag(GameplayTag::State_PartOfCinematic) || T.HasGameplayTag(GameplayTag::Ability_Action_Teleport_Scripted) ||
                T.IsInConversation() ||
                (W.Until>0.0f && Now>W.Until))
            { ClearExitLift(I); GetupWatches.RemoveAt(I); continue; }
            if (!W.CarryAttachmentOnly && !IsValid(W.ExitFollower)) WatchExitSurface(I,Now);
            if (Now<W.NextCheck) continue;
            GetupWatches[I].NextCheck=Now+0.12f;
            LastBodyGetupTarget=T.GetPathName();
            LastBodyGetupRoot=T.CapsuleComponent.GetWorldLocation();
            LastBodyGetupAnchor=W.Anchor;
            LastBodyGetupHip=W.Mesh.GetBoneIndex(n"pelvis")>=0?W.Mesh.GetSocketLocation(n"pelvis"):W.Mesh.GetWorldLocation();
            if (T.IsDefeated() || T.HasGameplayTag(GameplayTag::State_Ragdoll) || W.Mesh.IsSimulatingPhysics(n"pelvis"))
            {
                LastBodyGetup=T.IsDefeated()?"waiting_defeat_exit":"waiting_stock_physics";
                GetupWatches[I].Until=0.0f; GetupWatches[I].StandingSamples=0;
                GetupWatches[I].HoverStart=-1.0f; GetupWatches[I].HoverSettled=false;
                GetupWatches[I].Aligned=false; GetupWatches[I].Placed=false; continue;
            }
            if (W.Until<=0.0f) GetupWatches[I].Until=Now+5.0f;
            auto M=T.GetGothicMovementComponent();
            if (!IsValid(M) || W.Mesh.IsSimulatingPhysics(n"pelvis") || T.HasGameplayTag(GameplayTag::State_Ragdoll) ||
                M.UpdatedComponent!=T.CapsuleComponent || T.RootComponent!=T.CapsuleComponent) continue;
            if (W.CarryAttachmentOnly)
            {
                // Native defeat can finish on the navigation floor with the capsule upright and
                // the visual mesh still in the thrown pose. Only restore its own standing attachment.
                float Gap;
                if (W.Mesh.IsAnySimulatingPhysics() || W.Mesh.GetAttachParent()!=T.CapsuleComponent ||
                    T.IsSitting() || T.IsSwimming() || T.IsDiving() || T.IsClimbingLadderOrWall() || T.IsJumpProvidingForce() ||
                    T.CharacterState.IsDoingAnyInteraction() || IsValid(T.GetCurrentMontage()) ||
                    (!CapsuleFloor(T,M,T.GetActorLocation(),Gap) && !NavFloorForStrongRagdoll(T,M,Gap))) continue;
                if (!W.Mesh.RelativeRotation.Equals(T.GetBaseRotationOffset(),1.0f) ||
                    (W.Mesh.RelativeLocation-T.GetBaseTranslationOffset()).SizeSquared()>9.0f)
                {
                    W.Mesh.SetRelativeLocation(T.GetBaseTranslationOffset());
                    W.Mesh.SetRelativeRotation(T.GetBaseRotationOffset());
                    BodyGetupAlignments++;LastBodyGetup="restored_live_carry_attachment";
                }
                continue;
            }
            FVector At=T.CapsuleComponent.GetWorldLocation();
            FVector Anchor=W.Anchor+FVector(0,0,T.CapsuleComponent.GetScaledCapsuleHalfHeight()-W.HalfHeight);
            LastBodyGetupRoot=At; LastBodyGetupAnchor=Anchor; LastBodyGetupHip=W.Mesh.GetSocketLocation(n"pelvis");
            if (!W.Aligned) AlignStandingBody(T,M,I);
            if (M.MovementMode==EMovementMode::MOVE_Falling) continue;
            if (GetupWatches[I].Aligned) { GetupWatches[I].Placed=true; continue; }
            float Gap;
            if (W.Placed && CapsuleFloor(T,M,At,Gap)) continue;
            if (!W.Placed && W.EntryHalfHeight>0.0f && !CapsuleFloor(T,M,At,Gap))
            {
                // A long sideways drag can leave the native capsule buried
                // under its entry point, too far from the proposed get-up foot.
                FVector Entry=W.Entry+FVector(0,0,T.CapsuleComponent.GetScaledCapsuleHalfHeight()-W.EntryHalfHeight);
                RestoreBuriedCapsule(T,Entry,true);
                At=T.CapsuleComponent.GetWorldLocation();
            }
            if (!CapsuleFloor(T,M,Anchor,Gap)) { LastBodyGetup="waiting_floor"; continue; }
            if (!CapsulePathClear(T,Anchor,Anchor+FVector(0,0,0.1f),true)) { LastBodyGetup="anchor_occupied"; continue; }
            int Before=BodyFloorRecoveries;
            RestoreBuriedCapsule(T,Anchor,true);
            if (BodyFloorRecoveries!=Before)
            { GetupWatches[I].Placed=true; LastBodyGetup="recovered_after_settle"; continue; }
            if (W.Placed || !CapsuleFloor(T,M,At,Gap)) continue;
            FVector Delta=Anchor-At;
            if (Delta.SizeSquared()<9.0f) { GetupWatches[I].Placed=true; LastBodyGetup="supported"; continue; }
            if (Delta.SizeSquared()>220.0f*220.0f || Math::Abs(Delta.Z)>24.0f || !CapsulePathClear(T,At,Anchor))
            { LastBodyGetup="path_blocked"; continue; }
            FHitResult Hit;
            GetupWatches[I].Placed=true;
            M.MoveUpdatedComponent(Delta,T.GetActorRotation(),Hit,true,false);
            M.bForceNextFloorCheck=true;
            BodyGetupMoves+=1; LastBodyGetup=Hit.bBlockingHit?"settle_blocked":"settled";
        }
    }

    void RestoreBuriedCapsule(AGothicCharacter T,FVector Anchor,bool Settling=false)
    {
        auto M=T.GetGothicMovementComponent();
        if (!IsValid(M) || !IsValid(T.CapsuleComponent) || T.IsDead() || T.IsInConversation() ||
            T.HasGameplayTag(GameplayTag::State_PartOfCinematic) || T.HasGameplayTag(GameplayTag::Ability_Action_Teleport_Scripted)) return;
        FVector Now=T.GetActorLocation();
        FVector Delta=Anchor-Now;
        float OldGap,CurrentGap;
        float MinDrop=Settling?22.0f:float(T.CapsuleComponent.GetScaledCapsuleHalfHeight());
        if (Delta.Z < MinDrop || Delta.Z>350.0f ||
            Delta.X*Delta.X+Delta.Y*Delta.Y>55.0f*55.0f || CapsuleFloor(T,M,Now,CurrentGap) ||
            !CapsuleFloor(T,M,Anchor,OldGap) || !CapsulePathClear(T,Anchor,Anchor+FVector(0,0,0.1f),true)) return;
        FHitResult Result;
        if (!T.SetActorLocation(Anchor,false,Result,true)) return;
        M.bForceNextFloorCheck = true;
        BodyFloorRecoveries+=1;
    }

    bool CanDisplaceBody(AGothicCharacter Target, UGothicMovementComponent Movement,bool ForRagdoll=false)
    {
        if (Target.HasGameplayTag(GameplayTag::State_Ragdoll))
        { BodyEligibility = "native_ragdoll"; return false; }
        BodyMovementMode = int(Movement.MovementMode);
        BodyCustomMode = int(Movement.CustomMovementMode);
        BodyFloorDistance = -1.0f;
        BodyPose = "";
        if (Movement.UpdatedComponent != Target.RootComponent)
        {
            BodyEligibility = "different_updated_component"; return false;
        }
        if (!ForRagdoll && Target.IsPlayingRootMotion())
        { BodyRootMotionSkips+=1; BodyEligibility="native_root_motion"; return false; }
        if (Movement.IsMovingOnGround())
        {
            if (!CapsuleFloor(Target,Movement,Target.GetActorLocation(),BodyFloorDistance))
            { BodyEligibility="ground_capsule_unsupported"; return false; }
            BodyEligibility = "ground_movement"; return true;
        }
        if (Movement.MovementMode != EMovementMode::MOVE_Custom)
        {
            BodyEligibility = "not_ground_or_custom"; return false;
        }
        // Some standing Gothic NPCs use MOVE_Custom. Preserve that mode; never
        // force Walking or cancel their animation just to apply the hand offset.
        if (!Target.IsHuman() || Target.IsSitting() || Target.IsClimbingLadderOrWall() ||
            Target.IsSwimming() || Target.IsDiving() ||
            Target.HasGameplayTag(GameplayTag::State_PartOfCinematic) ||
            Target.HasGameplayTag(GameplayTag::State_Ragdoll) ||
            Target.HasGameplayTag(GameplayTag::Ability_Action_Teleport_Scripted))
        {
            BodyEligibility = "custom_active_action"; return false;
        }
        if (Target.CharacterState.IsDoingAnyInteraction())
        {
            // Guarding is itself an interaction in Gothic. The stock guard tasks
            // use these standing idle montages, without furniture or an attached prop.
            auto Montage = Target.GetCurrentMontage();
            if (IsValid(Montage)) BodyPose = Montage.GetPathName();
            bool StandingIdle = BodyPose.StartsWith("/Game/AnimLibrary/Humanoid/Man/Living/Idle/") ||
                BodyPose.StartsWith("/Game/AnimLibrary/Humanoid/Man/Living/Guard/") ||
                Target.HasGameplayTag(GameplayTag::Action_Ambient_GuardPassage) ||
                Target.HasGameplayTag(GameplayTag::Action_Ambient_ThorusGuardPassage) ||
                Target.HasGameplayTag(GameplayTag::Action_Ambient_GuardWatch);
            if (!StandingIdle) { BodyEligibility = "custom_object_interaction"; return false; }
        }
        FFindFloorResult Floor;
        Movement.FindFloor(Target.GetActorLocation(), Floor);
        BodyFloorDistance = Floor.bLineTrace ? Floor.LineDist : Floor.FloorDist;
        if (!Floor.bBlockingHit || !Floor.bWalkableFloor || BodyFloorDistance < -1.0f || BodyFloorDistance > 8.0f)
        {
            BodyEligibility = "custom_no_ground_support"; return false;
        }
        if (!IsValid(Target.Mesh) || Target.Mesh.GetBoneIndex(n"head") < 0 || Target.Mesh.GetBoneIndex(n"pelvis") < 0)
        {
            BodyEligibility = "custom_unknown_pose"; return false;
        }
        float GroundZ = Floor.HitResult.ImpactPoint.Z;
        if (Target.Mesh.GetSocketLocation(n"head").Z - GroundZ < 110.0f ||
            Target.Mesh.GetSocketLocation(n"pelvis").Z - GroundZ < 45.0f)
        {
            BodyEligibility = "custom_low_pose"; return false;
        }
        BodyEligibility = "custom_standing_supported";
        return true;
    }

    bool QueueBodyMotion(AGothicCharacter Target, UGothicMovementComponent Movement, FGothicVRBodyInput Input, float Pressure)
    {
        BodyMovementMode = int(Movement.MovementMode);
        BodyMovementTick = Movement.IsComponentTickEnabled();
        BodyRootMotion = Target.IsPlayingRootMotion();
        if (!CanDisplaceBody(Target, Movement))
        {
            BodyStatus = "unsupported_movement_mode"; BodyRejected += 1; return false;
        }
        int Slot = -1;
        for (int J = 0; J < BodyMotions.Num(); J++)
        {
            if (BodyMotions[J].Target == Target) { Slot = J; break; }
        }
        if (Slot < 0)
        {
            for (int J = 0; J < BodyMotions.Num(); J++)
            {
                if (!IsValid(BodyMotions[J].Target)) { Slot = J; break; }
            }
            if (Slot < 0) { BodyStatus = "movement_slots_full"; return false; }
            ClearBodyMotion(Slot);
            BodyMotions[Slot].Target = Target;
            BodyMotions[Slot].Movement = Movement;
            BodyMotions[Slot].PreviousPosition = Target.GetActorLocation();
            // Apply our swept offset after the character's ordinary movement tick.
            AddTickPrerequisiteComponent(Movement);
        }
        FVector Desired;
        if (Input.Grip)
        {
            FVector Error = Input.Goal - Input.Point;
            Error.Z = 0.0f;
            float Length = Error.Size();
            if (Length > 7.0f) Desired = Error.GetSafeNormal() * Math::Min(46.0f, (Length - 7.0f) * 2.2f);
        }
        else
        {
            float Approach = Math::Max(0.0f, -Input.Velocity.GetClampedToMaxSize(160.0f).DotProduct(Input.Normal));
            Desired = -Input.Normal * Math::Min(26.0f, Math::Max(0.0f, Approach - 40.0f) * 0.16f + Math::Max(0.0f, Pressure - 4.0f) * 1.3f);
            Desired.Z = 0.0f;
        }
        BodyMotions[Slot].RequestedSpeed += Desired * StrengthScale;
        BodyMotions[Slot].Inputs += 1;
        BodyMotions[Slot].LastInput = GetGameTimeSinceCreation();
        return true;
    }

    void BodyMotionTick(float Delta)
    {
        float Now = GetGameTimeSinceCreation();
        for (int I = 0; I < BodyMotions.Num(); I++)
        {
            auto Motion = BodyMotions[I]; // do not retain array references across movement callbacks
            auto Target = Motion.Target;
            auto Movement = Motion.Movement;
            if (!IsValid(Target)) { ClearBodyMotion(I); continue; }
            if (!Ready() || !IsValid(Target.CharacterState) || Target.IsDead() || Target.IsDefeated() ||
                !IsValid(Movement) || Target.GetWorld() != GetWorld() || Now - Motion.LastInput > 0.12f ||
                !CanDisplaceBody(Target, Movement))
            {
                ClearBodyMotion(I); continue;
            }
            // Two hands on the same NPC feed one motor, not two independent moves.
            FVector Desired = Motion.Inputs > 0 ? Motion.RequestedSpeed / float(Motion.Inputs) : FVector::ZeroVector;
            float MassRatio = Math::Clamp(80.0f / Math::Max(40.0f, Movement.Mass), 0.25f, 1.5f);
            Desired *= Math::Sqrt(MassRatio);
            float Blend = 1.0f - Math::Exp(-16.0f * Delta);
            FVector Change = ((Desired - Motion.Speed) * Blend).GetClampedToMaxSize(850.0f * MassRatio * Delta);
            Motion.Speed = (Motion.Speed + Change).GetClampedToMaxSize(120.0f);
            Motion.Speed.Z = 0.0f;
            FVector Step = Motion.Speed * Delta;
            if (Movement.MovementMode == EMovementMode::MOVE_Custom && Step.Size() > 0.001f)
            {
                // Custom mode may have no native floor-following. Validate the
                // destination before each move and follow only small ground slopes.
                FFindFloorResult DestinationFloor;
                Movement.FindFloor(Target.GetActorLocation() + Step, DestinationFloor);
                float Distance = DestinationFloor.bLineTrace ? DestinationFloor.LineDist : DestinationFloor.FloorDist;
                float Rise = BodyFloorDistance - Distance;
                if (!DestinationFloor.bBlockingHit || !DestinationFloor.bWalkableFloor ||
                    Distance < -1.0f || Distance > 8.0f || Math::Abs(Rise) > 4.0f)
                {
                    Step = FVector::ZeroVector; Motion.Speed = FVector::ZeroVector;
                    BodyEligibility = "custom_destination_unsupported"; BodyBlockedFrames += 1;
                }
                else Step.Z = Rise;
            }
            BodyTarget = Target.GetPathName();
            BodyBone = n"None";
            BodyRootMotion = Target.IsPlayingRootMotion();
            BodyMovementTick = Movement.IsComponentTickEnabled();
            BodyMovementMode = int(Movement.MovementMode);
            BodyRequestedStep = Step;
            BodyBlocker = "";
            FVector Before = Target.GetActorLocation();
            BodyBetweenTicks = Before - Motion.PreviousPosition;
            FHitResult Hit;
            if (Step.Size() > 0.001f && SupportedBodyStep(Target,Movement,Step))
            {
                Movement.MoveUpdatedComponent(Step, Target.GetActorRotation(), Hit, true, false);
                if (!IsValid(Target) || !IsValid(Movement)) { ClearBodyMotion(I); continue; }
                if (Hit.bBlockingHit)
                {
                    BodyBlockedFrames += 1;
                    auto Blocker = Hit.GetActor();
                    if (IsValid(Blocker)) BodyBlocker = Blocker.GetPathName();
                    FVector Normal = Hit.Normal.GetSafeNormal();
                    FVector Remaining = Step * (1.0f - Math::Clamp(Hit.Time, 0.0f, 1.0f));
                    FVector Slide = Remaining - Normal * Math::Min(0.0f, Remaining.DotProduct(Normal));
                    Slide.Z = 0.0f;
                    if (!Hit.bStartPenetrating && Slide.Size() > 0.001f && !Target.IsDead() && Movement.MovementMode != EMovementMode::MOVE_Custom && SupportedBodyStep(Target,Movement,Slide))
                    {
                        FHitResult SlideHit;
                        Movement.MoveUpdatedComponent(Slide, Target.GetActorRotation(), SlideHit, true, false);
                    }
                    Motion.Speed -= Normal * Math::Min(0.0f, Motion.Speed.DotProduct(Normal));
                    Motion.Speed.Z = 0.0f;
                }
            }
            if (!IsValid(Target) || !IsValid(Movement)) { ClearBodyMotion(I); continue; }
            FVector After = Target.GetActorLocation();
            BodyActualStep = After - Before;
            float Moved = BodyActualStep.Size();
            BodyMovedCm += Moved;
            if (Moved > 0.001f) BodyMoveFrames += 1;
            BodyStatus = Moved > 0.001f ? "swept_character_moved" : (Step.Size() > 0.01f ? "swept_character_blocked" : "swept_character_rest");
            Movement.bForceNextFloorCheck = true;
            Motion.PreviousPosition = After;
            Motion.RequestedSpeed = FVector::ZeroVector;
            Motion.Inputs = 0;
            BodyMotions[I] = Motion;
        }
    }

    void Provoke(AGothicCharacter Target, int Hand, int GripSerial)
    {
        if (!IsValid(Target.CharacterState) || !Target.IsHuman() || Target.IsDead() || Target.IsDefeated()) return;
        if (Target.GetPathName().Contains("GothicVR_Training")) return;
        if (Target.HasGameplayTag(GameplayTag::State_Invulnerable)) return;
        if (Target.IsInCombat() || Target.IsInConversation() || Hero.IsInConversation()) return;
        auto AI = Cast<UGameplayAbility_CharacterAI_Gothic>(Target.CharacterState.AI);
        if (!IsValid(AI)) return;
        float Now = GetGameTimeSinceCreation();
        int Index = -1;
        for (int I = 0; I < Provocations.Num(); I++)
        {
            if (Provocations[I].Target == Target) { Index = I; break; }
        }
        if (Index < 0)
        {
            if (Provocations.Num() >= 32) Provocations.RemoveAt(0);
            FGothicVRProvocation Entry; Entry.Target = Target;
            Index = Provocations.Num(); Provocations.Add(Entry);
        }
        auto P = Provocations[Index];
        if (Now - P.LastTouch > 60.0f)
        {
            FGothicVRProvocation Fresh; Fresh.Target = Target; P = Fresh;
        }
        bool Episode = Now - P.LastTouch > 0.8f && Now - P.LastEpisode > 1.5f;
        if (GripSerial > 0)
        {
            bool FreshGrip = GripSerial != (Hand == 0 ? P.LeftGrip : P.RightGrip);
            // The palm commonly touches just before the grip edge. Treat that
            // approach as part of the same action, even at high input rates.
            bool Approach = !P.LastWasGrip && P.Count > 0 && Now - P.LastTouch <= 0.8f && Now - P.LastEpisode < 0.8f;
            Episode = FreshGrip && !Approach;
            if (Hand == 0) P.LeftGrip = GripSerial;
            else P.RightGrip = GripSerial;
            if (FreshGrip) { P.LastWasGrip = true; P.NextComplaint = Now + 7.0f; }
            P.GripSample = Now;
        }
        else if (Episode) P.LastWasGrip = false;
        Episode = Episode && P.Count < 3;
        P.LastTouch = Now;
        if (Episode && P.Count < 3)
        {
            P.Count += 1; P.LastEpisode = Now;
            if (P.Count == 3) { P.VoiceStage = 2; P.NextVoiceTime = Now; P.VoiceWaitStart = Now; }
        }
        Provocations[Index] = P;
        if (!Episode) return;
        if (P.Count < 3) Warnings += 1;
        // Speech and escalation are dispatched by the world actor, once per
        // episode. Do not queue latent AI.Say tasks from an external callback.
    }

    bool SayProvocation(AGothicCharacter Target, int Stage)
    {
        ProvocationVoiceTarget = Target.GetPathName();
        ProvocationVoiceStage = Stage;
        auto Voice = Target.CharacterState.Voiceline;
        if (!IsValid(Voice)) { ProvocationVoiceStatus = "no_voice_component"; return false; }
        TArray<FGameplayTag> Choices;
        if (Stage == 1) Choices.Add(GameplayTag::Sound_Voice_Reaction_Blocking_OutOfMyWay);
        if (Stage == 2) Choices.Add(GameplayTag::Sound_Voice_Reaction_Blocking_InsistOutOfMyWay);
        if (Stage == 3)
        {
            Choices.Add(GameplayTag::Sound_Voice_Reaction_Combat_Start);
            Choices.Add(GameplayTag::Sound_Voice_Reaction_Combat_Start_YouAskedForIt);
        }
        if (Stage < 3) Choices.Add(GameplayTag::Sound_Voice_Reaction_Blocking_MakeWay);
        Choices.Add(GameplayTag::Sound_Voice_Reaction_Interjection_Angry);
        ProvocationVoiceTag = "";
        for (auto Tag : Choices)
        {
            FGenericVoicelineRequestContext Context;
            // Stock blocked-path escalation queries Combat.Start with this context.
            // Explicit fallback lines have their own tag and need no extra qualifier.
            if (Tag == GameplayTag::Sound_Voice_Reaction_Combat_Start)
                Context.TagsOther.AddLeafTag(GameplayTag::VoicelineContext_AskedForIt);
            if (!Voice.HasVoicelineForWithContext(Tag, Hero.CharacterState, Context)) continue;
            ProvocationVoiceTag = Tag.ToString();
            // Same native route as the game's blocked-path warning. It selects
            // this NPC's voice/language and returns whether speech was accepted.
            if (Voice.SayVoicelineWithContext(Tag, Hero.CharacterState, Context, EPerceptionNoiseLoudness::Loud))
            {
                ProvocationVoices += 1;
                ProvocationVoiceStatus = Stage == 3 ? "threat_accepted" : "warning_accepted";
                return true;
            }
            ProvocationVoiceFailures += 1;
            ProvocationVoiceStatus = "voice_busy_or_rejected";
            return false;
        }
        ProvocationVoiceStatus = "no_matching_voiceline";
        return false;
    }

    void ProvocationTick()
    {
        float Now = GetGameTimeSinceCreation();
        if (Now < NextProvocationTick) return;
        NextProvocationTick = Now + 0.1f;
        for (int I = Provocations.Num()-1; I >= 0; I--)
        {
            auto P = Provocations[I];
            auto Target = P.Target;
            if (!IsValid(Target) || Target.IsActorBeingDestroyed() || !IsValid(Target.RootComponent) ||
                Target.GetWorld() != GetWorld() || !IsValid(Target.CharacterState))
            { Provocations.RemoveAt(I); continue; }
            if (P.VoiceStage>=P.Count && P.AttackAt<0.0f && Now-P.GripSample>=0.15f) continue;
            bool Eligible = Ready() && (Target.GetActorLocation() - Hero.GetActorLocation()).SizeSquared() < 650.0f*650.0f &&
                !Target.IsDead() && !Target.IsDefeated() &&
                !Target.IsInCombat() && !Target.IsInConversation() && !Hero.IsInConversation() &&
                !Target.HasGameplayTag(GameplayTag::State_Invulnerable) &&
                !Target.HasGameplayTag(GameplayTag::State_PartOfCinematic);
            if (!Eligible)
            {
                // Menu/VR shutdown, death, conversation or departure cancel
                // queued speech/attacks; never start a delayed fight on return.
                P.VoiceStage = P.Count; P.AttackAt = -1.0f; P.VoiceWaitStart = -1.0f;
                Provocations[I] = P; continue;
            }
            if (P.AttackAt >= 0.0f)
            {
                if (Now < P.AttackAt || (Target.CharacterState.IsSpeaking() && Now < P.AttackDeadline)) continue;
                P.AttackAt = -1.0f;
                Provocations[I] = P; // commit before AI callbacks
                auto AI = Cast<UGameplayAbility_CharacterAI_Gothic>(Target.CharacterState.AI);
                if (IsValid(AI))
                {
                    Fights += 1;
                    AI.StartFistFightImmediatelyNoLooting(Hero.CharacterState);
                }
                continue;
            }
            if (P.VoiceStage >= P.Count)
            {
                if (P.Count > 0 && P.Count < 3 && Now - P.GripSample < 0.15f && Now >= P.NextComplaint &&
                    !Target.CharacterState.IsSpeaking())
                {
                    P.NextComplaint = Now + 8.0f;
                    Provocations[I] = P;
                    SayProvocation(Target, P.Count);
                }
                continue;
            }
            if (Now < P.NextVoiceTime) continue;
            bool Speaking = Target.CharacterState.IsSpeaking();
            if (Speaking && !(P.Count == 3 && Now - P.VoiceWaitStart >= 4.0f)) continue;
            if (P.VoiceWaitStart < 0.0f) P.VoiceWaitStart = Now;
            bool Spoken = !Speaking && SayProvocation(Target, P.VoiceStage + 1);
            P.NextVoiceTime = Now + (Spoken ? 2.0f : 0.75f);
            if (Spoken || Now - P.VoiceWaitStart >= 4.0f)
            {
                P.VoiceStage += 1; P.VoiceWaitStart = -1.0f;
                if (P.VoiceStage == 3)
                {
                    P.AttackAt = Now + 1.2f;
                    P.AttackDeadline = Now + 5.0f;
                }
            }
            Provocations[I] = P;
        }
    }

    void ObserveCombatVoices()
    {
        float Now = GetGameTimeSinceCreation();
        if (Now < NextVoiceObservation) return;
        NextVoiceObservation = Now + 0.4f;
        CombatVoiceWindow = Hero.IsInCombat() || Now < VoiceContactUntil;
        NearbySpeaking = 0;
        if (!CombatVoiceWindow) return;
        auto Nearby = UNearbyActorsSubsystem::Get();
        if (!IsValid(Nearby)) return;
        auto Actors = Nearby.FindActorsOfClassInRadius2D(AGothicCharacter::StaticClass(), Hero.GetActorLocation(), 1000.0f);
        for (auto Actor : Actors)
        {
            auto NPC = Cast<AGothicCharacter>(Actor);
            if (!IsValid(NPC) || NPC == Hero || !IsValid(NPC.CharacterState) ||
                NPC.IsDead() || !NPC.CharacterState.IsSpeaking()) continue;
            NearbySpeaking += 1;
            VoiceObservations += 1;
            LastNearbySpeaker = NPC.GetPathName();
            LastSpeakerPosition = NPC.GetActorLocation();
        }
    }

    UPROPERTY() TArray<FGothicVRDownedBody> DownedBodies;
    UPROPERTY() TArray<FGothicVRRecoveryHold> DownedRecovery;

    void RestoreLandingParent(FGothicVRDownedBody P)
    {
        if (P.RouteRunning && IsValid(P.Target) && !P.Target.IsActorBeingDestroyed() &&
            IsValid(P.Mesh) && IsValid(P.Target.CapsuleComponent) && P.Target.Mesh==P.Mesh &&
            P.Mesh.GetWorld()==P.Target.GetWorld() && P.Mesh.GetAttachParent()==Root)
            P.Mesh.AttachToComponent(P.Target.CapsuleComponent,n"None",EAttachmentRule::KeepWorld);
    }

    void RefreshDownedRecovery(AGothicCharacter Target,bool ConfirmedImpact=false)
    {
        if (!Ready() || !IsValid(Target) || Target == Hero || !OwnDownedPose(Target,Target.Mesh)) return;
        float Now = GetGameTimeSinceCreation();
        bool ActiveGrip=false;
        for (int H=0;H<2;H++)
            if (Held[H]==Target && GripModes[H]==2 && Hands[H].Target==Target &&
                Hands[H].Grip && Now-Hands[H].Time<0.15f) ActiveGrip=true;
        // A passing touch must not reacquire the stay-down effect on its expiry tick.
        if (!ActiveGrip && !ConfirmedImpact) return;
        for (int I = 0; I < DownedRecovery.Num(); I++)
            if (DownedRecovery[I].Target == Target)
            {
                for (int J=0; J<DownedBodies.Num(); J++)
                    if (DownedBodies[J].RouteRunning && DownedBodies[J].Target==Target)
                    {
                        RestoreLandingParent(DownedBodies[J]);
                        DownedBodies[J].RouteRunning=false;
                        DownedBodies[J].RouteCompleted=false;
                        DownedBodies[J].RouteReady=false;
                        DownedBodies[J].RouteSteps=0;
                        DownedBodies[J].RoutePoints.Empty();
                        break;
                    }
                // Incidental moving palm contact cannot keep restarting a full stock KO interval.
                if (ActiveGrip)
                {
                    DownedRecovery[I].RoomDeadline=-1;
                    DownedRecovery[I].Until = Now + DownedRecovery[I].Interval;
                }
                return;
            }
        auto ASC = Target.GetGothicAbilitySystemComponent();
        if (!IsValid(ASC) || Target.HasGameplayTag(GameplayTag::Character_StayDefeated)) return;
        // Query the target's actual granted defeat class, including altered
        // timings on a derived class. An indefinite defeat remains untouched.
        TArray<FGameplayAbilitySpecHandle> Abilities;
        ASC.GetAllAbilities(Abilities);
        for (auto Ability : Abilities)
        {
            bool Instance = false;
            const auto Defeat = Cast<UGameplayAbilityDefeated>(AbilitySystem::GetGameplayAbilityFromSpecHandle(ASC, Ability, Instance));
            if (!IsValid(Defeat)) continue;
            float Interval = Defeat.m_TimeToStandUp;
            if (Interval <= 0.0f) return;
            FGothicVRRecoveryHold Hold;
            Hold.Target = Target; Hold.ASC = ASC; Hold.Interval = Interval; Hold.Until = Now+Interval;
            Hold.Effect = ASC.ApplyGameplayEffectSpecToSelf(ASC.MakeOutgoingSpec(UGE_VRManipulatedDowned::StaticClass(),0.0f,ASC.MakeEffectContext()));
            if (GothicGAS::IsActiveGameplayEffectHandleValid(Hold.Effect)) DownedRecovery.Add(Hold);
            return;
        }
    }

    void DownedRecoveryTick(bool Cancel)
    {
        if (DownedRecovery.IsEmpty()) return;
        float Now = GetGameTimeSinceCreation();
        for (int I = DownedRecovery.Num()-1; I >= 0; I--)
        {
            if (!DownedRecovery.IsValidIndex(I)) continue;
            auto Hold = DownedRecovery[I];
            if (!Cancel && Ready() && IsValid(Hold.Target) && Hold.Target.GetWorld()==GetWorld() &&
                IsValid(Hold.Target.CharacterState) && !Hold.Target.IsDead() && Hold.Target.IsDefeated() && Now<Hold.Until) continue;
            if (!Cancel && Ready() && Now>=Hold.Until && IsValid(Hold.Target) &&
                !Hold.Target.IsDead() && Hold.Target.IsDefeated())
            {
                bool Pending=false;
                for (int J=0;J<DownedBodies.Num();J++)
                    if (DownedBodies[J].Target==Hold.Target && !DownedBodies[J].RouteCompleted)
                    {
                        FVector Stand;
                        if (!DownedBodies[J].RouteRunning && FindReleasedStand(DownedBodies[J],Stand))
                        {
                            DownedBodies[J].StandFound=true;
                            DownedBodies[J].CertifiedStand=Stand;
                        }
                        else if (!DownedBodies[J].RouteRunning && ReleasedStandOccupied &&
                            OwnDownedPose(Hold.Target,DownedBodies[J].Mesh) &&
                            (Hold.Target.CapsuleComponent.GetWorldLocation()-DownedBodies[J].ObservedHip).Size2D()>85)
                        {
                            // A lying body can fit where its standing capsule cannot.
                            // Leave it at the landing until there is room or it is moved.
                            if (Hold.RoomDeadline<0) DownedRecovery[I].RoomDeadline=Now+5.0f;
                            if (Hold.RoomDeadline>=0 && Now>=Hold.RoomDeadline)
                            { LandedFollowStatus="release_to_native_recovery";break; }
                            LandedFollowStatus="waiting_for_standing_room";
                            DownedBodies[J].WaitingForStandingRoom=true;
                            DownedRecovery[I].Until=Now+0.50f;Pending=true;
                        }
                        else if (DownedBodies[J].RouteReady) Pending=AdvanceLandingRoute(J);
                    }
                if (Pending) continue;
            }
            DownedRecovery.RemoveAt(I);
            // Give the finite native get-up ability its kinematic mesh before
            // removing our own stay-down tag. Stock and quest holds keep theirs.
            if (!Cancel && Now>=Hold.Until && IsValid(Hold.Target) && !Hold.Target.IsActorBeingDestroyed() &&
                Hold.Target.GetWorld()==GetWorld() && IsValid(Hold.Target.CharacterState) && !Hold.Target.IsDead())
                for (int J=DownedBodies.Num()-1; J>=0; J--)
                    if (DownedBodies[J].Target==Hold.Target) { EndDowned(J,true); DownedRestReleases+=1; }
            if (IsValid(Hold.ASC) && Hold.ASC.GetWorld()==GetWorld()) Hold.ASC.RemoveActiveGameplayEffect(Hold.Effect);
        }
    }

    bool OwnDownedPose(AGothicCharacter T, USkeletalMeshComponent Mesh) const
    {
        if (!IsValid(T) || T.IsActorBeingDestroyed() || !IsValid(Mesh) || !IsValid(T.CharacterState) || T.GetWorld() != GetWorld() ||
            T.Mesh != Mesh || T.IsDead() || !T.IsDefeated() || T.IsInConversation() ||
            T.HasGameplayTag(GameplayTag::State_PartOfCinematic)) return false;
        auto Clip = T.GetCurrentMontage();
        if (!IsValid(Clip)) return true;
        FString DownedClip = Clip.GetName().ToString();
        return !DownedClip.Contains("_GetUp_") && !(DownedClip.Contains("_Defeated_") && DownedClip.Contains("_Out_"));
    }

    void RestoreDownedFloorResponse(FGothicVRDownedBody P)
    {
        if (P.OwnFloorResponse && P.Mesh.GetCollisionProfileName()==P.FloorProfile &&
            P.Mesh.GetCollisionObjectType()==P.FloorObjectType && P.Mesh.GetCollisionEnabled()==P.FloorMode &&
            P.Mesh.GetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic)==ECollisionResponse::ECR_Block)
            P.Mesh.SetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic,P.OldFloorResponse);
    }
    bool RecoveryFloorAt(AGothicCharacter T,FVector From,FVector&out Center)
    {
        auto Cap=T.CapsuleComponent;
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<AActor> Ignore;Ignore.Add(T);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(From+FVector(0,0,45),From-FVector(0,0,135),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (!IsValid(C) || IsValid(Cast<AVolume>(C.GetOwner())) || Hit.bStartPenetrating ||
                Hit.ImpactNormal.Z<0.7f || (int(C.GetCollisionEnabled())!=2 && int(C.GetCollisionEnabled())!=3) ||
                C.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)!=ECollisionResponse::ECR_Block ||
                C.GetCollisionResponseToChannel(Cap.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            float Z=float(Hit.ImpactPoint.Z+Cap.GetScaledCapsuleHalfHeight()+
                Cap.GetScaledCapsuleRadius()*(1.0f/Hit.ImpactNormal.Z-1.0f)+2.0f);
            Center=FVector(From.X,From.Y,Z);return true;
        }
        return false;
    }

    UPROPERTY() FString LandedFollowStatus;
    UPROPERTY() FString LandedRouteFailure;
    UPROPERTY() FVector LandedRouteFailurePoint;
    UPROPERTY() int LandedRouteCapsuleChannel;
    UPROPERTY() FVector LandedFollowTarget;
    UPROPERTY() float LandedFollowTravel=0;
    void PrepareLandingRoute(int I,float Now,FVector Hip)
    {
        auto P=DownedBodies[I];auto T=P.Target;
        if (P.ObserveReleasedHip && P.OwnPelvis && Now>=P.StandSampleAt && Now-P.HipReleasedAt<8 && !P.RouteRunning)
        {
            DownedBodies[I].StandSampleAt=Now+0.12f;
            FVector Candidate;
            if (RecoveryFloorAt(T,Hip,Candidate) && PalmPathClear(T,Candidate+FVector(0,0,2),Candidate,true))
            {
                DownedBodies[I].HasReleasedStand=true;
                DownedBodies[I].LastReleasedStand=Candidate;
            }
        }
        if (P.RouteRunning || P.RouteCompleted || Now<P.RouteAt || P.Mesh.GetPhysicsLinearVelocity(P.DriverBone).SizeSquared()>45.0f*45.0f) return;
        DownedBodies[I].RouteAt=Now+0.05f;
        auto Cap=T.CapsuleComponent;
        auto Start=Cap.GetWorldLocation();
        bool Changed=(P.RouteStart-Start).SizeSquared()>4.0f || (P.RouteHip-Hip).SizeSquared()>25.0f;
        if (Changed || P.RouteSteps==0)
        {
            DownedBodies[I].RouteReady=false;
            DownedBodies[I].RouteSteps=0;
            FVector Dest;
            if (!RecoveryFloorAt(T,Hip,Dest)) {DownedBodies[I].RouteAt=Now+0.25f;return;}
            DownedBodies[I].RouteStart=Start; DownedBodies[I].RouteDest=Dest; DownedBodies[I].RouteHip=Hip;
            P.RouteStart=Start; P.RouteDest=Dest; P.RouteIndex=0;
            P.RouteSteps=int((Dest-Start).Size()/32.0f)+1;
            DownedBodies[I].RouteSteps=P.RouteSteps;DownedBodies[I].RouteIndex=0;
            DownedBodies[I].RoutePoints.Empty();DownedBodies[I].RoutePoints.Add(Start);
            DownedBodies[I].RouteMinGrade=-10000;DownedBodies[I].RouteMaxGrade=10000;
        }
        else if (P.RouteReady || P.RouteIndex<0) return;
        for (int N=0; N<3 && P.RouteIndex<P.RouteSteps; N++)
        {
            ++P.RouteIndex;
            FVector Point=P.RouteStart+(P.RouteDest-P.RouteStart)*(float(P.RouteIndex)/float(P.RouteSteps));
            int Last=DownedBodies[I].RoutePoints.Num()-1;
            FVector Prior=DownedBodies[I].RoutePoints[Last];
            FVector Floor;
            Point.Z=Prior.Z-Cap.GetScaledCapsuleHalfHeight();
            bool Supported=RecoveryFloorAt(T,Point,Floor);
            bool HeightOK=Supported && Math::Abs(Floor.Z-Prior.Z)<=26.0f;
            if (!HeightOK || !PalmPathClear(T,Prior,Floor))
            {
                LandedRouteFailure=!Supported ? "no_blocking_floor" : (!HeightOK ? "floor_height_step" : "capsule_blocked");
                LandedRouteFailurePoint=Supported ? Floor : Point;
                LandedRouteCapsuleChannel=int(Cap.GetCollisionObjectType());
                DownedBodies[I].RouteIndex=-1;return;
            }
            FVector Base=Last>0 ? DownedBodies[I].RoutePoints[Last-1] : Prior;
            FVector Horizontal=Floor-Base;Horizontal.Z=0;
            float D=Math::Max(0.1f,float(Horizontal.Size()));
            float Grade=float((Floor.Z-Base.Z)/D);
            if (Last>0 && Grade>=DownedBodies[I].RouteMinGrade && Grade<=DownedBodies[I].RouteMaxGrade)
                DownedBodies[I].RoutePoints[Last]=Floor;
            else
            {
                DownedBodies[I].RoutePoints.Add(Floor);
                Horizontal=Floor-Prior;Horizontal.Z=0;D=Math::Max(0.1f,float(Horizontal.Size()));
                Grade=float((Floor.Z-Prior.Z)/D);
                DownedBodies[I].RouteMinGrade=-10000;DownedBodies[I].RouteMaxGrade=10000;
            }
            DownedBodies[I].RouteMinGrade=Math::Max(DownedBodies[I].RouteMinGrade,Grade-0.65f/D);
            DownedBodies[I].RouteMaxGrade=Math::Min(DownedBodies[I].RouteMaxGrade,Grade+0.65f/D);
        }
        DownedBodies[I].RouteIndex=P.RouteIndex;
        DownedBodies[I].RouteReady=P.RouteIndex==P.RouteSteps;
    }
    bool AdvanceLandingRoute(int I)
    {
        auto P=DownedBodies[I];auto T=P.Target;auto Cap=T.CapsuleComponent;
        auto M=T.GetGothicMovementComponent();
        if (!P.OwnPelvis || !P.HadCapsuleParent || !IsValid(Cap) || !IsValid(M) || M.UpdatedComponent!=Cap ||
            !IsValid(P.Mesh) || T.Mesh!=P.Mesh || T.HasGameplayTag(GameplayTag::State_Ragdoll) ||
            !P.Mesh.IsSimulatingPhysics(P.DriverBone) || P.RoutePoints.Num()<=3 || P.RouteCompleted) return false;
        if (!P.RouteRunning)
        {
            FVector Hip=P.Mesh.GetCenterOfMass(P.DriverBone);
            if ((Hip-P.RouteHip).SizeSquared()>36 || (Cap.GetWorldLocation()-P.RouteStart).SizeSquared()>4 ||
                P.Mesh.GetAttachParent()!=Cap || !IsValid(Root)) return false;
            // Keep the physical mesh in the same world frame while the capsule follows the terrain.
            P.Mesh.AttachToComponent(Root,n"None",EAttachmentRule::KeepWorld);
            if (P.Mesh.GetAttachParent()!=Root) return false;
            DownedBodies[I].RouteRunning=true;
            DownedBodies[I].RouteCursor=1;P.RouteCursor=1;
            LandedFollowTarget=P.RouteDest;
        }
        for (int J=0;J<2 && P.RouteCursor<P.RoutePoints.Num();J++)
        {
            FVector Next=P.RoutePoints[P.RouteCursor];
            FVector At=Cap.GetWorldLocation();
            FVector Recheck;
            if (!RecoveryFloorAt(T,Next-FVector(0,0,Cap.GetScaledCapsuleHalfHeight()),Recheck) ||
                (Next-Recheck).SizeSquared()>9.0f || !PalmPathClear(T,At,Next))
            { LandedFollowStatus="blocked_terrain_segment";return false; }
            FHitResult Stop;
            M.MoveUpdatedComponent(Next-At,T.GetActorRotation(),Stop,true,false);
            LandedFollowTravel=float((Cap.GetWorldLocation()-P.RouteStart).Size());
            if (Stop.bStartPenetrating || (Cap.GetWorldLocation()-Next).SizeSquared()>9)
            { LandedFollowStatus="terrain_move_blocked";return false; }
            DownedBodies[I].SafeCapsule=Cap.GetWorldLocation();DownedBodies[I].HasSafeCapsule=true;
            DownedBodies[I].AnchorHalfHeight=Cap.GetScaledCapsuleHalfHeight();
            ++P.RouteCursor;DownedBodies[I].RouteCursor=P.RouteCursor;
        }
        if (P.RouteCursor<P.RoutePoints.Num()) return true;
        DownedBodies[I].RouteCompleted=true;
        DownedBodies[I].SafeCapsule=Cap.GetWorldLocation();DownedBodies[I].HasSafeCapsule=true;
        DownedBodies[I].AnchorHalfHeight=Cap.GetScaledCapsuleHalfHeight();
        LandedFollowStatus="landed_terrain_segments";M.bForceNextFloorCheck=true;return false;
    }
    bool FollowLandedBody(FGothicVRDownedBody P,FVector Hip)
    {
        auto T=P.Target;
        auto Cap=T.CapsuleComponent;auto M=T.GetGothicMovementComponent();
        LandedFollowStatus="owner";LandedFollowTravel=0;
        if (!IsValid(Cap) || !IsValid(M) || M.UpdatedComponent!=Cap || T.RootComponent!=Cap) return false;
        FVector Destination;
        LandedFollowStatus="landing_floor";LandedFollowTarget=Hip;
        if (!RecoveryFloorAt(T,Hip,Destination)) return false;
        LandedFollowTarget=Destination;
        FVector Start=Cap.GetWorldLocation();
        FVector Offset=Destination-Start;
        float Length=float(Offset.Size());
        LandedFollowStatus="within_tolerance";
        if (Length<2) return true;
        if (P.RouteReady && P.RoutePoints.Num()>=2 && P.RoutePoints.Num()<=3 && (Start-P.RouteStart).SizeSquared()<=4.0f &&
            (Destination-P.RouteDest).SizeSquared()<=36.0f)
        {
            // The floor along this chord was sampled while the body was resting.
            // A fresh full-length sweep detects doors or pawns that subsequently moved.
            for (int K=1;K<P.RoutePoints.Num();K++)
            {
                FVector Next=P.RoutePoints[K];FVector At=Cap.GetWorldLocation();
                FVector Supported;
                if (!RecoveryFloorAt(T,Next-FVector(0,0,Cap.GetScaledCapsuleHalfHeight()),Supported) ||
                    (Next-Supported).SizeSquared()>9.0f || !PalmPathClear(T,At,Next))
                {LandedFollowStatus="blocked_landing_chord";return false;}
                FHitResult Stop;
                M.MoveUpdatedComponent(Next-At,T.GetActorRotation(),Stop,true,false);
                LandedFollowTravel=float((Cap.GetWorldLocation()-Start).Size());
                if (Stop.bStartPenetrating || (Next-Cap.GetWorldLocation()).SizeSquared()>9.0f)
                {LandedFollowStatus="movement_blocked";return false;}
            }
            M.bForceNextFloorCheck=true;
            for (int J=0;J<GetupWatches.Num();J++)
                if(GetupWatches[J].Target==T)
                {
                    GetupWatches[J].Anchor=Destination;
                    GetupWatches[J].HalfHeight=Cap.GetScaledCapsuleHalfHeight();
                }
            LandedFollowStatus="landed_verified_route";return true;
        }
        LandedFollowStatus=P.RouteIndex<0 ? "unsupported_landing_chord" : "landing_route_unverified";
        // A last-moment relocation has no supported route yet; bound the synchronous fallback work.
        if (Length>384.0f) return false;
        TArray<FVector> Steps;
        FVector Last=Start;
        int Count=int(Length/32.0f)+1;
        for (int J=1;J<=Count;J++)
        {
            FVector XY=Start+Offset*(float(J)/float(Count));
            XY.Z=Last.Z-Cap.GetScaledCapsuleHalfHeight();
            FVector Next;
            if (!RecoveryFloorAt(T,XY,Next) || Math::Abs(Next.Z-Last.Z)>26.0f)
            { LandedFollowStatus="unsupported_route";return false; }
            if (!PalmPathClear(T,Last,Next)) { LandedFollowStatus="blocked_route";return false; }
            Steps.Add(Next);Last=Next;
        }
        if ((Last-Destination).SizeSquared()>16.0f) {LandedFollowStatus="wrong_floor";return false;}
        for (FVector Next : Steps)
        {
            FHitResult Stop;
            M.MoveUpdatedComponent(Next-Cap.GetWorldLocation(),T.GetActorRotation(),Stop,true,false);
            LandedFollowTravel=float((Cap.GetWorldLocation()-Start).Size());
            if (Stop.bStartPenetrating || (Next-Cap.GetWorldLocation()).SizeSquared()>9.0f)
            { LandedFollowStatus="movement_blocked";return false; }
        }
        M.bForceNextFloorCheck=true;
        for (int J=0;J<GetupWatches.Num();J++)
            if(GetupWatches[J].Target==T)
            {
                GetupWatches[J].Anchor=Last;
                GetupWatches[J].HalfHeight=Cap.GetScaledCapsuleHalfHeight();
            }
        LandedFollowStatus="landed_capsule";return true;
    }
    FString ReleasedPlacementStatus;
    FString ReleasedObstacle;
    bool ReleasedStandOccupied=false;
    FString ReleasedStandTrials;
    FVector ReleasedBlockNormal;
    bool ReleasedPocketClear(AGothicCharacter T,FVector Hip,FVector FloorPoint)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic);Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(EObjectTypeQuery::Pawn);Types.Add(EObjectTypeQuery::PhysicsBody);
        TArray<AActor> Ignore;Ignore.Add(T);
        TArray<FHitResult> Hits;
        FVector Start=Hip+FVector(0,0,9),End=FloorPoint+FVector(0,0,24);
        System::SphereTraceMultiForObjects(Start,End,3.0f,Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (!IsValid(C) || C.GetCollisionResponseToChannel(T.CapsuleComponent.GetCollisionObjectType())==ECollisionResponse::ECR_Block) return false;
        }
        return true;
    }
    bool FindReleasedStand(FGothicVRDownedBody P,FVector&out Dest)
    {
        ReleasedStandOccupied=false;
        auto T=P.Target;auto Mesh=P.Mesh;auto Cap=T.CapsuleComponent;
        float Now=GetGameTimeSinceCreation();
        ReleasedPlacementStatus=f"eligible={P.ObserveReleasedHip} own={P.OwnPelvis} was_parent={P.HadCapsuleParent} down={T.IsDefeated()} current_parent={Mesh.GetAttachParent()==Cap} driver={P.DriverBone} sample_age={Now-P.HipSampleAt} quiet={Now-P.HipQuietSince} travel={(P.ObservedHip-P.ReleasedHip).Size()}";
        if (!P.ObserveReleasedHip || !P.OwnPelvis || !P.HadCapsuleParent || !T.IsDefeated() ||
            T.IsDead() || T.HasGameplayTag(GameplayTag::State_Ragdoll) || !IsValid(Cap) ||
            !IsValid(Root) || T.RootComponent!=Cap || Mesh.GetAttachParent()!=Cap ||
            P.DriverBone!=n"pelvis" || !Mesh.IsSimulatingPhysics(n"pelvis") ||
            Now-P.HipSampleAt>0.25f || (Now-P.HipReleasedAt>90 && !P.WaitingForStandingRoom) || Now-P.HipQuietSince<0.8f ||
            (P.ObservedHip-P.ReleasedHip).SizeSquared()<40*40) return false;
        auto M=T.GetGothicMovementComponent();
        if (!IsValid(M) || M.UpdatedComponent!=Cap) return false;
        ReleasedPlacementStatus="pelvis_support";
        FVector Hip=Mesh.GetCenterOfMass(n"pelvis");
        if ((Hip-P.ObservedHip).SizeSquared()>9) {ReleasedPlacementStatus="hip_moved";return false;}
        if (!RecoveryFloorAt(T,Hip,Dest)) {ReleasedPlacementStatus=f"no_hip_floor at={Hip}";return false;}
        float HipClearance=float(Hip.Z-Dest.Z+Cap.GetScaledCapsuleHalfHeight());
        if (HipClearance< -4 || HipClearance>60) {ReleasedPlacementStatus=f"hip_clearance={HipClearance}";return false;}
        FVector Start=Cap.GetWorldLocation();
        // Leave an already verified, still-current unobstructed route to the usual sweep.
        ReleasedPlacementStatus="use_swept_route";
        if ((Dest-Start).SizeSquared()<4 || (P.RouteReady && P.RoutePoints.Num()<=3 && (P.RouteStart-Start).SizeSquared()<=4 &&
            (P.RouteDest-Dest).SizeSquared()<=9 && PalmPathClear(T,Start,Dest))) return false;
        // A foot hanging over a stone or a step cannot certify the support under the torso.
        // Use two separated physical landmarks on this landing in addition to the pelvis.
        TArray<FName> Parts; Parts.Add(n"head"); Parts.Add(n"spine_03");
        Parts.Add(n"foot_l"); Parts.Add(n"foot_r"); Parts.Add(n"hand_l"); Parts.Add(n"hand_r");
        TArray<FVector> Supported;
        TArray<FVector> StandingCenters;StandingCenters.Add(Dest);
        for (FName Bone : Parts)
        {
            if (!Mesh.IsSimulatingPhysics(Bone)) continue;
            FVector Center=Mesh.GetCenterOfMass(Bone),Floor;
            if ((Center-Hip).SizeSquared()>185*185 || !RecoveryFloorAt(T,Center,Floor)) continue;
            float Gap=float(Center.Z-Floor.Z+Cap.GetScaledCapsuleHalfHeight());
            if (Gap< -4 || Gap>65 || Math::Abs(Floor.Z-Dest.Z)>48) continue;
            if (Supported.IsEmpty() || (Center-Supported[0]).SizeSquared()>20*20) Supported.Add(Center);
            FVector Offset=Floor-Dest;Offset.Z=0;
            if (Offset.SizeSquared()<=60*60) StandingCenters.Add(Floor);
        }
        ReleasedPlacementStatus="anatomy_support";
        if (Supported.Num()<2) return false;
        ReleasedPlacementStatus="occupied_destination";
        ReleasedObstacle="";
        bool Clear=false;
        FVector Away=FVector::ZeroVector;
        for (FVector Stand : StandingCenters)
        {
            if ((Stand-Dest).SizeSquared()>4 &&
                !ReleasedPocketClear(T,Hip,Stand-FVector(0,0,Cap.GetScaledCapsuleHalfHeight()))) continue;
            for (int Skin=0; Skin<=8; Skin+=4)
            {
                FVector At=Stand+FVector(0,0,Skin);
                if (!PalmPathClear(T,At+FVector(0,0,2),At,true))
                {
                    if (Away.SizeSquared()<0.1f && (Stand-Dest).SizeSquared()<4 && Math::Abs(ReleasedBlockNormal.Z)<0.65f)
                    { Away=ReleasedBlockNormal;Away.Z=0;Away=Away.GetSafeNormal(); }
                    continue;
                }
                Dest=At;Clear=true;break;
            }
            if (Clear) break;
        }
        FHitResult HipFloor;
        FString Trials="";
        if (!Clear && RestingFootFloor(T,Hip,nullptr,HipFloor))
        {
            if (Away.SizeSquared()<0.5f) Away=FVector(1,0,0);
            FVector Side=FVector(-Away.Y,Away.X,0);
            TArray<FVector> Directions;Directions.Add(Away);
            Directions.Add((Away+Side).GetSafeNormal());Directions.Add((Away-Side).GetSafeNormal());
            Directions.Add(Side);Directions.Add(-Side);
            Directions.Add((Side-Away).GetSafeNormal());Directions.Add((-Side-Away).GetSafeNormal());
            Directions.Add(Away*(-1.0f));
            for (int Radius=32;Radius<=80 && !Clear;Radius+=24)
            {
                for (FVector Dir : Directions)
                {
                    float Reach=Radius+(P.WaitingForStandingRoom ? 72 : 0);
                    FVector Sample=Hip+Dir*Reach;
                    FHitResult Ground;
                    Trials+=f" r={Reach} xy={Dir.X},{Dir.Y}:";
                    if (!RestingFootFloor(T,Sample,HipFloor.Component,Ground)) {Trials+="floor";continue;}
                    if (Ground.ImpactNormal.DotProduct(HipFloor.ImpactNormal)<0.9f ||
                        Math::Abs((Ground.ImpactPoint-HipFloor.ImpactPoint).DotProduct(HipFloor.ImpactNormal))>8)
                    {Trials+="grade";continue;}
                    if (!ReleasedPocketClear(T,Hip,Ground.ImpactPoint)) {Trials+="hip_path";continue;}
                    FHitResult Mid;
                    if (!RestingFootFloor(T,(Hip+Sample)*0.5f,HipFloor.Component,Mid) ||
                        Math::Abs((Mid.ImpactPoint-HipFloor.ImpactPoint).DotProduct(HipFloor.ImpactNormal))>8)
                    {Trials+="mid_floor";continue;}
                    // A suspended rail can leave the pelvis path clear below it. Verify the standing centreline too.
                    FVector Height=FVector(0,0,Cap.GetScaledCapsuleHalfHeight()-24);
                    if (!ReleasedPocketClear(T,HipFloor.ImpactPoint+Height+FVector(0,0,15),Ground.ImpactPoint+Height))
                    {Trials+="chest_path";continue;}
                    FVector At;
                    if (!RecoveryFloorAt(T,Ground.ImpactPoint,At) ||
                        Math::Abs(At.Z-Cap.GetScaledCapsuleHalfHeight()-Ground.ImpactPoint.Z)>12)
                    {Trials+="stand_floor";continue;}
                    if (!PalmPathClear(T,At+FVector(0,0,2),At,true)) {Trials+="capsule";continue;}
                    Trials+="clear";Dest=At;Clear=true;break;
                }
            }
        }
        ReleasedStandTrials=Trials;
        if (!Clear && P.WaitingForStandingRoom && P.HasReleasedStand)
        {
            FVector At=P.LastReleasedStand,Checked;
            FVector Feet=At-FVector(0,0,Cap.GetScaledCapsuleHalfHeight());
            if ((At-Dest).SizeSquared()<300*300 && RecoveryFloorAt(T,Feet,Checked) &&
                (At-Checked).SizeSquared()<9 && ReleasedPocketClear(T,Hip,Feet) &&
                PalmPathClear(T,Checked+FVector(0,0,2),Checked,true))
            {Dest=Checked;Clear=true;}
        }
        if (!Clear) { ReleasedStandOccupied=true;ReleasedPlacementStatus=f"occupied_destination from={Start} desired={Dest} trials={Trials}";return false; }
        ReleasedPlacementStatus=f"certified from={Start} desired={Dest} trials={Trials}";
        return true;
    }
    void EndDowned(int Slot,bool PreparingGetup=false)
    {
        auto P = DownedBodies[Slot];
        DownedBodies.RemoveAt(Slot);
        bool Died=IsValid(P.Target) && IsValid(P.Target.CharacterState) && P.Target.IsDead();
        for (int H = 0; H < Held.Num(); H++)
            if (Held[H] == P.Target) {
                if (Died && H<2 && Ready() && Hands[H].Grip && Hands[H].Target==P.Target &&
                    GetGameTimeSinceCreation()-Hands[H].Time<0.15f && GripModes[H]==2) continue;
                ReleaseHand(H);
            }
        if (!IsValid(P.Target) || P.Target.IsActorBeingDestroyed() || P.Target.GetWorld() != GetWorld() || !IsValid(P.Target.CharacterState) ||
            !IsValid(P.Mesh) || P.Mesh != P.Target.Mesh) return;
        RestoreLandingParent(P);
        if (PreparingGetup && P.OwnPelvis && P.HadCapsuleParent)
            for (int J=0;J<GetupWatches.Num();J++)
                if (GetupWatches[J].Target==P.Target && GetupWatches[J].Mesh==P.Mesh)
                  {
                      GetupWatches[J].WatchOwnedExit=true;GetupWatches[J].SawOwnedExit=false;
                      if (!IsValid(GetupWatches[J].ExitFollower))
                      {
                          auto F=Cast<AGothicVRExitPoseFollower>(SpawnActor(AGothicVRExitPoseFollower::StaticClass()));
                          if (IsValid(F))
                          {
                              F.Runtime=this;F.Mesh=P.Mesh;F.AddTickPrerequisiteComponent(P.Mesh);
                              GetupWatches[J].ExitFollower=F;
                          }
                      }
                  }
        if (PreparingGetup && !P.RouteCompleted && !P.StandFound)
        {
            FVector Stand;
            P.StandFound=FindReleasedStand(P,Stand);
            if (P.StandFound) P.CertifiedStand=Stand;
        }
        RegisterBodyGetup(P);
        if (P.Target.IsDead() || (!P.OwnPelvis && P.Mesh.IsSimulatingPhysics(n"pelvis")) ||
            P.Target.HasGameplayTag(GameplayTag::State_Ragdoll))
        { RestoreDownedFloorResponse(P); return; }
        FVector LandedHip=P.OwnPelvis && P.Mesh.IsSimulatingPhysics(P.DriverBone) ?
            P.Mesh.GetCenterOfMass(P.DriverBone) : P.Mesh.GetSocketLocation(P.DriverBone);
        FHitResult SlopeFloor;
        float Seed=PreparingGetup ? ExitSlopeSpan(P,LandedHip,SlopeFloor) : 0;
        if (P.PassiveNeck!=n"None") P.Mesh.SetAllBodiesBelowPhysicsBlendWeight(P.PassiveNeck,0.0f,false,true);
        for (int J=P.OwnedCarryBodies.Num()-1; J>=0; J--)
        {
            FName Bone=P.OwnedCarryBodies[J];
            if (P.Mesh.IsSimulatingPhysics(Bone)) P.Mesh.SetBodySimulatePhysics(Bone,false);
        }
        for (FName ChainBone : P.OwnedRoots)
        {
            P.Mesh.SetAllBodiesBelowPhysicsBlendWeight(ChainBone, 0.0f, false, true);
            P.Mesh.SetAllBodiesBelowSimulatePhysics(ChainBone, false, true);
        }
        for (int J = P.OwnedSpine.Num()-1; J >= 0; J--)
            if (P.Mesh.IsSimulatingPhysics(P.OwnedSpine[J])) P.Mesh.SetBodySimulatePhysics(P.OwnedSpine[J], false);
        RestoreDownedFloorResponse(P);
        if (PreparingGetup && P.StandFound)
        {
            auto Cap=P.Target.CapsuleComponent;
            FVector Start=Cap.GetWorldLocation(),Dest=P.CertifiedStand;
            if (P.Mesh.IsAnySimulatingPhysics()) ReleasedPlacementStatus="remaining_physics";
            else if (P.Mesh.GetAttachParent()!=Cap) ReleasedPlacementStatus="changed_parent";
            else if (!PalmPathClear(P.Target,Dest+FVector(0,0,2),Dest,true)) ReleasedPlacementStatus="recheck_occupied";
            else
            {
                FHitResult Stop;
                bool Moved=P.Target.SetActorLocation(Dest,false,Stop,true);
                FVector Reached=Cap.GetWorldLocation();
                ReleasedPlacementStatus=f"move={Moved} from={Start} desired={Dest} actual={Reached} blocked={Stop.bBlockingHit} penetrating={Stop.bStartPenetrating} stop={Stop.Location}";
                if (Moved && (Reached-Dest).SizeSquared()<=1)
                {
                    P.RouteCompleted=true;P.SafeCapsule=Reached;P.HasSafeCapsule=true;P.AnchorHalfHeight=Cap.GetScaledCapsuleHalfHeight();
                    LandedFollowStatus="landed_observed_release";LandedFollowTarget=Dest;LandedFollowTravel=float((Reached-Start).Size());
                    auto M=P.Target.GetGothicMovementComponent();if (IsValid(M)) M.bForceNextFloorCheck=true;
                    RegisterBodyGetup(P);
                }
            }
        }
        bool Followed=P.RouteCompleted || (PreparingGetup && P.OwnPelvis && P.HadCapsuleParent && !P.RouteRunning &&
            !P.Mesh.IsAnySimulatingPhysics() && FollowLandedBody(P,LandedHip));
        if (!Followed && PreparingGetup && P.HasSafeCapsule && IsValid(P.Target.CapsuleComponent) && !P.Mesh.IsSimulatingPhysics(P.DriverBone))
        {
            auto Cap=P.Target.CapsuleComponent;
            auto Move=P.Target.GetGothicMovementComponent();
            FVector Anchor=P.SafeCapsule+FVector(0,0,Cap.GetScaledCapsuleHalfHeight()-P.AnchorHalfHeight);
            float Gap;
            if (IsValid(Move) && CapsuleFloor(P.Target,Move,Anchor,Gap))
            {
                RestoreBuriedCapsule(P.Target,Anchor,true);
                FVector Center=Cap.GetWorldLocation();
                FVector Step=Anchor-Center;
                if (Step.SizeSquared()>4.0f && Step.SizeSquared()<220.0f*220.0f &&
                    CapsulePathClear(P.Target,Center,Anchor,true) && PalmPathClear(P.Target,Center,Anchor))
                {
                    FHitResult Stop;
                    Move.MoveUpdatedComponent(Step,P.Target.GetActorRotation(),Stop,true,false);
                    Move.bForceNextFloorCheck=true;
                }
            }
        }
        // Removing an individually simulated pelvis does not restore the mesh's attachment pose.
        // Restore the stock component frame before GAS releases our finite stay-down effect.
        if (PreparingGetup && P.OwnPelvis && P.HadCapsuleParent && IsValid(P.Target.CapsuleComponent) &&
            !P.Mesh.IsAnySimulatingPhysics() && !P.Target.IsInConversation() &&
            !P.Target.HasGameplayTag(GameplayTag::State_PartOfCinematic))
        {
            auto Parent=P.Mesh.GetAttachParent();
            if (!IsValid(Parent))
                P.Mesh.AttachToComponent(P.Target.CapsuleComponent,n"None",EAttachmentRule::KeepWorld);
            if (P.Mesh.GetAttachParent()==P.Target.CapsuleComponent)
            {
                P.Mesh.SetRelativeLocation(P.Target.GetBaseTranslationOffset());
                P.Mesh.SetRelativeRotation(P.Target.GetBaseRotationOffset());
                if (Seed>1 && IsValid(SlopeFloor.Component))
                {
                    FVector Foot=P.Target.CapsuleComponent.GetWorldLocation()-FVector(0,0,P.Target.CapsuleComponent.GetScaledCapsuleHalfHeight());
                    FHitResult StandFloor;
                    if ((Foot-SlopeFloor.ImpactPoint).SizeSquared()<75*75 &&
                        RestingFootFloor(P.Target,Foot,SlopeFloor.Component,StandFloor) &&
                        Math::Abs((StandFloor.ImpactPoint-SlopeFloor.ImpactPoint).DotProduct(SlopeFloor.ImpactNormal))<3)
                        for (int J=0;J<GetupWatches.Num();J++)
                        {
                            if (GetupWatches[J].Target!=P.Target || !GetupWatches[J].WatchOwnedExit) continue;
                            FVector Relative=P.Target.GetBaseTranslationOffset()+FVector(0,0,Seed);
                            P.Mesh.SetRelativeLocation(Relative);
                            GetupWatches[J].ExitLift=Seed;GetupWatches[J].ExitWritten=Relative;
                            GetupWatches[J].SeedUntil=GetGameTimeSinceCreation()+0.18f;
                            PeakExitLift=Math::Max(PeakExitLift,Seed);break;
                        }
                }
                LastBodyGetup="released_owned_pelvis_to_capsule";
            }
        }
    }

    int BeginDowned(AGothicCharacter T, float Now)
    {
        for (int I = 0; I < DownedBodies.Num(); I++)
            if (DownedBodies[I].Target == T && DownedBodies[I].Mesh == T.Mesh) return I;
        if (DownedBodies.Num() >= 4) return -1;
        FGothicVRDownedBody P;
        P.Target = T; P.Mesh = T.Mesh; P.LastTouch = Now; P.NextVoice = Now + 0.35f;
        P.HadCapsuleParent=IsValid(T.CapsuleComponent) && T.Mesh.GetAttachParent()==T.CapsuleComponent;
        if (P.Mesh.GetBoneIndex(n"pelvis")<0 && P.Mesh.GetNumBones()>0)
        {
            FVector Closest,Normal;
            FName Near; float32 Distance;
            P.DriverBone=P.Mesh.GetBoneName(0);
            if (P.Mesh.GetClosestPointOnPhysicsAsset(T.GetActorLocation(),Closest,Normal,Near,Distance) &&
                P.Mesh.GetBoneIndex(Near)>=0) P.DriverBone=Near;
        }
        auto Movement = T.GetGothicMovementComponent();
        float FloorGap;
        P.SafeCapsule=T.GetActorLocation();
        P.HasSafeCapsule=IsValid(Movement) && CapsuleFloor(T,Movement,P.SafeCapsule,FloorGap);
        if (P.HasSafeCapsule)
        {
            P.EntryCapsule=P.SafeCapsule;
            P.EntryHalfHeight=T.CapsuleComponent.GetScaledCapsuleHalfHeight();
            P.AnchorHalfHeight=P.EntryHalfHeight;
        }
        if (!P.Mesh.IsSimulatingPhysics(n"pelvis") && !T.HasGameplayTag(GameplayTag::State_Ragdoll) &&
            (int(P.Mesh.GetCollisionEnabled()) == 2 || int(P.Mesh.GetCollisionEnabled()) == 3))
        {
            TArray<FName> Roots;
            P.OldFloorResponse = P.Mesh.GetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic);
            if (P.OldFloorResponse != ECollisionResponse::ECR_Block)
            {
                P.Mesh.SetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic,ECollisionResponse::ECR_Block);
                P.OwnFloorResponse = true;
                P.FloorProfile = P.Mesh.GetCollisionProfileName();
                P.FloorObjectType = P.Mesh.GetCollisionObjectType();
                P.FloorMode = P.Mesh.GetCollisionEnabled();
            }
            Roots.Add(n"upperarm_l"); Roots.Add(n"upperarm_r");
            Roots.Add(n"thigh_l"); Roots.Add(n"thigh_r");
            for (FName ChainBone : Roots)
            {
                if (P.Mesh.GetBoneIndex(n"pelvis")<0 || P.Mesh.GetBoneIndex(n"hand_l")<0) break;
                if (P.Mesh.GetBoneIndex(ChainBone) < 0) continue;
                bool InUse = false;
                for (int J = 0; J < P.Mesh.GetNumBones(); J++)
                {
                    FName B = P.Mesh.GetBoneName(J);
                    if ((B == ChainBone || P.Mesh.BoneIsChildOf(B, ChainBone)) && P.Mesh.IsSimulatingPhysics(B)) { InUse = true; break; }
                }
                if (InUse) { P.MixedLimbRoots.Add(ChainBone); continue; }
                P.Mesh.SetAllBodiesBelowSimulatePhysics(ChainBone, true, true);
                P.Mesh.SetAllBodiesBelowPhysicsBlendWeight(ChainBone, 0.0f, false, true);
                P.OwnedRoots.Add(ChainBone);
            }
        }
        int Slot = DownedBodies.Num(); DownedBodies.Add(P);
        RegisterBodyGetup(P);
        return Slot;
    }

    void EnableDownedTorso(AGothicCharacter Target, int Slot)
    {
        if (!DownedBodies[Slot].SpineChecked && !Target.Mesh.IsSimulatingPhysics(n"pelvis") &&
            !Target.HasGameplayTag(GameplayTag::State_Ragdoll) &&
            (int(Target.Mesh.GetCollisionEnabled()) == 2 || int(Target.Mesh.GetCollisionEnabled()) == 3))
        {
            float Now=GetGameTimeSinceCreation();
            if (Now<DownedBodies[Slot].NextSupportCheck || !IsValid(Target.CapsuleComponent)) return;
            DownedBodies[Slot].NextSupportCheck=Now+0.2f;
            FName Driver=DownedBodies[Slot].DriverBone;
            FVector Center;
            if (!HipFloorCenter(Target,Target.Mesh.GetSocketLocation(Driver),Center,true)) { DownedSupportMisses+=1; return; }
            DownedBodies[Slot].SpineChecked = true;
            if ((Target.Mesh.GetBoneIndex(n"pelvis")<0 || Target.Mesh.GetBoneIndex(n"hand_l")<0) && Target.Mesh.GetNumBones()>0)
            {
                auto Mesh=Target.Mesh;
                for (int J=0; J<Mesh.GetNumBones(); J++)
                    if (Mesh.IsSimulatingPhysics(Mesh.GetBoneName(J))) return;
                FName SkeletonRoot=Mesh.GetBoneName(0);
                Mesh.SetAllBodiesBelowSimulatePhysics(SkeletonRoot,true,true);
                DownedBodies[Slot].OwnedRoots.Add(SkeletonRoot);
                DownedBodies[Slot].OwnPelvis=Mesh.IsSimulatingPhysics(Driver);
                DownedBodies[Slot].LastSafeHip=Mesh.GetSocketLocation(Driver);
                return;
            }
            // Record each newly enabled torso and head body separately.
            TArray<FName> Spine;
            Spine.Add(n"pelvis"); Spine.Add(n"spine_01"); Spine.Add(n"spine_02"); Spine.Add(n"spine_03");
            Spine.Add(n"spine_04"); Spine.Add(n"spine_05"); Spine.Add(n"clavicle_l"); Spine.Add(n"clavicle_r");
            Spine.Add(n"neck_01"); Spine.Add(n"neck_02"); Spine.Add(n"head");
            for (FName Vertebra : Spine)
            {
                if (Target.Mesh.GetBoneIndex(Vertebra) < 0 || Target.Mesh.IsSimulatingPhysics(Vertebra)) continue;
                Target.Mesh.SetBodySimulatePhysics(Vertebra,true);
                if (Target.Mesh.IsSimulatingPhysics(Vertebra))
                {
                    DownedBodies[Slot].OwnedSpine.Add(Vertebra);
                    if (Vertebra == n"pelvis")
                    {
                        DownedBodies[Slot].OwnPelvis=true;
                        DownedBodies[Slot].LastSafeHip=Target.Mesh.GetSocketLocation(n"pelvis");
                        if (IsValid(Target.CapsuleComponent) && HipFloorCenter(Target,DownedBodies[Slot].LastSafeHip,Center) &&
                            (Center-Target.GetActorLocation()).SizeSquared()<100.0f*100.0f &&
                            CapsulePathClear(Target,Center,Center+FVector(0,0,0.1f)))
                        {
                            DownedBodies[Slot].SafeCapsule=Center;
                            DownedBodies[Slot].HasSafeCapsule=true;
                            DownedBodies[Slot].AnchorHalfHeight=Target.CapsuleComponent.GetScaledCapsuleHalfHeight();
                        }
                    }
                }
            }
            if (IsValid(HeadReaction)) HeadReaction.FreeCarriedJaw(Target,DownedBodies[Slot]);
        }
    }

    bool HipCrossedSupport(AGothicCharacter T,FVector Last,FVector Hip,FHitResult&out Surface)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(UCollisionProfile::ConvertToObjectType(ECollisionChannel::ECC_PhysicsBody));
        TArray<AActor> Ignore; Ignore.Add(T); Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Last+FVector(0,0,0.3f),Hip,Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto Ground=Hit.Component;
            if (!IsValid(Ground) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.65f ||
                (int(Ground.GetCollisionEnabled())!=2 && int(Ground.GetCollisionEnabled())!=3) ||
                Ground.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                T.Mesh.GetCollisionResponseToChannel(Ground.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            if ((Hip-Hit.ImpactPoint).DotProduct(Hit.ImpactNormal)<0.0f &&
                (Hip-Last).DotProduct(Hit.ImpactNormal)<0.0f) { Surface=Hit; return true; }
        }
        return false;
    }

    bool RestingFootFloor(AGothicCharacter T,FVector Center,UPrimitiveComponent Required,FHitResult&out Floor)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        TArray<AActor> Ignore; Ignore.Add(T);
        TArray<FHitResult> Hits;
        System::LineTraceMultiForObjects(Center+FVector(0,0,50),Center-FVector(0,0,65),Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (!IsValid(C) || Hit.bStartPenetrating || Hit.ImpactNormal.Z<0.7f ||
                IsValid(Cast<AVolume>(C.GetOwner())) || (int(C.GetCollisionEnabled())!=2 && int(C.GetCollisionEnabled())!=3) ||
                C.GetCollisionResponseToChannel(T.Mesh.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                T.Mesh.GetCollisionResponseToChannel(C.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            if (IsValid(Required) && C!=Required) return false;
            Floor=Hit;return true;
        }
        return false;
    }
    UPROPERTY() int RestingFootCorrections=0;
    void SupportRestingFeet(int I,float Now,int Grips)
    {
        auto P=DownedBodies[I];
        if (!P.OwnPelvis || P.RouteRunning || Grips!=0 || Held.Contains(P.Target) ||
            !P.Mesh.IsSimulatingPhysics(n"pelvis") || P.Mesh.GetPhysicsLinearVelocity(n"pelvis").SizeSquared()>18*18)
        { DownedBodies[I].FootRestSince=-1;return; }
        if (P.FootRestSince<0) {DownedBodies[I].FootRestSince=Now;return;}
        if (Now-P.FootRestSince<0.5f || Now<P.NextFootSupport) return;
        DownedBodies[I].NextFootSupport=Now+0.1f;
        FVector Hip=P.Mesh.GetCenterOfMass(n"pelvis");
        FHitResult Support;
        if (!RestingFootFloor(P.Target,Hip,nullptr,Support) ||
            Math::Abs((Hip-Support.ImpactPoint).DotProduct(Support.ImpactNormal))>50) return;
        for (int Side=0;Side<2;Side++)
        {
            FName Bone=Side==0 ? n"foot_l" : n"foot_r";
            FName RootBone=Side==0 ? n"thigh_l" : n"thigh_r";
            if (!P.OwnedRoots.Contains(RootBone) || !P.Mesh.IsSimulatingPhysics(Bone)) continue;
            FVector Center=P.Mesh.GetCenterOfMass(Bone);
            FHitResult Floor;
            if ((Center-Hip).SizeSquared()>160*160 || !RestingFootFloor(P.Target,Center,Support.Component,Floor) ||
                Math::Abs((Floor.ImpactPoint-Support.ImpactPoint).DotProduct(Support.ImpactNormal))>25) continue;
            FVector N=Floor.ImpactNormal.GetSafeNormal(),Bottom;
            if (P.Mesh.GetClosestPointOnCollision(Center-N*120.0f,Bottom,Bone)<=0) continue;
            float Depth=float((Floor.ImpactPoint-Bottom).DotProduct(N));
            if (Depth<=2 || Depth>28) continue;
            // The bottom can extend past the edge of the triangle below the ankle.
            if (!RestingFootFloor(P.Target,Bottom,Support.Component,Floor)) continue;
            N=Floor.ImpactNormal.GetSafeNormal();
            Depth=float((Floor.ImpactPoint-Bottom).DotProduct(N));
            if (Depth<=2 || Depth>28) continue;
            FVector V=P.Mesh.GetPhysicsLinearVelocity(Bone);
            // Work in the support normal. A single kick to a foot fixed to its calf
            // loses most of its displacement to the joint before the next 100 ms probe.
            float Add=float(Math::Clamp(Math::Min(95.0f,Depth*8.0f+12.0f)-V.DotProduct(N),0.0f,95.0f));
            if (Add>0.1f)
            {
                P.Mesh.SetPhysicsLinearVelocity(V+N*Add,false,Bone);
                FName Calf=Side==0 ? n"calf_l" : n"calf_r";
                if (Depth>4.0f && P.Mesh.IsSimulatingPhysics(Calf))
                {
                    FVector LowerVelocity=P.Mesh.GetPhysicsLinearVelocity(Calf);
                    float Lift=float(Math::Clamp(Add*0.45f-LowerVelocity.DotProduct(N),0.0f,35.0f));
                    P.Mesh.SetPhysicsLinearVelocity(LowerVelocity+N*Lift,false,Calf);
                }
                DownedBodies[I].NextFootSupport=Now+0.033f;
                RestingFootCorrections++;
            }
        }
    }
    void DownedTick(float Delta)
    {
        if (DownedBodies.IsEmpty()) return;
        float Now = GetGameTimeSinceCreation();
        for (int I = DownedBodies.Num()-1; I >= 0; I--)
        {
            auto P = DownedBodies[I];
            if (!Ready() || !OwnDownedPose(P.Target, P.Mesh)) { EndDowned(I); continue; }
            bool Touching = Now-P.LastTouch < 0.18f;
            bool OwnsBodies = P.OwnPelvis || !P.OwnedRoots.IsEmpty() || !P.OwnedSpine.IsEmpty();
            float Goal = OwnsBodies || Touching ? 1.0f : 0.0f;
            float Weight = P.Weight + (Goal-P.Weight)*(1.0f-Math::Exp(-12.0f*Delta));
            if (Math::Abs(Goal-Weight)<0.001f) Weight=Goal;
            if (Goal == 0.0f && Weight < 0.025f) { EndDowned(I); continue; }
            DownedBodies[I].Weight = Weight;
            bool FullPhysics = P.Mesh.IsSimulatingPhysics(P.DriverBone) || P.Target.HasGameplayTag(GameplayTag::State_Ragdoll);
            if (FullPhysics && (!P.OwnPelvis || P.Target.HasGameplayTag(GameplayTag::State_Ragdoll)))
            {
                DownedBodies[I].PassiveNeck=n"None";
                DownedBodies[I].OwnedRoots.Empty();
                DownedBodies[I].OwnedSpine.Empty();
                DownedBodies[I].OwnedCarryBodies.Empty();
                DownedBodies[I].OwnPelvis=false;
            }
            else if (Weight != P.Weight) for (FName ChainBone : P.OwnedRoots)
                P.Mesh.SetAllBodiesBelowPhysicsBlendWeight(ChainBone, Weight, false, true);
            if (P.OwnPelvis && !P.CarryBodiesChecked && P.Target.IsHuman() &&
                !P.Target.HasGameplayTag(GameplayTag::State_Ragdoll))
            {
                bool Carrying=P.ReleasePoseTethers;
                for (int H=0; H<2; H++)
                    if (Held[H]==P.Target && GripModes[H]==2 && CarryGestures[H].Allowed) Carrying=true;
                if (Carrying)
                {
                    DownedBodies[I].CarryBodiesChecked=true;
                    for (int J=0; J<P.Mesh.GetNumBones(); J++)
                    {
                        FName B=P.Mesh.GetBoneName(J);
                        if (P.Mesh.IsSimulatingPhysics(B) || P.Mesh.GetBoneMass(B)<=0.0f) continue;
                        // On equipped human rigs these kinematic bodies tether the
                        // torso to the defeated pose even with an active pelvis handle.
                        FString BoneText=B.ToString().ToLower();
                        bool FreeBody=BoneText.StartsWith("tassets_") || BoneText.StartsWith("weapon_holder") ||
                            BoneText.StartsWith("sword_holder");
                        for (FName ChainBone : P.MixedLimbRoots)
                        {
                            if (B!=ChainBone && !P.Mesh.BoneIsChildOf(B,ChainBone)) continue;
                            FreeBody=true;
                            break;
                        }
                        if (!FreeBody) continue;
                        P.Mesh.SetBodySimulatePhysics(B,true);
                        if (P.Mesh.IsSimulatingPhysics(B)) DownedBodies[I].OwnedCarryBodies.Add(B);
                    }
                }
            }
            FVector Pull = FVector::ZeroVector;
            float Turn = 0.0f;
            int Grips = 0;
            for (int H = 0; H < 2; H++)
            {
                if (Hands[H].Target != P.Target || !Hands[H].Grip || Now-Hands[H].Time >= 0.15f) continue;
                FVector Error = Hands[H].Goal - Hands[H].Point;
                Pull += Error; Grips += 1;
                FVector Lever = Hands[H].Point - P.Target.GetActorLocation();
                Turn += (Lever.X*Error.Y-Lever.Y*Error.X)/Math::Max(900.0f, float(Lever.X*Lever.X+Lever.Y*Lever.Y));
            }
            auto Move = P.Target.GetGothicMovementComponent();
            SupportRestingFeet(I,Now,Grips);
            if (P.ObserveReleasedHip)
            {
                float Dt=Now-P.HipSampleAt;
                FVector Current=P.Mesh.GetCenterOfMass(P.DriverBone);
                float Travel=float((Current-P.ObservedHip).Size());
                if (!P.OwnPelvis || !P.Mesh.IsSimulatingPhysics(P.DriverBone) || Held.Contains(P.Target) ||
                    Dt>0.25f || Travel>8.0f+2200.0f*Dt) DownedBodies[I].ObserveReleasedHip=false;
                else
                {
                    DownedBodies[I].HipSampleAt=Now;
                    DownedBodies[I].ObservedHip=Current;
                    // Contact impulses can report solver velocity while the settled COM moves less than a millimetre.
                    if ((Current-P.QuietHip).SizeSquared()>4.0f)
                    {
                        DownedBodies[I].QuietHip=Current;
                        DownedBodies[I].HipQuietSince=Now;
                    }
                }
            }
            if (P.OwnPelvis && !P.Target.HasGameplayTag(GameplayTag::State_Ragdoll) && IsValid(P.Target.CapsuleComponent))
            {
                // Moving the mesh parent while a Chaos handle still owns its
                // pelvis feeds parent displacement back into the grab. Track a
                // supported future capsule centre independently until handoff.
                FVector Hip = P.Mesh.GetSocketLocation(P.DriverBone);
                if (Grips==0 && P.Mesh.IsSimulatingPhysics(P.DriverBone))
                    PrepareLandingRoute(I,Now,P.Mesh.GetCenterOfMass(P.DriverBone));
                FHitResult Surface;
                // Accumulate sub-millimetre movement until a sweep is worthwhile.
                // Test the travelled segment, independent of capsule lag in XY.
                if ((Hip-P.LastSafeHip).SizeSquared()>0.0625f)
                {
                    // Include the next physics step while dragging, so a thin
                    // bench can oppose the pull before the pelvis crosses it.
                    FVector End=Hip;
                    if (Grips>0) End+= (P.Mesh.GetPhysicsLinearVelocity(P.DriverBone)*Math::Clamp(Delta,0.0f,0.04f)).GetClampedToMaxSize(24.0f);
                    if (HipCrossedSupport(P.Target,P.LastSafeHip,End-FVector(0,0,16.0f),Surface))
                    {
                        BodyUnsafeSteps+=1;
                        DownedBodies[I].CrossedFloor=Surface.Component;
                        DownedBodies[I].FloorPoint=Surface.ImpactPoint;
                        DownedBodies[I].FloorNormal=Surface.ImpactNormal.GetSafeNormal();
                        DownedBodies[I].FloorUntil=Now+0.4f;
                    }
                    DownedBodies[I].LastSafeHip=Hip;
                    if (!P.FollowBlocked || (Hip-P.BlockedFollowHip).SizeSquared()>1.0f)
                    {
                        FVector Anchor;
                        bool Clear=HipFloorCenter(P.Target,Hip,Anchor) &&
                            CapsulePathClear(P.Target,Anchor,Anchor+FVector(0,0,0.1f),true) &&
                            (!P.HasSafeCapsule || (Anchor-P.SafeCapsule).SizeSquared()<80.0f*80.0f ||
                             (Grips==0 && P.Mesh.GetPhysicsLinearVelocity(P.DriverBone).SizeSquared()<70*70));
                        DownedBodies[I].FollowBlocked=!Clear;
                        DownedBodies[I].BlockedFollowHip=Hip;
                        if (Clear)
                        {
                            DownedBodies[I].SafeCapsule=Anchor;
                            DownedBodies[I].AnchorHalfHeight=P.Target.CapsuleComponent.GetScaledCapsuleHalfHeight();
                            DownedBodies[I].HasSafeCapsule=true;
                        }
                    }
                }
                if (Now<DownedBodies[I].FloorUntil && IsValid(DownedBodies[I].CrossedFloor))
                {
                    FVector N=DownedBodies[I].FloorNormal;
                    FVector Bottom;
                    FVector Center=P.Mesh.GetCenterOfMass(P.DriverBone);
                    float ToShape=P.Mesh.GetClosestPointOnCollision(Center-N*200.0f,Bottom,P.DriverBone);
                    FVector D=(ToShape>0.0f ? Bottom : Hip)-DownedBodies[I].FloorPoint;
                    float Depth=float(-D.DotProduct(N));
                    if (Depth>-3.0f && Depth<80.0f && (D+N*Depth).SizeSquared()<40.0f*40.0f)
                    {
                        FVector V=P.Mesh.GetPhysicsLinearVelocity(P.DriverBone);
                        float Outward=Depth>0.0f ? Math::Min(Depth*12.0f,140.0f) :
                            Depth/Math::Max(Delta,0.008f);
                        if (V.DotProduct(N)<Outward)
                        {
                            P.Mesh.SetPhysicsLinearVelocity(V+N*(Outward-V.DotProduct(N)),false,P.DriverBone);
                            DownedPlaneCorrections+=1;
                        }
                    }
                }
            }
            if (Grips > 0 && !FullPhysics && IsValid(Move) && Move.UpdatedComponent == P.Target.RootComponent)
            {
                Pull /= float(Grips); Pull.Z = 0.0f;
                float Distance = Pull.Size();
                FVector Want = Pull.GetSafeNormal()*Math::Clamp((Distance-4.0f)*2.2f, 0.0f, 55.0f);
                FVector Speed = P.DragVelocity + (Want-P.DragVelocity)*(1.0f-Math::Exp(-6.0f*Delta));
                DownedBodies[I].DragVelocity = Speed;
                if (Speed.SizeSquared() > 0.04f || Math::Abs(Turn) > 0.01f)
                {
                    FFindFloorResult Floor;
                    Move.FindFloor(P.Target.GetActorLocation(), Floor);
                    if (Floor.bBlockingHit && Floor.bWalkableFloor)
                    {
                        FVector N = Floor.HitResult.ImpactNormal.GetSafeNormal();
                        FVector Step = (Speed - N * Speed.DotProduct(N))*Delta;
                        // Probe the destination floor as well, so a low ledge
                        // cannot leave a kinematic, unconscious actor suspended.
                        FFindFloorResult Next;
                        Move.FindFloor(P.Target.GetActorLocation()+Step, Next);
                        if (Next.bBlockingHit && Next.bWalkableFloor && Math::Abs(Next.FloorDist-Floor.FloorDist)<4.0f)
                        {
                            FHitResult Hit;
                            FRotator Rotation = P.Target.GetActorRotation();
                            Rotation.Yaw += Math::Clamp(Turn/float(Grips), -1.0f, 1.0f)*22.0f*Delta;
                            if (SupportedBodyStep(P.Target,Move,Step))
                            {
                                DownedBodies[I].SafeCapsule=P.Target.GetActorLocation();
                                DownedBodies[I].AnchorHalfHeight=P.Target.CapsuleComponent.GetScaledCapsuleHalfHeight();
                                DownedBodies[I].HasSafeCapsule=true;
                                Move.MoveUpdatedComponent(Step, Rotation, Hit, true, false);
                            }
                        }
                    }
                }
            }
            else DownedBodies[I].DragVelocity = FVector::ZeroVector;
            if (!DownedBodies.IsValidIndex(I) || DownedBodies[I].Target != P.Target || !OwnDownedPose(P.Target,P.Mesh)) continue;
            if (Touching && Now >= P.NextVoice && !P.Target.CharacterState.IsSpeaking())
            {
                DownedBodies[I].NextVoice = Now+8.0f;
                auto Voice = P.Target.CharacterState.Voiceline;
                if (!IsValid(Voice)) continue;
                FGenericVoicelineRequestContext Context;
                FGameplayTag Line = GameplayTag::Sound_Voice_Reaction_Flee_Human;
                if (Voice.HasVoicelineForWithContext(Line, Hero.CharacterState, Context))
                    Voice.SayVoicelineWithContext(Line, Hero.CharacterState, Context, EPerceptionNoiseLoudness::Loud);
            }
        }
    }

    bool PalmTorso(FGothicVRBodyInput Input)
    {
        return Input.OpenPalm && !Input.Grip && (Input.Bone==n"pelvis" || Input.Bone.ToString().StartsWith("spine_"));
    }

    bool PalmPathClear(AGothicCharacter T,FVector Start,FVector End,bool FullHeight=false)
    {
        auto Cap=T.CapsuleComponent;
        if (!IsValid(Cap)) return false;
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic); Types.Add(EObjectTypeQuery::WorldDynamic);
        Types.Add(EObjectTypeQuery::Pawn); Types.Add(EObjectTypeQuery::PhysicsBody);
        TArray<AActor> Ignore; Ignore.Add(T);
        TArray<FHitResult> Hits;
        System::CapsuleTraceMultiForObjects(Start,End,Cap.GetScaledCapsuleRadius(),
            Math::Max(float(Cap.GetScaledCapsuleRadius()),float(Cap.GetScaledCapsuleHalfHeight())-(FullHeight?0.0f:1.0f)),
            Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (!IsValid(C)) return false;
            bool BlocksPawn=C.GetCollisionResponseToChannel(Cap.GetCollisionObjectType())==ECollisionResponse::ECR_Block;
            bool BlocksBodies=C.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)==ECollisionResponse::ECR_Block;
            if (FullHeight)
            {
                bool Mutual=BlocksPawn && Cap.GetCollisionResponseToChannel(C.GetCollisionObjectType())==ECollisionResponse::ECR_Block;
                bool Solid=BlocksPawn && BlocksBodies && (int(C.GetCollisionEnabled())==2 || int(C.GetCollisionEnabled())==3);
                if (!Mutual && !Solid && !(BlocksPawn && IsValid(Cast<APawn>(C.GetOwner())))) continue;
                ReleasedObstacle=C.GetPathName()+f" normal={Hit.ImpactNormal} point={Hit.ImpactPoint} starts_inside={Hit.bStartPenetrating}";
                ReleasedBlockNormal=Hit.ImpactNormal;
                return false;
            }
            if (C.GetCollisionResponseToChannel(ECollisionChannel::ECC_Pawn)==ECollisionResponse::ECR_Block || BlocksBodies) return false;
        }
        return true;
    }

    void CommitPalmPush(int Hand, FGothicVRBodyInput Input, float Pressure)
    {
        auto Previous=PalmSamples[Hand];
        float Gap=Input.Time-Previous.Time;
        if (Previous.Target==Input.Target && Gap<=0.0001f) return;
        PalmSamples[Hand]=Input;
        if (Previous.Target!=Input.Target || Gap>0.32f || Gap<=0)
        {
            PalmCommitted[Hand]=false;PalmTravel[Hand]=0;PalmStatus="contact";return;
        }
        auto T=Input.Target;
        if (PalmCommitted[Hand] && Pressure<0.5f && Input.Velocity.DotProduct(Input.Normal)>35.0f) PalmCommitted[Hand]=false;
        if (PalmCommitted[Hand] || HandStrength<30 || !CanOverpower(T) || !CanStrongRagdoll(T) || T.IsSitting() ||
            T.IsPlayingRootMotion() || Hero.IsDefeated() || Hero.IsInConversation() ||
            T.HasGameplayTag(GameplayTag::State_Ragdoll) || T.CharacterState.IsDoingAnyInteraction()) return;
        FVector Inward=-Input.Normal;
        float Speed=float(Input.Velocity.DotProduct(Inward));
        float Advance=float((Input.Goal-Previous.Goal).DotProduct(Inward));
        if (Speed<75 || Advance<=0 || Advance>28 || Gap>0.085f)
        { PalmTravel[Hand]=0;return; }
        PalmTravel[Hand]+=Math::Min(Advance,7.0f);
        if (HandStrength>=50 && Speed>=155 && Pressure<5) return;
        if (Pressure<3 || PalmTravel[Hand]<4 || Math::Abs(Inward.Z)>0.75f) return;
        int Other=1-Hand;
        if (PalmCommitted[Other] && PalmSamples[Other].Target==T && Input.Time-PalmSamples[Other].Time<0.20f)
        { PalmCommitted[Hand]=true;return; }
        FVector Direction=Input.Velocity.GetSafeNormal();
        if (Direction.DotProduct(Inward)<0.60f) return;
        Direction.Z=0; Direction=Direction.GetSafeNormal();
        auto Move=T.GetGothicMovementComponent();
        if (!IsValid(Move) || T.Mesh.IsSimulatingPhysics(n"pelvis")) return;
        PalmCommitted[Hand]=true;
        float Power=HandStrength-30.0f;
        float Now=GetGameTimeSinceCreation();
        if (HandStrength>=50 && Speed>=155 && Pressure>=5)
        {
            auto LaunchHit=Input;
            LaunchHit.Velocity=Direction;
            LaunchHit.PalmLaunchSpeed=55.0f + (Power/(1.0f+Power/400.0f))*1.4f + Math::Min(Speed,400.0f)*0.2f;
            LaunchHit.Time=Now;
            if (HandStrength>=100)
            {
                if (IsValid(FistHits[Hand].Target)) return;
                LaunchHit.PalmLaunchSpeed+=100.0f;
                FistHits[Hand]=LaunchHit;
            }
            else
            {
                if (!RequestLiveRagdoll(T,Now,true)) return;
                FaceLaunches.Add(LaunchHit);PalmFalls++;
            }
            PalmPushes++;PalmSpeed=LaunchHit.PalmLaunchSpeed;PalmStatus="strong_push";return;
        }
        FVector Step=Direction*(4.0f+0.22f*Power/(1.0f+Power/82.0f));
        if (Move.MovementMode==EMovementMode::MOVE_NavWalking)
        {
            float At,Dest;
            if (!NavFloorForStrongRagdoll(T,Move,At) || !NavFloorForStrongRagdoll(T,Move,Dest,Step) ||
                Math::Abs(At-Dest)>4) { PalmStatus="nav_floor";return; }
            Step.Z=At-Dest;
            if (!PalmPathClear(T,T.GetActorLocation(),T.GetActorLocation()+Step)) { PalmStatus="nav_path";return; }
        }
        else if (!CanDisplaceBody(T,Move) || !SupportedBodyStep(T,Move,Step,true)) { PalmStatus="ground_path";return; }
        FVector Before=T.GetActorLocation();
        FHitResult Block;
        Move.MoveUpdatedComponent(Step,T.GetActorRotation(),Block,true,false);
        if (IsValid(T))
        {
            PalmStepCm=float((T.GetActorLocation()-Before).Size());
            if (PalmStepCm>0.01f) { PalmPushes++;PalmStatus="ground_step"; }
            else PalmStatus="blocked";
        }
    }

    bool GripPathBlocked(AGothicCharacter Target,FVector From,FVector To,bool Down,FHitResult&out Wall,bool FixedSurface=false)
    {
        TArray<EObjectTypeQuery> Types;
        Types.Add(EObjectTypeQuery::WorldStatic);Types.Add(EObjectTypeQuery::WorldDynamic);
        if (Down) Types.Add(UCollisionProfile::ConvertToObjectType(ECollisionChannel::ECC_PhysicsBody));
        TArray<AActor> Ignore;Ignore.Add(Target);Ignore.Add(Hero);
        TArray<FHitResult> Hits;
        System::SphereTraceMultiForObjects(From,To,2.5f,Types,false,Ignore,EDrawDebugTrace::None,Hits,true);
        for (auto Hit : Hits)
        {
            auto C=Hit.Component;
            if (!IsValid(C) || IsValid(Cast<AVolume>(C.GetOwner()))) continue;
            if (FixedSurface && (IsValid(Cast<AGothicCharacter>(C.GetOwner())) || C.IsSimulatingPhysics())) continue;
            int Mode=int(C.GetCollisionEnabled());
            if ((Mode!=2 && Mode!=3) ||
                C.GetCollisionResponseToChannel(Target.Mesh.GetCollisionObjectType())!=ECollisionResponse::ECR_Block ||
                Target.Mesh.GetCollisionResponseToChannel(C.GetCollisionObjectType())!=ECollisionResponse::ECR_Block) continue;
            // An initial overlap with a support must allow the hand to lift away.
            if (Hit.bStartPenetrating && (To-From).DotProduct(Hit.Normal)>=0) continue;
            Wall=Hit;return true;
        }
        return false;
    }

    void BodyTick(float Delta)
    {
        float Now = GetGameTimeSinceCreation();
        for (int I = 0; I < Hands.Num(); I++)
        {
            auto Input = Hands[I];
            auto Target = Input.Target;
            bool Active = Ready() && Now - Input.Time < 0.15f && IsValid(Target) &&
                IsValid(Target.CharacterState) && IsValid(Target.Mesh) && Target != Hero &&
                Target.GetWorld() == GetWorld() && !Target.IsPlayerControlled();
            FVector ContactPoint=Input.Point;
            FVector TrackedAnchor;
            bool NewSerial=I<2 && Input.Grip && Held[I]==Target && GripModes[I]==2 &&
                CarryGestures[I].Target==Target && CarryGestures[I].Serial!=Input.GripSerial;
            bool PhysicalAnchor=Active && Input.Grip && !NewSerial && PhysicalGripAnchor(I,Target,TrackedAnchor);
            if (PhysicalAnchor)
            {
                ContactPoint=TrackedAnchor;
                Input.Bone=CarryAnchorBone[I];
            }
            if (Active && (Input.Goal-ContactPoint).SizeSquared()>110.0f*110.0f) Active=false;
            if (Active)
            {
                FVector Origin=Hero.GetActorLocation();
                bool StockGrip=I<2 && Input.Grip && Target.HasGameplayTag(GameplayTag::State_Ragdoll);
                bool Loose=Target.IsDead() || Target.IsDefeated() || StockGrip;
                Active=((Loose ? ContactPoint : Target.GetActorLocation())-Origin).SizeSquared()<=350.0f*350.0f;
                // A thrown body's gameplay capsule can trail the body on the ground.
                // Verify a fresh grip on that distant capsule's actual nearby physics shape.
                if (Active && StockGrip && !PhysicalAnchor && !Target.IsDefeated() && !Target.IsDead() &&
                    (Target.GetActorLocation()-Origin).SizeSquared()>350.0f*350.0f)
                {
                    FVector Surface,Normal; FName Nearest; float32 Gap;
                    Active=Target.Mesh.GetClosestPointOnPhysicsAsset(ContactPoint,Surface,Normal,Nearest,Gap) &&
                        (Surface-ContactPoint).SizeSquared()<=4.0f*4.0f && Target.Mesh.IsSimulatingPhysics(Nearest);
                }
            }
            bool LocalLimb=Active && I<2 && Input.Grip && StandingLimbGrip(Target,Input.Bone);
            if (Active && I<2 && Input.Grip && !CanOverpower(Target) && !LocalLimb)
            {
                BodyStatus="target_stronger";
                Hands[I].Grip=false;
                Active=false;
            }
            if (Active && I<2 && Input.Grip && (Hero.IsInConversation() ||
                Target.IsInConversation() || Target.HasGameplayTag(GameplayTag::State_PartOfCinematic)))
            {
                Hands[I].Grip=false;
                Active=false;
            }
            if (I<2 && Input.Grip && WasAirPunchRelease(I,Target,Input.GripSerial)) Active=false;
            if (Active && I<2 && Input.Grip && !PhysicalAnchor && Target.Mesh.GetBoneIndex(Input.Bone)<0)
            {
                FVector Surface,Normal; FName Nearest; float32 Gap;
                if (Target.Mesh.GetClosestPointOnPhysicsAsset(Input.Point,Surface,Normal,Nearest,Gap) &&
                    (Surface-Input.Point).SizeSquared()<=8.0f*8.0f && Target.Mesh.GetBoneIndex(Nearest)>=0)
                    Input.Bone=Nearest;
            }
            if (I<2) UpdateCarryGesture(I,Input,Active);
            if (I < 2 && (!Active || !Input.Grip || Held[I] != Target || NewSerial)) ReleaseHand(I);
            if (!Active) continue;
            bool Corpse = Target.IsDead();
            bool Down = !Corpse && Target.IsDefeated();
            if (Down && (I == 2 || !OwnDownedPose(Target,Target.Mesh))) { if (I<2) ReleaseHand(I); continue; }
            bool Recovering = false;
            for (int J = 0; !Corpse && J < LiveContacts.Num(); J++)
                if (LiveContacts[J].Target == Target && LiveContacts[J].RecoverUntil > Now) Recovering = true;
            if (Recovering && !Down && !Corpse) { if (I < 2) ReleaseHand(I); continue; }
            if (!Corpse && !Down && I < 2 && ((RecentPunch[0].Target == Target && Now - RecentPunch[0].Time < 0.65f) ||
                (RecentPunch[1].Target == Target && Now - RecentPunch[1].Time < 0.65f)))
            { ReleaseHand(I); continue; }
            BodyDead = Corpse; BodyDefeated = Target.IsDefeated(); BodyInputBone = Input.Bone;
            if (I == 2 && !Corpse) continue;
            float Pressure = Math::Clamp(-(Input.Goal - Input.Point).DotProduct(Input.Normal), 0.0f, 15.0f);
            if (I == 2) Pressure = 0.0f;
            bool Moving = Input.Velocity.Size() > 8.0f || Pressure > 0.5f;
            if (!Moving && !Input.Grip && !Down) continue;
            if (Down)
            {
                // Cached Lua contact can survive a stationary hand near the
                // surface. Only a grip or genuine movement renews a defeat.
                bool Acting=Input.Grip || Input.Velocity.SizeSquared()>64.0f;
                if (!Acting) continue;
                int Slot = BeginDowned(Target, Now);
                if (Slot < 0) continue;
                DownedBodies[Slot].LastTouch = Now;
                RefreshDownedRecovery(Target);
                if (Input.Grip) EnableDownedTorso(Target, Slot);
                if (IsValid(HeadReaction) && Input.Bone==n"head" && Input.Velocity.SizeSquared()>25.0f*25.0f)
                    HeadReaction.ReleaseDownedNeck(Target,DownedBodies[Slot]);
            }
            if (!Corpse && !Down && I < 2)
            {
                VoiceContactUntil = Now + 5.0f;
                Provoke(Target, I, Input.GripSerial);
            }
            bool Palm=!Corpse && !Down && I<2 && PalmTorso(Input) && Target.IsHuman();
            if (Palm)
            {
                CommitPalmPush(I,Input,Pressure);
                if (PalmCommitted[I]) continue;
            }
            auto Mesh = Target.Mesh;
            if (Corpse) WakeCorpseContact(Target, Input.Bone);
            bool NativeContact = !LocalLimb && !Palm && !Corpse && !Down && I < 2 && LiveContactRagdoll(Target, Input, Pressure, I);
            bool Arm = !Corpse && !Down && !NativeContact && I < 2 && Now >= GripRetry[I] && DriveArm(I, Input);
            if (LocalLimb && !Arm) {ReleaseHand(I);continue;}
            bool Lean = !Corpse && !Down && !NativeContact && I < 2 && ReactToBodyContact(Target, Input, Pressure);
            if (Arm && !Target.IsSitting())
            {
                auto Move = Target.GetGothicMovementComponent();
                if (IsValid(Move))
                {
                    auto Traction = Input;
                    Traction.Point = Target.GetActorLocation() + ArmDrives[I].StartAnchor;
                    QueueBodyMotion(Target, Move, Traction, Pressure);
                }
            }
            if (!IsValid(Target) || !IsValid(Mesh)) continue;
            FName Bone = SimulatedBone(Mesh, Input.Bone);
            FVector CorpseAnchor=Input.Point;
            if (Corpse && I<2 && Input.Grip)
            {
                if (Held[I]==Target && GripModes[I]==2)
                {
                    Bone=ArmDrives[I].DownedGripBone;
                    if (!Mesh.IsSimulatingPhysics(Bone)) Bone=n"None";
                }
                else
                {
                    // Skin and helper bones do not necessarily own a Chaos body.
                    // Attach at the nearby collider surface, never at an arbitrary pivot.
                    FVector Surface,Normal;
                    FName Nearest;
                    float32 Distance;
                    float Gap=Bone!=n"None" ? Mesh.GetClosestPointOnCollision(Input.Point,Surface,Bone) : -1.0f;
                    if (Gap>0.0f && Gap<=3.0f) CorpseAnchor=Surface;
                    else if (Gap==0.0f && (Mesh.GetCenterOfMass(Bone)-Input.Point).SizeSquared()<=16.0f*16.0f)
                        CorpseAnchor=Input.Point;
                    else if (Mesh.GetClosestPointOnPhysicsAsset(Input.Point,Surface,Normal,Nearest,Distance) &&
                        (Surface-Input.Point).SizeSquared()<=16.0f*16.0f && Mesh.IsSimulatingPhysics(Nearest))
                    { Bone=Nearest;CorpseAnchor=Surface; }
                    else Bone=n"None";
                }
            }
            bool Equipment=false;
            if (Down && I<2 && Input.Grip && !PhysicalAnchor && Target.IsHuman())
            {
                FString Socket=Input.Bone.ToString().ToLower();
                Equipment=Socket.StartsWith("weapon_holder") || Socket.StartsWith("sword_holder") || Socket.StartsWith("tassets_");
            }
            if (Down && I<2 && Input.Grip && Held[I]==Target && GripModes[I]==2)
                Bone=ArmDrives[I].DownedGripBone;
            else if (Down && I<2 && Input.Grip && Equipment && Target.IsHuman())
            {
                // Weapon and skirt sockets can cover the actual torso surface.
                FName OriginalBody=Bone;
                Bone=n"None";
                TArray<FName> Back;
                Back.Add(n"pelvis"); Back.Add(n"spine_01"); Back.Add(n"spine_02"); Back.Add(n"spine_03");
                float Best=16.0f;
                for (FName Part : Back)
                {
                    if (Mesh.GetBoneIndex(Part)<0 || !Mesh.IsSimulatingPhysics(Part)) continue;
                    FVector OnBody;
                    float Distance=Mesh.GetClosestPointOnCollision(Input.Point,OnBody,Part);
                    if (Distance>=0.0f && Distance<Best) { Best=Distance; Bone=Part; }
                }
                if (Bone!=n"None") DownedGripRemaps+=1;
                else if (Input.Bone.ToString().ToLower().StartsWith("tassets_"))
                { Bone=OriginalBody; Equipment=false; }
            }
            else if (Down && I<2 && Input.Grip && Bone==n"None")
            {
                FVector Closest,Normal; FName Near; float32 Distance;
                if (Mesh.GetClosestPointOnPhysicsAsset(Input.Point,Closest,Normal,Near,Distance) &&
                    (Closest-Input.Point).SizeSquared()<16.0f*16.0f && Mesh.IsSimulatingPhysics(Near))
                { Bone=Near; if (Held[I]!=Target) DownedGripRemaps+=1; }
            }
            bool Physical = Bone != n"None";
            BodyTarget = Target.GetPathName();
            BodyBone = Bone;
            if (I < 2 && Input.Time >= (I == 0 ? NextBodySampleLeft : NextBodySampleRight))
            {
                FString State = Corpse ? "corpse" : (Down ? "defeated" : "standing");
                FString NativeState = NativeContact ? LiveRagdollStatus : "none";
                FString Sample = f"t={Input.Time} target={BodyTarget} state={State} contact_bone={Input.Bone} simulated_bone={Bone} native={NativeState} arm_drive={Arm} lean_submitted={Lean} grip={Input.Grip} pressure_cm={Pressure} xyz_cm={Input.Point.X},{Input.Point.Y},{Input.Point.Z}";
                if (I == 0) { BodyContactLeft = Sample; NextBodySampleLeft = Input.Time + 0.25f; }
                else { BodyContactRight = Sample; NextBodySampleRight = Input.Time + 0.25f; }
            }
            if (I < 2 && Held[I] == Target && GripModes[I] != (Physical ? 2 : 1)) ReleaseHand(I);

            if (Physical)
            {
                if (Input.Grip && I < 2)
                {
                    auto H = Handle(I);
                    if (Held[I] == Target && H.GetGrabbedComponent() != Mesh) ReleaseHand(I);
                    if (CarrySupport[I] && Held[I]==Target && Held[1-I]!=Target)
                    {
                        // Transfer torque to the remaining wrist at the material point already held.
                        // The original contact sample may now be far behind the moving ragdoll.
                        if (PhysicalAnchor) {Input.Point=TrackedAnchor;Bone=CarryAnchorBone[I];}
                        ReleaseHand(I);
                    }
                    if (Held[I] != Target)
                    {
                        if (Now < GripRetry[I]) { BodyStatus = "rigid_body_retry_wait"; continue; }
                        FVector GripPoint=Input.Point;
                        ArmDrives[I].DownedGripOffset=FVector::ZeroVector;
                        if (Down && !PhysicalAnchor)
                        {
                            FVector Surface,SurfaceNormal;
                            FName NearBone;
                            float32 Distance;
                            if (Equipment)
                            {
                                if (Mesh.GetClosestPointOnCollision(Input.Point,Surface,Bone)>0.0f) GripPoint=Surface;
                            }
                            else if (IsCarryTorso(Input.Bone) && IsCarryTorso(Bone) &&
                                Mesh.GetClosestPointOnCollision(Input.Point,Surface,Bone)>=0.0f &&
                                (Surface-Input.Point).SizeSquared()<=3.0f*3.0f)
                                GripPoint=Surface;
                            else if (Mesh.GetClosestPointOnPhysicsAsset(Input.Point,Surface,SurfaceNormal,NearBone,Distance) &&
                                (Surface-Input.Point).SizeSquared()<=16.0f*16.0f && Mesh.IsSimulatingPhysics(NearBone))
                            { Bone=NearBone; GripPoint=Surface; }
                            if ((Mesh.GetCenterOfMass(Bone)-GripPoint).SizeSquared()>32.0f*32.0f)
                            { BodyRejected+=1; BodyStatus="downed_grip_outside_body"; GripRetry[I]=Now+0.15f; continue; }
                            ArmDrives[I].DownedGripOffset=GripPoint-Input.Point;
                            ArmDrives[I].DownedGripBone=Bone;
                        }
                        if (Corpse && !PhysicalAnchor)
                        {
                            GripPoint=CorpseAnchor;
                            ArmDrives[I].DownedGripOffset=GripPoint-Input.Point;
                            ArmDrives[I].DownedGripBone=Bone;
                        }
                        if (NativeContact && !PhysicalAnchor)
                        {
                            FVector Surface;
                            float Distance=Mesh.GetClosestPointOnCollision(Input.Point,Surface,Bone);
                            if (Distance>0 && Distance<=16.0f) GripPoint=Surface;
                            else if (Distance!=0 || (Mesh.GetCenterOfMass(Bone)-Input.Point).SizeSquared()>35*35)
                            { BodyStatus="live_grip_outside_body";continue; }
                            ArmDrives[I].DownedGripOffset=GripPoint-Input.Point;
                            ArmDrives[I].DownedGripBone=Bone;
                        }
                        if (Corpse && Bone!=NAME_None && Mesh.IsBoneHiddenByName(Bone))
                        {
                            auto Cuts=UGothicVRBodyCuts::Get(Target);
                            if (IsValid(Cuts)) {
                                bool Removed=false;
                                for (auto Cut : Cuts.Joints) {
                                    if (GothicVRSeveredPart::Inside(Mesh,Bone,Cut)) {Removed=true;break;}
                                }
                                if (Removed) {BodyStatus="detached_grip_point";continue;}
                            }
                        }
                        if (PhysicalAnchor) ArmDrives[I].DownedGripBone=Bone;
                        if ((Down || Corpse || Target.HasGameplayTag(GameplayTag::State_Ragdoll)) &&
                            Target.IsHuman() && Mesh.IsSimulatingPhysics(n"head") &&
                            Bone.ToString().ToLower().StartsWith("face_") && Mesh.GetBoneIndex(n"face_C_jaw")>=0 &&
                            Mesh.BoneIsChildOf(Bone,n"head"))
                        {
                            // Keep the contact on the cheek or chin; carry load belongs to the skull.
                            Bone=n"head";
                            ArmDrives[I].DownedGripBone=Bone;
                        }
                        if (Corpse || Down || (!IsCarryTorso(Input.Bone) && !IsCarryLimb(Input.Bone)))
                        {
                            // Validate the final resolved collision body after every surface remap.
                            CarryGestures[I].Allowed=(Equipment && IsCarryTorso(Bone)) ||
                                CarryColliderAllowed(Input.Bone,Bone,CarryGestures[I].StrongPull);
                            // An unqualified grip may move this part locally. Whole-body lift and throw
                            // still require a torso grip or a verified pull on an actual limb.
                        }
                        bool TorsoTurn=Input.HasRotation && CarryGestures[I].Allowed &&
                            (IsCarryTorso(Input.Bone) || Equipment) && IsCarryTorso(Bone) && Mesh.IsSimulatingPhysics(n"pelvis");
                        if (TorsoTurn && Held[1-I]==Target && CarryTurn[1-I])
                        {
                            TorsoTurn=false;
                            CarrySupport[I]=true;
                            H.SetLinearStiffness(850.0f);
                            H.SetLinearDamping(105.0f);
                        }
                        if (TorsoTurn)
                        {
                            CarryAngle[I]=Input.ControllerRotation;
                            H.SetAngularStiffness(3600.0f);
                            H.SetAngularDamping(320.0f);
                            H.GrabComponentAtLocationWithRotation(Mesh,Bone,GripPoint,CarryAngle[I]);
                        }
                        else H.GrabComponentAtLocation(Mesh, Bone, GripPoint);
                        CarryTurn[I]=TorsoTurn;
                        // A request is not proof that Chaos created a grab constraint.
                        if (H.GetGrabbedComponent() != Mesh)
                        {
                            H.ReleaseComponent(); BodyStatus = "rigid_body_grab_rejected";
                            GripRetry[I] = Now + 0.5f; BodyRejected += 1; continue;
                        }
                        Held[I] = Target; GripModes[I] = 2; Grabs += 1; PhysicalGrabs += 1;
                        if (Corpse || Down || NativeContact)
                        {
                            auto Frame=Mesh.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
                            CarryAnchorBone[I]=Bone;
                            CarryAnchorOffset[I]=Frame.InverseTransformPosition(GripPoint)-Frame.InverseTransformPosition(Mesh.GetCenterOfMass(Bone));
                            ContactPoint=GripPoint;
                            PhysicalAnchor=true;
                        }
                        if (Arm || Down || Corpse) ArmDrives[I].HasHandleGoal = false;
                    }
                    FVector Desired=Input.Goal;
                    if (Down || Corpse || NativeContact) Desired+=ArmDrives[I].DownedGripOffset;
                    // The animated socket may stay in its old pose while Chaos already carries the body.
                    float Reach=PhysicalAnchor && !CarrySupport[I] && Desired.Z>ContactPoint.Z+20.0f ? 65.0f : 35.0f;
                    FVector Goal=ContactPoint+(Desired-ContactPoint).GetClampedToMaxSize(Reach);
                    if (HandStrength < 100.0f && !Corpse && !Down && NativeContact &&
                        Mesh.IsSimulatingPhysics(n"pelvis") && Goal.Z>Input.Point.Z)
                        Goal.Z=Input.Point.Z;
                    if (Arm || Down || Corpse)
                    {
                        FVector Last = ArmDrives[I].HasHandleGoal ? ArmDrives[I].HandleGoal : Input.Point;
                        FVector Step = Goal - Last;
                        float Rate = Step.SizeSquared() > 16.0f ? 48.0f : 22.0f;
                        if (Down || Corpse) { Rate = 22.0f; Step = Step.GetClampedToMaxSize(18.0f); }
                        Goal = Last;
                        if (Step.SizeSquared() > 0.0225f) Goal += Step * (1.0f - Math::Exp(-Rate * Delta));
                        ArmDrives[I].HandleGoal = Goal; ArmDrives[I].HasHandleGoal = true;
                    }
                    if (!CarryGestures[I].Allowed && !LocalLimb)
                    {
                        FVector Origin=CarryGestures[I].FirstPoint;
                        if ((ContactPoint-Origin).SizeSquared()>20.0f*20.0f) Goal=ContactPoint;
                        else Goal=Origin+(Goal-Origin).GetClampedToMaxSize(6.0f);
                    }
                    bool Obstructed=false;
                    if ((Down || Corpse || NativeContact || LocalLimb) && (Goal-ContactPoint).SizeSquared()>0.25f)
                    {
                        if (Down)
                            for (int J=0; J<DownedBodies.Num(); J++)
                            {
                                auto Body=DownedBodies[J];
                                if (Body.Target!=Target || !IsValid(Body.CrossedFloor) || Now>=Body.FloorUntil) continue;
                                FVector Offset=Goal-Body.FloorPoint;
                                float NormalGap=float(Offset.DotProduct(Body.FloorNormal));
                                if (NormalGap<2.5f && (Offset-Body.FloorNormal*NormalGap).SizeSquared()<40.0f*40.0f)
                                    Goal+=Body.FloorNormal*(2.5f-NormalGap);
                            }
                        FHitResult Wall;
                        if (GripPathBlocked(Target,ContactPoint,Goal,Down,Wall))
                        {
                            Obstructed=true;
                            FVector Normal=Wall.Normal.GetSafeNormal();
                            if (Wall.bStartPenetrating)
                            {
                                FVector Offset=Goal-ContactPoint;
                                Goal-=Normal*Math::Min(0.0f,Offset.DotProduct(Normal));
                            }
                            else Goal=Wall.Location+Normal*0.25f;
                            ArmDrives[I].HandleGoal=Goal;
                        }
                    }
                    if (CarrySupport[I])
                        Goal=ContactPoint+(Goal-ContactPoint).GetClampedToMaxSize(12.0f);
                    // A loaded single primary handle can reach equilibrium at its 35 cm travel limit.
                    // Increase its drive only while lifting a verified full body along a clear path.
                    bool Assist=(Down || Corpse || NativeContact) && HandStrength>=100.0f &&
                        CarryGestures[I].Allowed && !CarrySupport[I] && !Obstructed &&
                        PhysicalAnchor && Desired.Z-ContactPoint.Z>(CarryLiftAssist[I] ? 4.0f : 22.0f);
                    if (Assist!=CarryLiftAssist[I])
                    {
                        H.SetLinearStiffness(Assist ? 7800.0f : 2400.0f);
                        H.SetLinearDamping(Assist ? 340.0f : 180.0f);
                        CarryLiftAssist[I]=Assist;
                    }
                    if (Assist && (Held[1-I]!=Target || CarrySupport[1-I]))
                    {
                        // Supply part of the hanging load at the primary grip, leaving limbs under gravity.
                        // A second hand must not apply the same support force a second time.
                        if (CarryLoadKg[I]<=0)
                        {
                            float Load=0;
                            for (int J=0;J<Mesh.GetNumBones();J++)
                            {
                                FName Part=Mesh.GetBoneName(J);
                                if (Mesh.IsSimulatingPhysics(Part)) Load+=float(Mesh.GetBoneMass(Part));
                            }
                            CarryLoadKg[I]=Math::Clamp(Load,0.1f,200.0f);
                        }
                        float Error=float(Goal.Z-ContactPoint.Z);
                        float Rise=float(Mesh.GetPhysicsLinearVelocity(Bone).Z);
                        float Support=Math::Clamp((Error-3.0f)*42.0f-Rise*3.0f,0.0f,800.0f);
                        if (Support>0) Mesh.AddForceAtLocation(FVector(0,0,CarryLoadKg[I]*Support),ContactPoint,Bone);
                    }
                    H.SetTargetLocation(Goal);
                    if (CarryTurn[I] && Input.HasRotation)
                    {
                        CarryAngle[I]=Math::RInterpConstantTo(CarryAngle[I],Input.ControllerRotation,
                            Math::Clamp(Delta,0.0f,0.05f),200.0f);
                        H.SetTargetRotation(CarryAngle[I]);
                    }
                    BodyStatus = "native_rigid_body_grab";
                }
                else
                {
                    FVector ContactVelocity = Input.Velocity.GetClampedToMaxSize(160.0f);
                    float Approach = Math::Max(0.0f, -ContactVelocity.DotProduct(Input.Normal));
                    FVector Force = -Input.Normal * (Approach * 260.0f + Pressure * 1200.0f);
                    Mesh.AddForceAtLocation((Force * StrengthScale).GetClampedToMaxSize(95000.0f), Input.Point, Bone);
                    PushFrames += 1; BodyStatus = "native_rigid_body_push";
                }
            }
            else
            {
                if (Down)
                {
                    if (Input.Grip) { Held[I]=Target; GripModes[I]=1; GripTime[I]=Now; }
                    BodyStatus = "downed_ground_contact"; continue;
                }
                if (NativeContact || Target.HasGameplayTag(GameplayTag::State_Ragdoll))
                {
                    if (I < 2) ReleaseHand(I);
                    BodyStatus = "awaiting_native_physics"; continue;
                }
                auto Movement = Target.GetGothicMovementComponent();
                // No synthetic ragdoll on corpses without active native bodies.
                if (Corpse || Target.IsDefeated() || !IsValid(Movement))
                {
                    if (I < 2) ReleaseHand(I);
                    BodyStatus = "no_active_physics_body"; BodyRejected += 1; continue;
                }

                if (Input.Grip && !Target.IsSitting() && !QueueBodyMotion(Target, Movement, Input, Pressure))
                {
                    if (I < 2) ReleaseHand(I);
                    continue;
                }
                if (Input.Grip && Held[I] != Target) { Held[I] = Target; GripModes[I] = 1; Grabs += 1; }
                if (!Input.Grip) PushFrames += 1;
            }
            if (I < 2)
            {
                if (Input.Grip && Held[I] == Target) GripTime[I] = Now;
            }
        }
    }

    UPROPERTY() TMap<AItemVisualWorld,bool> PendingOreSight;
    UFUNCTION(BlueprintCallable)
    void NotifyVROreReleased(AItemVisualWorld Item)
    {
        if (GothicVROreSight::IsOre(Item) && Item.World==World) PendingOreSight.Add(Item,true);
    }
    UFUNCTION(BlueprintCallable)
    void NotifyVROreGrabbed(AItemVisualWorld Item)
    {
        if (GothicVROreSight::IsOre(Item) && Item.World==World) PendingOreSight.Add(Item,false);
    }
    UPROPERTY() UInventoryMain ActionInventoryPage;
    UPROPERTY() UInventorySlotData ActionInventoryRow;
    int ActionInventoryIndex;
    bool ActionInventoryDrop;
    bool ActionInventoryPausedTick;
    float ActionInventoryDeadline;
    int ActionInventoryResult;
    UFUNCTION(BlueprintCallable)
    int GetVRInventoryActionResult() const { return ActionInventoryResult; }

    bool IsVRActionPage(UInventoryMain Page)
    {
        return IsValid(Hero) && IsValid(Page) && Page.GetOwningPlayerPawn()==Hero &&
            Page.GetInventoryOpenedState()==EInventoryOpenedStates::Default && Page.IsVisible() && Page.GetIsEnabled() &&
            IsValid(Page.TileView_Items) && Page.TileView_Items.IsVisible() && Page.TileView_Items.GetIsEnabled() &&
            !Page.IsWearableEquipmentMode() && !IsValid(VRLutePicker) && !LutePickerPending;
    }

    bool CanUseInventoryPage(UInventoryMain Page,UInventorySlotData Row,int Index)
    {
        return IsVRActionPage(Page) && IsValid(Row) && !Row.m_IsEmpty && Row.m_Amount>0 &&
            Index>=0 && Index<Page.TileView_Items.GetNumItems() && Page.TileView_Items.GetItemAt(Index)==Row;
    }

    int ActionInventoryPos;
    int ActionInventoryAmount;
    EInventoryTypes ActionInventoryKind;
    EInventoryFilterTypes ActionInventoryFilter;
    FString ActionInventoryName;
    FSoftObjectPath ActionInventoryIcon;

    bool IsRequestedInventoryRow(UInventorySlotData Row) const
    {
        return IsValid(Row) && !Row.m_IsEmpty && Row.m_Pos==ActionInventoryPos &&
            Row.m_InventoryType==ActionInventoryKind && Row.m_Amount==ActionInventoryAmount &&
            Row.m_IconPath.ToSoftObjectPath()==ActionInventoryIcon && Row.m_Name.ToString()==ActionInventoryName;
    }

    UFUNCTION(BlueprintCallable)
    int GetVRDocumentRowId(UInventoryMain Page,UInventorySlotData Row,int Index)
    {
        if (!CanUseInventoryPage(Page,Row,Index)) return -1;
        auto Bridge=UGothicVRInventoryBridge.GetDefaultObject();
        if (Bridge.GetVRExtraRow(Row)==UItWr_VRPainting::StaticClass())
            return Bridge.GetVRExtraRowId(Page,Row,UItWr_VRPainting::StaticClass());
        auto Container=DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Container)) return -1;
        UItemDefinition Found=nullptr;
        TArray<int> Ids;
        const auto& Entries=Container.GetItemsInConst(Row.m_InventoryType);
        for (int I=0;I<Entries.Num();I++) {
            const auto& Entry=Entries[I];
            if (Entry.m_SlotData.m_ItemDefinition==nullptr || Entry.m_SlotData.m_ItemCount!=Row.m_Amount) continue;
            auto Item=Cast<UItemDefinition>(Entry.m_SlotData.m_ItemDefinition.GetDefaultObject());
            if (!IsValid(Item) || Item.m_Icon.ToSoftObjectPath()!=Row.m_IconPath.ToSoftObjectPath() ||
                Item.m_Name.ToString()!=Row.m_Name.ToString()) continue;
            if (!IsValid(Cast<UWritingDefinition>(Item)) && !IsValid(Cast<UItWr_VRPainting>(Item)) &&
                Item.Class!=UItMi_Inscription_Parchment::StaticClass() &&
                !Item.GetItemType().MatchesTag(GameplayTag::Item_Writing)) return -1;
            if (IsValid(Found) && Found!=Item) return -1;
            Found=Item;Ids.Add(Entry.m_Id);
        }
        if (Ids.Num()==1) return Ids[0];
        if (Ids.IsEmpty()) return -1;
        int Rank=-1,Shown=0;
        for(int J=0;J<Page.TileView_Items.GetNumItems();J++){
            auto Other=Cast<UInventorySlotData>(Page.TileView_Items.GetItemAt(J));
            if (!IsValid(Other) || Other.m_IsEmpty || Other.m_InventoryType!=Row.m_InventoryType ||
                Other.m_Amount!=Row.m_Amount || Other.m_IconPath.ToSoftObjectPath()!=Row.m_IconPath.ToSoftObjectPath() ||
                Other.m_Name.ToString()!=Row.m_Name.ToString()) continue;
            if (Other==Row) Rank=Shown;
            Shown++;
        }
        if (Shown!=Ids.Num() || Rank<0) return -1;
        Ids.Sort();
        return Ids[Rank];
    }

    UFUNCTION(BlueprintCallable)
    TSubclassOf<UItemDefinition> GetVRDocumentDefinition(UInventorySlotData Row,int EntryId)
    {
        if (!IsValid(Hero) || !IsValid(Row) || Row.m_IsEmpty || EntryId<0) return nullptr;
        auto Container=DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Container)) return nullptr;
        const auto& Entries=Container.GetItemsInConst(Row.m_InventoryType);
        for (int I=0;I<Entries.Num();I++) {
            const auto& Entry=Entries[I];
            if (Entry.m_Id==EntryId && Entry.m_SlotData.m_ItemCount==Row.m_Amount)
                return Entry.m_SlotData.m_ItemDefinition;
        }
        return nullptr;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRInventoryAction(UInventoryMain Page, UInventorySlotData Row, int Index, bool Drop)
    {
        if (IsValid(ActionInventoryPage) || !CanUseInventoryPage(Page,Row,Index)) return false;
        ActionInventoryPage=Page;ActionInventoryRow=Row;ActionInventoryIndex=Index;ActionInventoryDrop=Drop;
        ActionInventoryPos=Row.m_Pos;ActionInventoryKind=Row.m_InventoryType;
        ActionInventoryAmount=Row.m_Amount;ActionInventoryFilter=Page.ActivatedFilter;
        ActionInventoryName=Row.m_Name.ToString();ActionInventoryIcon=Row.m_IconPath.ToSoftObjectPath();
        ActionInventoryResult=1;
        // First-use Slate/UEVR work can postpone the next game Tick by more
        // than 800 ms. Context, filter, position and contents are revalidated.
        ActionInventoryDeadline=Gameplay::GetRealTimeSeconds()+4.0f;
        ActionInventoryPausedTick=!GetTickableWhenPaused();
        if (ActionInventoryPausedTick) SetTickableWhenPaused(true);
        return true;
    }

    void CommitVRInventoryAction()
    {
        auto Page=ActionInventoryPage;
        auto Row=ActionInventoryRow;
        ActionInventoryPage=nullptr;ActionInventoryRow=nullptr;
        if (ActionInventoryPausedTick) SetTickableWhenPaused(false);
        ActionInventoryPausedTick=false;
        if (Gameplay::GetRealTimeSeconds()>ActionInventoryDeadline) {ActionInventoryResult=2;return;}
        ActionInventoryResult=3;
        if (!IsVRActionPage(Page) || Page.ActivatedFilter!=ActionInventoryFilter) return;
        auto View=Page.TileView_Items;
        int Index=ActionInventoryIndex;
        ActionInventoryResult=8;
        if (Index<0 || Index>=View.GetNumItems()) return;
        if (IsValid(Row)) {
            int PreviousIndex=View.GetIndexForItem(Row);
            if (PreviousIndex>=0 && PreviousIndex!=Index) return;
        }
        // Gothic recreates row UObjects on refresh. Only rebind the same slot
        // at the same position in the same filter, with all displayed data intact.
        Row=Cast<UInventorySlotData>(View.GetItemAt(Index));
        if (!IsRequestedInventoryRow(Row)) return;
        if (View.GetCurrentIndex()!=Index) View.SetCurrentIndex(Index);
        View.SelectItem(Row);
        // In mouse mode hover and pad selection are separate. The right-hand ray
        // owns this press; point the stock handler at its exact row before use.
        if (View.GetHoveredOrSelectedItem()!=Row) {
            View.ClearHoverItem();
            View.SetCurrentIndex(Index);
        }
        ActionInventoryResult=9;
        Row=Cast<UInventorySlotData>(View.GetItemAt(Index));
        if (!IsRequestedInventoryRow(Row)) return;
        auto Selected=View.GetHoveredOrSelectedItem();
        if (IsValid(Selected) ? Selected!=Row : View.GetCurrentIndex()!=Index) return;
        // The native use handler reads the last clicked inventory row. A hover
        // moves the TileView selection without updating this independent value.
        Page.LastItemClicked=Row.m_Pos;
        if (ActionInventoryDrop)
        {
            auto Container=DataModule::GetContainerDataModule(Hero);
            ActionInventoryResult=10;
            if (!IsValid(Container) || Page.GetItemInventoryTypeByPos(Row.m_Pos)!=Row.m_InventoryType) return;
            ActionInventoryResult=4;
            UItemDefinition Match=nullptr;
            // Row.m_Pos identifies the displayed row. It can differ from the
            // bag entry ID after sorting, even on the unfiltered inventory page.
            for (const auto& Entry : Container.GetItemsInConst(Row.m_InventoryType))
            {
                if (Entry.m_SlotData.m_ItemCount!=Row.m_Amount || Entry.m_SlotData.m_ItemDefinition==nullptr) continue;
                auto Item=Cast<UItemDefinition>(Entry.m_SlotData.m_ItemDefinition.GetDefaultObject());
                if (!IsValid(Item) || Item.m_Icon.ToSoftObjectPath()!=Row.m_IconPath.ToSoftObjectPath() ||
                    Item.m_Name.ToString()!=Row.m_Name.ToString()) continue;
                if (IsValid(Match) && Match!=Item) return;
                Match=Item;
            }
            if (!IsValid(Match)) return;
            ActionInventoryResult=5;
            if (!Match.HasItemSpec(GameplayTag::Item_Property_NonDroppable) &&
                !Match.HasItemSpec(GameplayTag::Item_Property_NonDroppableOnlyDrop)) {
                Page.ExecuteDropItem(1);ActionInventoryResult=6;
            }
        }
        else if (IsCorristoRobeRow(Row))
        {
            // The ordinary Use callback skips the wearable picker. Dispatch
            // the selected tile and confirm only the single armor destination.
            Page.ClickCurrentItem();
            if (IsValid(Page) && Page.IsWearableEquipmentMode())
                Page.StopWearableEquipMode(0, EInventoryTypes::ArmorSlot, true);
            ActionInventoryResult=7;
        }
        else {Page.InputReceivedUse();ActionInventoryResult=7;}
    }

    bool IsCorristoRobeRow(UInventorySlotData Row)
    {
        if (Row.m_InventoryType!=EInventoryTypes::MainContainer || Row.m_Amount!=1 || !Row.m_CanBeUsedByPlayer)
            return false;
        auto Type=UClass::FindClassFromName(n"UAL_OC_KDF_Corristo_402");
        if (!IsValid(Type) || !Type.IsChildOf(UArmorDefinition::StaticClass())) return false;
        auto Robe=Cast<UArmorDefinition>(Type.GetDefaultObject());
        if (!IsValid(Robe) || Row.m_Name.ToString()!=Robe.m_Name.ToString() ||
            Row.m_IconPath.ToSoftObjectPath()!=Robe.m_Icon.ToSoftObjectPath()) return false;
        auto Bag=DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Bag)) return false;
        for (const auto& Entry : Bag.GetItemsInConst(EInventoryTypes::MainContainer))
        {
            if (Entry.m_SlotData.m_ItemDefinition.Get()==Type && Entry.m_SlotData.m_ItemCount==1)
                return true;
        }
        return false;
    }

    UPROPERTY() UInventoryMain LuteInventoryPage;
    UPROPERTY() UQuickSlotBase VRLutePicker;
    bool LutePickerPending = false;
    bool LutePickerClose = false;
    bool LutePickerPausedTick = false;
    UPROPERTY() TSubclassOf<UItemDefinition> PickerDefinition;
    int LutePickerSource;
    int LutePickerId;
    float LutePickerDeadline;

    UFUNCTION(BlueprintCallable)
    bool RequestVRLutePicker(UInventoryMain Page, int SourceType, int SourceId, bool Pipe = false)
    {
        return RequestVRQuickItemPicker(Page, SourceType, SourceId, Pipe ? UItMi_VRWaterPipe::StaticClass() : UItMi_Lute::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    bool RequestVRQuickItemPicker(UInventoryMain Page, int SourceType, int SourceId, TSubclassOf<UItemDefinition> Definition)
    {
        if (!OwnerWorldAvailable() || !IsValid(Page) || !Page.IsVisible() || Page.GetOwningPlayerPawn() != Hero ||
            !IsValid(Page.TileView_Items) || !Page.TileView_Items.IsVisible() || IsValid(VRLutePicker) || LutePickerPending) return false;
        auto From = UGothicVRInventoryBridge.GetDefaultObject().GetVRQuickItemAddress(Hero, SourceType, SourceId, Definition);
        if (From.X < 0) return false;
        PickerDefinition = Definition;
        LuteInventoryPage = Page;
        LutePickerSource = From.X;
        LutePickerId = From.Y;
        LutePickerDeadline = Gameplay::GetRealTimeSeconds() + 0.5f;
        LutePickerPending = true;
        LutePickerClose = false;
        LutePickerPausedTick = !GetTickableWhenPaused();
        if (LutePickerPausedTick) SetTickableWhenPaused(true);
        return true;
    }

    UFUNCTION(BlueprintCallable)
    void DismissVRLutePicker()
    {
        LutePickerClose = true;
    }

    void ReleaseLutePicker()
    {
        if (IsValid(VRLutePicker) && LuteSlotEditor == VRLutePicker) CancelVRLuteSlot();
        if (IsValid(VRLutePicker)) VRLutePicker.RemoveFromParent();
        VRLutePicker = nullptr;
        LuteInventoryPage = nullptr;
        LutePickerPending = false;
        LutePickerClose = false;
        if (LutePickerPausedTick) SetTickableWhenPaused(false);
        LutePickerPausedTick = false;
    }

    void UpdateLutePicker()
    {
        auto Page = LuteInventoryPage;
        if (LutePickerClose || !OwnerWorldAvailable() || !IsValid(Page) || Page.GetOwningPlayerPawn() != Hero ||
            !Page.IsVisible() || !IsValid(Page.TileView_Items) || !Page.TileView_Items.IsVisible())
        {
            ReleaseLutePicker();
            return;
        }
        if (!LutePickerPending) return;
        LutePickerPending = false;
        auto From = UGothicVRInventoryBridge.GetDefaultObject().GetVRQuickItemAddress(Hero, LutePickerSource, LutePickerId, PickerDefinition);
        if (From.X < 0 || Gameplay::GetRealTimeSeconds() > LutePickerDeadline) { ReleaseLutePicker(); return; }
        // The game's HUD keeps a second hotbar for exploration. Own a dedicated
        // editor so closing the inventory can never detach that HUD widget.
        auto Type = System::LoadClassAsset_Blocking(TSoftClassPtr<UObject>(FSoftObjectPath("/Game/UI/QuickSlot/W_Hotbar.W_Hotbar_C")));
        if (Type == nullptr) { ReleaseLutePicker(); return; }
        VRLutePicker = Cast<UQuickSlotBase>(WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(Type), Page.GetOwningPlayer()));
        if (!IsValid(VRLutePicker)) { ReleaseLutePicker(); return; }
        VRLutePicker.AddToViewport(110);
        VRLutePicker.Initialization(EHUDQuickSlotOpenedFromPriorityState::Inventory);
        VRLutePicker.ReceiveInventoryItemClicked(From.Y, EInventoryTypes(From.X));
        if (!VRLutePicker.IsInViewport() || !VRLutePicker.IsVisible() || int(VRLutePicker.GetOpenedFromState()) != 4)
            ReleaseLutePicker();
    }

    UPROPERTY() UQuickSlotBase LuteSlotEditor;
    UPROPERTY() TSubclassOf<UItemDefinition> SlotDefinition;
    UPROPERTY() TSubclassOf<UItemDefinition> SlotPrevious;
    int SlotPreviousCount = 0;
    int LuteSourceType;
    int LuteSourceId;
    int LuteTargetId;
    int LuteEditorPosition;
    float LuteSlotDeadline;
    bool LuteEnabledPausedTick = false;

    UFUNCTION(BlueprintCallable)
    void CancelVRLuteSlot()
    {
        LuteSlotEditor = nullptr;
        if (LuteEnabledPausedTick) SetTickableWhenPaused(false);
        LuteEnabledPausedTick = false;
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRLuteSlot(UQuickSlotBase Editor, int SourceType, int SourceId, int TargetId, int EditorPosition, bool Pipe = false)
    {
        return QueueVRQuickItemSlot(Editor, SourceType, SourceId, TargetId, EditorPosition, Pipe ? UItMi_VRWaterPipe::StaticClass() : UItMi_Lute::StaticClass());
    }

    UFUNCTION(BlueprintCallable)
    bool QueueVRQuickItemSlot(UQuickSlotBase Editor, int SourceType, int SourceId, int TargetId, int EditorPosition, TSubclassOf<UItemDefinition> Definition, TSubclassOf<UItemDefinition> Previous = nullptr, int PreviousCount = 0)
    {
        if (IsValid(LuteSlotEditor) || !IsValid(Editor) || !IsValid(Hero) ||
            Editor.GetOwningPlayerPawn() != Hero || SourceId < 0 || TargetId < 0 || TargetId > 7 ||
            EditorPosition < 0 || EditorPosition > 9 || !Editor.IsVisible() ||
            int(Editor.GetOpenedFromState()) != 4 || !Editor.IsSlotActive(EditorPosition)) return false;
        if (Definition == nullptr || (Editor == VRLutePicker && PickerDefinition != Definition)) return false;
        if (Definition != UItMi_Lute::StaticClass() && (Editor != VRLutePicker || EditorPosition != TargetId + 2 ||
            LutePickerSource != SourceType || LutePickerId != SourceId)) return false;
        auto Bridge = UGothicVRInventoryBridge.GetDefaultObject();
        if (Previous == Definition || (Previous != nullptr && (Editor != VRLutePicker || EditorPosition != TargetId + 2)) ||
            Bridge.GetSlotItem(Hero, 5, TargetId) != Previous || Bridge.GetVRQuickSlotCount(Hero, TargetId) != PreviousCount) return false;
        SlotPrevious = Previous;
        SlotPreviousCount = PreviousCount;
        SlotDefinition = Definition;
        LuteSlotEditor = Editor;
        LuteSourceType = SourceType;
        LuteSourceId = SourceId;
        LuteTargetId = TargetId;
        LuteEditorPosition = EditorPosition;
        LuteSlotDeadline = Gameplay::GetRealTimeSeconds() + 0.35f;
        LuteEnabledPausedTick = !GetTickableWhenPaused();
        if (LuteEnabledPausedTick) SetTickableWhenPaused(true);
        return true;
    }

    void CommitLuteSlot()
    {
        auto Editor = LuteSlotEditor;
        CancelVRLuteSlot();
        if (!OwnerWorldAvailable() || !IsValid(Editor) || Editor.GetOwningPlayerPawn() != Hero ||
            !Hero.HasAuthority() || Gameplay::GetRealTimeSeconds() > LuteSlotDeadline || !Editor.IsVisible() ||
            int(Editor.GetOpenedFromState()) != 4 || !Editor.IsSlotActive(LuteEditorPosition)) return;
        auto Bridge = UGothicVRInventoryBridge.GetDefaultObject();
        auto From = Bridge.GetVRQuickItemAddress(Hero, LuteSourceType, LuteSourceId, SlotDefinition);
        if (From.X != LuteSourceType || From.Y != LuteSourceId ||
            Bridge.GetSlotItem(Hero, 5, LuteTargetId) != SlotPrevious || Bridge.GetVRQuickSlotCount(Hero, LuteTargetId) != SlotPreviousCount) return;
        auto Container = DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Container)) return;

        int BagId = 0;
        if (SlotPrevious != nullptr)
        {
            // Reserve a free bag ID. Gothic moves the real stack with its payload.
            const auto& Contents = Container.GetItemsInConst(EInventoryTypes::MainContainer);
            for (int I = 0; I < Contents.Num(); I++) BagId = Math::Max(BagId, Contents[I].m_Id + 1);
            Container.Multicast_MoveItemTo(LuteTargetId, EInventoryTypes::QuickItems, BagId, EInventoryTypes::MainContainer, false);
            if (Bridge.GetSlotItem(Hero, 5, LuteTargetId) != nullptr) return;
        }
        auto Current = Bridge.GetVRQuickItemAddress(Hero, From.X, From.Y, SlotDefinition);
        if (Current.X == From.X && Current.Y == From.Y)
            Container.Multicast_MoveItemTo(From.Y, EInventoryTypes(From.X), LuteTargetId, EInventoryTypes::QuickItems, false);
        if (SlotPrevious == nullptr || Bridge.GetSlotItem(Hero, 5, LuteTargetId) != nullptr) return;
        bool CanRestore = false;
        const auto& Bag = Container.GetItemsInConst(EInventoryTypes::MainContainer);
        for (int I = 0; I < Bag.Num(); I++)
            if (Bag[I].m_Id == BagId && Bag[I].m_SlotData.m_ItemDefinition == SlotPrevious && Bag[I].m_SlotData.m_ItemCount == SlotPreviousCount)
            {
                CanRestore = true;
                break;
            }
        if (CanRestore) Container.Multicast_MoveItemTo(BagId, EInventoryTypes::MainContainer, LuteTargetId, EInventoryTypes::QuickItems, false);
    }

    UFUNCTION(BlueprintOverride)
    void Tick(float DeltaSeconds)
    {
        if (TravelPreviousFPS>=0 && (!Enabled || !OwnerWorldAvailable() || Gameplay::GetRealTimeSeconds()>TravelDeadline ||
            !Hero.HasGameplayTag(GameplayTag::State_Flying) || !Hero.HasGameplayTag(GameplayTag::State_LaunchingSpell)))
            RestoreTravelFPS();
        if (VROwnsQuickSlots != FlatShortcuts.Active)
        {
            if (VROwnsQuickSlots) FlatShortcuts.Enable();
            else FlatShortcuts.Restore();
        }
        if(IsValid(HandDocument)){UpdateHandDocument();if(DocumentPausedTick && Gameplay::IsGamePaused())return;}
        if (!PendingOreSight.IsEmpty()) {
            for (auto Pair : PendingOreSight) {
                if (IsValid(Pair.Key) && Pair.Key.World==World) GothicVROreSight::Update(Pair.Key,Pair.Value);
            }
            PendingOreSight.Empty();
        }
        if (!RisingWake.Paid.IsEmpty()) RisingWake.Tick();
        if (ActionInventoryPausedTick || IsValid(ActionInventoryPage))
        {
            bool InventoryOnly=ActionInventoryPausedTick && Gameplay::IsGamePaused();
            CommitVRInventoryAction();
            if (InventoryOnly) return;
        }
        bool PickerOnly = LutePickerPausedTick && Gameplay::IsGamePaused();
        if (LutePickerPending || LutePickerPausedTick || IsValid(VRLutePicker)) UpdateLutePicker();
        if (LuteEnabledPausedTick || IsValid(LuteSlotEditor))
        {
            bool OnlyLute = LuteEnabledPausedTick && Gameplay::IsGamePaused();
            CommitLuteSlot();
            if (OnlyLute) return;
        }
        if (PickerOnly) return;
        FurniturePose = false;
        VRBedPose = false;
        VRSeated = false;
        InteractionOwnsMovement = false;
        DownedPose = false;
        if (!OwnerWorldAvailable())
        {
            VRLocomotion.Reset(this,false);
            GroundTorches.Empty();
            StationScreenOwner = nullptr;
            StationScreenMontage = nullptr;
            StationScreenResult = 0;
            WeaponUnequip = nullptr;
            WeaponCommand = 0;
            VRFistsDrawn = false;
            ConsumeSwampweedSampleAt = -1.0f;
            if (ConsumeStatus == 0) ClearConsumeRequest();
            CleanupOnRebind = true;
            return;
        }
        if (CleanupOnRebind)
        {
            StationScreenResult = 0;
            StationScreenOwner = nullptr;
            StationScreenMontage = nullptr;
            CleanupOnRebind = false;
            // Restore only after the owner is valid in this world again.
            Enabled = false;
            WheelMovement = false;
            SuspendOwner();
            OwnerSuspended = true;
            return;
        }
        TickDistantFires();
        GroundTorchTick();
        TickStationScreen();
        // The bed menu can suppress combat input while the interaction is still active.
        bool CurrentHero = !Hero.IsDead() && IsValid(Hero.CharacterState) && GetGameTimeSinceCreation() - Heartbeat < 0.3f;
        if (CurrentHero)
        {
            VRSeated = Hero.CharacterState.HasGameplayTag(GameplayTag::Action_Interact_Sit);
            VRBedPose = Hero.CharacterState.HasGameplayTag(GameplayTag::Action_Bed);
            FurniturePose = VRSeated || VRBedPose ||
                Hero.CharacterState.HasGameplayTag(GameplayTag::Action_Crafting) ||
                Hero.CharacterState.HasGameplayTag(GameplayTag::Action_Open_Door) ||
                Hero.CharacterState.HasGameplayTag(GameplayTag::Action_Open_Container);
            DownedPose = Hero.IsDefeated() || Hero.HasGameplayTag(GameplayTag::State_Ragdoll);
            InteractionOwnsMovement = FurniturePose || DownedPose || Hero.CharacterState.IsDoingAnyInteraction();
        }
        if (!Ready())
        {
            WeaponUnequip = nullptr;
            WeaponCommand = 0;
            VRFistsDrawn = false;
            if (!OwnerSuspended) SuspendOwner();
            OwnerSuspended = true;
            // A real menu or a lost heartbeat can follow a wheel without resuming the owner.
            bool MotionPending = VRLocomotion.NeedsTick() || VRRolling;
            if (MotionPending || VRLocomotion.SprintHeld)
            {
                if (!WheelMovement || !CurrentHero || InteractionOwnsMovement || Gameplay::IsGamePaused())
                    VRLocomotion.Reset(this,true);
                else if (MotionPending) VRLocomotion.Tick(this);
            }
            return;
        }
        OwnerSuspended = false;
        if (VRLocomotion.NeedsTick() || VRRolling) VRLocomotion.Tick(this);
        if (PendingWorldUse!=nullptr) CommitVRWorldUse();
        GothicVRPortablePipe::Tick(this);
        GothicVREaselPrompt::Tick(this,CanvasPrompt);
        if (IsValid(PendingPipeUse))
        {
            auto Station=PendingPipeUse;
            PendingPipeUse=nullptr;
            auto ASC=Hero.GetGothicAbilitySystemComponent();
            if (IsValid(ASC) && GothicVRPortablePipe::Focus(Hero)==Station)
                ASC.TryActivateAbilityByClass(UGameplayAbilityInteract::StaticClass());
        }
        if (IsValid(PendingPipePuff)) ApplyPipePuff();
        if (!WorldTheftsPending.IsEmpty() || !WorldStowsPending.IsEmpty() || !WorldDropsPending.IsEmpty()) WorldTheftTick();
        if (!SeenWorldThefts.IsEmpty()) WorldTheftWitnessTick();
        if (LuteAudience.Requested || !LuteAudience.Listeners.IsEmpty() || LuteAudience.TriedAsset)
            LuteAudience.Tick(Hero, GetGameTimeSinceCreation(), DeltaSeconds);
        UpdateWeaponToggle();
        auto ChainBridge = UGothicVRInventoryBridge.GetDefaultObject();
        if (ChainBridge.VRChainOwner == Hero) SampleVRChainFocus(ChainBridge);
        if (FocusNameRequest != 0) ResolveFocusName();
        LocalWood.Tick(Hero, GetGameTimeSinceCreation(), this);
        BowReleaseTick();
        if (VRCrossbow.Phase != 0 || !VRCrossbow.Flying.IsEmpty() || IsValid(VRCrossbow.FastMontage))
            VRCrossbow.Tick(Hero, GetGameTimeSinceCreation(), InteractionOwnsMovement || Hero.IsDefeated() || Hero.IsInConversation());
        TorchContactTick();
        ObserveCombatVoices();
        if (VRWarmStage<11) WarmContactAssets(GetGameTimeSinceCreation(),DeltaSeconds);
        ConsumptionTick();
        if (ConsumeSwampweedSampleAt >= 0.0f && GetGameTimeSinceCreation() >= ConsumeSwampweedSampleAt)
        {
            ConsumeSwampweedSampleAt = -1.0f;
            ConsumeSwampweedAfter = GetVRSwampweedLevel();
        }
        float Delta = Math::Clamp(DeltaSeconds, 0.0f, 0.05f);
        if (GrassPending)
        {
            GrassPending = false;
            if (Ready() && IsValid(GrassController) && GrassController.GetWorld() == GetWorld() && IsValid(GrassData))
            {
                if (GrassTickMarker.IsBound())
                {
                    GrassDispatchWindow = true;
                    GrassMarkerRuns += 1;
                    GrassTickMarker.ExecuteIfBound();
                    GrassDispatchWindow = false;
                    if (GrassAcknowledged == GrassRequests) GrassDispatches += 1;
                }
            }
        }
        if (ImpactPending)
        {
            ImpactPending = false;
            if (Ready() && IsValid(EnvironmentHit.Component) && IsValid(EnvironmentHit.GetPhysMaterial()) &&
                IsValid(EnvironmentHit.Component.Owner) && EnvironmentHit.Component.Owner.GetWorld() == GetWorld() &&
                IsValid(Hero.GetFXComponent()) && IsValid(Hero.CarryComponent) && IsValid(Hero.CarryComponent.ItemVisual) &&
                IsValid(Hero.CarryComponent.EquippedItemDefinition))
            {
                LastImpact = GetGameTimeSinceCreation();
                // The deflected definition sets both FMOD switches (source weapon and
                // target material) and inherits the surface particle selection.
                TSoftObjectPtr<UFMODEvent> Sound;
                Hero.GetFXComponent().PlayEffectWithHitResult(GameplayTag::FX_Attack_Hit_Environment_Deflected, EnvironmentHit, Sound);
                WorldImpactCalls += 1;
            }
        }
        if (Ready())
        {
            float Now = GetGameTimeSinceCreation();
            if (Now >= NextStrengthSample)
            {
                float Strength = Math::Max(0.0f, Hero.CharacterState.GetStrengthAttribute(10.0f));
                HandStrength = Strength;
                StrengthScale = 0.86f + 0.014f * Strength;
                NextStrengthSample = Now + 0.25f;
            }
            WarmTime += Delta;
            if (WarmTime >= 1.0f)
            {
                WarmTime = 0.0f;
                PrepareVRFinishingVariant();
                WarmRecovery();
                for (int I = BowFlights.Num() - 1; I >= 0; I--)
                    if (BowFlights[I].Expires < Now || !IsValid(BowFlights[I].Arrow)) BowFlights.RemoveAt(I);
            }
            auto Movement = Hero.GetGothicMovementComponent();
            if (Now >= WaterProbeTime)
            {
                WaterDiving = Hero.IsDiving();
                SwimmingPose = WaterDiving || Hero.IsSwimming();
                float WaterDepth = IsValid(Movement) ? Movement.GetWaterDepth() : 0.0f;
                Wet = SwimmingPose || WaterDepth > 5.0f;
                HasWadingSurface = !SwimmingPose && Wet && IsValid(Movement) && IsValid(Hero.CapsuleComponent) &&
                    WaterDepth <= Movement.GetWalkToSwimHeight() + 12.0f;
                if (HasWadingSurface)
                    WadingSurfaceZ = Hero.CapsuleComponent.GetWorldLocation().Z - Hero.CapsuleComponent.GetScaledCapsuleHalfHeight() + WaterDepth;
                WaterProbeTime = Now + (Wet ? 0.05f : 0.18f);
            }
            if (!SwimmingPose || !IsValid(Movement) || Now - SwimTime >= 0.15f ||
                Hero.IsDefeated() || Hero.HasGameplayTag(GameplayTag::State_Ragdoll))
            {
                HasSwimFloor = false;
                NextSwimFloorSample = Now;
            }
            else if (Now >= NextSwimFloorSample)
            {
                FFindFloorResult Bottom;
                Movement.FindFloor(Hero.GetActorLocation(), Bottom);
                HasSwimFloor = Bottom.bBlockingHit && Bottom.bWalkableFloor && !Bottom.HitResult.bStartPenetrating &&
                    Bottom.HitResult.ImpactNormal.Z >= 0.65f;
                CapsuleOnSwimFloor = HasSwimFloor && (Bottom.bLineTrace ? Bottom.LineDist : Bottom.FloorDist) <= 3.0f;
                if (HasSwimFloor)
                {
                    SwimFloorPoint = FVector(Bottom.HitResult.ImpactPoint.X, Bottom.HitResult.ImpactPoint.Y, Bottom.HitResult.ImpactPoint.Z);
                    SwimFloorNormal = FVector(Bottom.HitResult.ImpactNormal.X, Bottom.HitResult.ImpactNormal.Y, Bottom.HitResult.ImpactNormal.Z);
                }
                NextSwimFloorSample = Now + 0.10f;
            }
            if (IsValid(Movement) && SwimmingPose && Now - SwimTime < 0.15f &&
                !Hero.IsDefeated() && !Hero.HasGameplayTag(GameplayTag::State_Ragdoll))
            {
                FVector Current = Hero.GetVelocity();
                SwimSpeed = Current.Size();
                FVector Planar = FVector(Current.X, Current.Y, 0.0f);
                float MeasuredSpeed = Planar.Size();
                float GlideSpeed = SwimPlanarGoal.Size();
                float Span = Math::Clamp(Delta, 0.0f, 0.05f);
                if (SwimForce.Size() > 12.0f)
                {
                    // A new stroke can brake the old direction as well as
                    // accelerate along the replacement heading.
                    float CatchUp = 1050.0f + Math::Max(0.0f, GlideSpeed - 170.0f) * 3.0f;
                    FVector Correction = ((SwimPlanarGoal - Planar) * 12.0f).GetClampedToMaxSize(CatchUp);
                    float Limit = Math::Max(175.0f, GlideSpeed);
                    Planar = (Planar + Correction * Span).GetClampedToMaxSize(Math::Max(Limit, MeasuredSpeed));
                }
                else if (GlideSpeed > 1.0f && SwimLastSample > 0.0f)
                {
                    FVector Heading = SwimPlanarGoal / GlideSpeed;
                    float Along = Planar.DotProduct(Heading);
                    // Only soften native drag during recovery. A stopped
                    // capsule against a wall must not launch on release.
                    if (Along > 1.0f && MeasuredSpeed > 1.0f)
                    {
                        float ChangeAlong = Math::Clamp((GlideSpeed - Along) * 8.0f, 0.0f, 360.0f) * Span;
                        Planar = (Planar + Heading * ChangeAlong).GetClampedToMaxSize(Math::Max(MeasuredSpeed, SwimLastPlanarSpeed));
                    }
                }
                SwimLastPlanarSpeed = MeasuredSpeed;
                float Height = Hero.GetActorLocation().Z;
                float Step = Now - SwimLastSample;
                float Travel = Height - SwimLastHeight;
                if (Step > 0.001f && Step <= 0.1f && Math::Abs(Travel) < 35.0f)
                {
                    // Velocity can disagree with actual travel during the
                    // surface/dive transition. Only learn the passive drift;
                    // a wall or the surface must not wind up a thrust boost.
                    float Follow = 1.0f - Math::Exp(-8.0f * Step);
                    SwimObservedZ += (Travel / Step - SwimObservedZ) * Follow;
                    if (Math::Abs(SwimVerticalGoal + 5.0f) < 3.0f && !(HasSwimFloor && CapsuleOnSwimFloor))
                        SwimVerticalTrim = Math::Clamp(SwimVerticalTrim + (SwimVerticalGoal - SwimObservedZ) * Step * 2.4f, -36.0f, 36.0f);
                    else
                        SwimVerticalTrim *= Math::Exp(-6.0f * Step);
                }
                else { SwimVerticalTrim = 0.0f; SwimObservedZ = Current.Z; }
                SwimLastHeight = Height;
                SwimLastSample = Now;
                // Correct bounded speed error even during a stroke. This
                // term has no memory when the capsule is pressed into a floor.
                float StrokeCorrection = Math::Clamp((SwimVerticalGoal - SwimObservedZ) * 0.58f, -32.0f, 32.0f);
                float Vertical = Math::Clamp(SwimVerticalGoal + SwimVerticalTrim + StrokeCorrection, -155.0f, 155.0f);
                // Let the game settle at the air interface after surfacing.
                if (!WaterDiving && Now - EyeTime < 0.15f && EyeDepth < -5.0f && Vertical > 0.0f)
                    Vertical = Math::Min(Vertical, 15.0f);
                float MaxChange = 1600.0f * Math::Clamp(Delta, 0.0f, 0.05f);
                Vertical = Math::Clamp(Vertical, Current.Z-MaxChange, Current.Z+MaxChange);
                FVector Change = FVector(Planar.X, Planar.Y, Vertical) - Current;
                if (Change.Size() > 0.01f) Movement.AddImpulse(Change, true);
                if (SwimForce.Size() > 1.0f) SwimFrames += 1;
            }
            else { SwimLastSample = -1000.0f; }
        }
        else { Wet = false; SwimmingPose = false; WaterDiving = false; HasWadingSurface = false; }
        SwimVisionTick(Delta);
        PouchTick();
        if (IsValid(HeadReaction)) HeadReaction.Tick(Delta);
        if (BladeCandidate.Swing>=0 && GetGameTimeSinceCreation()-BladeCandidate.Time>0.15f)
        { FGothicVRBladeContact Empty;BladeCandidate=Empty; }
        if (BladeReceipt.Swing>=0 && GetGameTimeSinceCreation()-BladeReceipt.Time>1.2f)
        { FGothicVRBladeContact Empty;BladeReceipt=Empty; }
        if (BladeFollowSwing>=0) BladeFollowTick(Delta);
        if(!ProneProjectiles.IsEmpty()) ProjectileDeathTick();
        FinishTick(Delta);
        if (IsValid(ThreatenedSwordsman)) VRThreatTick();
        if (IsValid(BladeRecoilTarget)) BladeRecoilTick();
        if (IsValid(VRCounterTarget)) VRCounterTick();
        if (IsValid(ClashSoundTarget)) ClashSoundTick();
        if (IsValid(LooseParts)) LooseParts.TickGrips();
        if (IsValid(LooseParts) && GetGameTimeSinceCreation()-BladeTime>.15f &&
            (IsValid(LooseParts.PinnedPiece) || IsValid(LooseParts.OfferedPiece))) LooseParts.ReleaseBlade();
        if (IsValid(LooseParts) && LooseBladeSeen!=BladeTime) {
            LooseBladeSeen=BladeTime;
            UWeaponMeleeDefinition Pointed;
            auto Carry=Hero.GetCarryComponent();
            if (IsValid(Carry) && Hero.HasDrawnMeleeWeapon() && !Hero.HasDrawnFists()) {
                auto W=Cast<UWeaponMeleeDefinition>(Carry.GetEquippedItemDefinition());
                if (GothicVRSwordContact::IsSword(W)) Pointed=W;
            }
            LooseParts.Blade(PreviousBladeA,PreviousBladeB,BladeA,BladeB,GuardBladeRadius,LooseBladeDt,
                HasPreviousBlade && GetGameTimeSinceCreation()-BladeTime<=0.09f,Pointed,LooseTipGesture);
        }
        if (!BladeMarksPending.IsEmpty()) BladeMarkTick();
        if (!MeleeHits.IsEmpty()) MeleeTick();
        FinishWitnessTick();
        if (!CorpseCuts.IsEmpty()) CorpseCutTick();
        RecoveryTick();
        if (GuardAttacks.Num()>0) RefreshGuardAttacks();
        FistTick();
        StrongBodyTick(GetGameTimeSinceCreation());
        ArmTick(Delta);
        BodyTick(Delta);
        if (!EmbeddedArrows.Hits.IsEmpty() || !EmbeddedArrows.Mounts.IsEmpty()) EmbeddedArrows.Tick(this,false);
        LandingTick();
        DownedTick(Delta);
        GetupWatchTick();
        DownedRecoveryTick(false);
        BodyLeanTick(Delta);
        BodyMotionTick(Delta);
        ProvocationTick();
    }

    // Lua publishes the pose. The game Tick queries only local characters for this equipped spell.
    void SampleVRChainFocus(UGothicVRInventoryBridge Bridge)
    {
        if (!Bridge.HasVRChainView(Hero)) { Bridge.ClearVRChainView(); return; }
        float Now = Hero.GetGameTimeSinceCreation();
        if (Bridge.VRChainSample >= 0.0f && Now - Bridge.VRChainSample < 0.075f) return;
        Bridge.VRChainSample = Now; Bridge.VRChainTarget = nullptr;
        auto Nearby = UNearbyActorsSubsystem::Get();
        auto Spell = UGA_CastSpell_ChainLightning.GetDefaultObject();
        if (!IsValid(Nearby) || !IsValid(Spell)) return;
        float Range = Spell.GetTraceRangeFromConfig_Scriptable();
        auto Actors = Nearby.FindActorsOfClassInRadius2D(AGothicCharacter::StaticClass(), Hero.GetActorLocation(), Range);
        float Best = -1.0f;
        float BestDistance = Range + 1.0f;
        for (auto Actor : Actors)
        {
            auto NPC = Cast<AGothicCharacter>(Actor);
            if (!IsValid(NPC) || NPC == Hero || NPC.IsDead() || !IsValid(NPC.CharacterState) ||
                !IsValid(NPC.GetGothicAbilitySystemComponent()) ||
                NPC.GetActorLocation().Distance(Hero.GetActorLocation()) > Range) continue;
            FVector Center = NPC.GetActorLocation();
            for (int I = 0; I < 2; I++)
            {
                FVector Point = Center;
                if (I == 1)
                {
                    if (!IsValid(NPC.Mesh) || !NPC.Mesh.DoesSocketExist(n"head")) continue;
                    Point = NPC.Mesh.GetSocketLocation(n"head");
                }
                float Distance = Point.Distance(Bridge.VRChainEye);
                float Score = GothicVRChainSight::Rank(Bridge, Point, Range);
                if (Score < 0.0f || Score < Best || (Score == Best && Distance >= BestDistance)) continue;
                if (!GothicVRChainSight::Visible(Hero, NPC, Bridge.VRChainEye, Point)) continue;
                if (!Spell.IsTargetValid_Script(Hero, NPC)) continue;
                Best = Score; BestDistance = Distance; Bridge.VRChainTarget = NPC;
            }
        }
    }

    void SuspendOwner()
    {
        if (WheelMovement) VRLocomotion.RollRequested = false;
        else VRLocomotion.Reset(this,true);
        VRBowPullEvent=nullptr;
        VRBowShootEvent=nullptr;
        GothicVRPortablePipe::Suspend(this);
        GothicVREaselPrompt::Hide(CanvasPrompt);
        PendingWorldUse=nullptr;
        PendingPipeUse=nullptr;
        PendingPipePuff=nullptr;
        EndBladeFollow();
        if (IsValid(LooseParts)) LooseParts.ReleaseBlade();
        WorldTheftsPending.Empty();
        WorldStowsPending.Empty();
        WorldDropsPending.Empty();
        SeenWorldThefts.Empty();
        ProneProjectiles.Empty();
        ThrowFlights.Empty();
        for (int I=0; I<CarryGestures.Num(); I++) { FGothicVRCarryGesture Empty; CarryGestures[I]=Empty; }
        if (IsValid(HeadReaction)) HeadReaction.Reset();
        Slaps.Empty(); Slaps.SetNum(2);
        EmbeddedArrows.Tick(this,true);
        ThreatenedSwordsman=nullptr; BladeRecoilTarget=nullptr; BladeRecoilSwing=-1;
        VRCounterTarget=nullptr; VRLastDefender=nullptr; VRLastBlock=-10;
        ClashSoundTarget=nullptr; LastClashSoundTarget=nullptr; ClashSoundTime=-10;
        LandingActors.Empty(); NextLandingScan=0.0f;
        FGothicVRBladeContact EmptyBlade;BladeCandidate=EmptyBlade;BladeReceipt=EmptyBlade;
        DownedRecoveryTick(true);
        for (int I = DownedBodies.Num()-1; I >= 0; I--) EndDowned(I);
        for (int I=0;I<GetupWatches.Num();I++) ClearExitLift(I);
        GetupWatches.Empty();
        LuteAudience.Clear(OwnerWorldAvailable() ? Hero : nullptr);
        QueueFocusName(0, nullptr, nullptr);
        FocusStyledOutput = nullptr;
        ClearVRTorchProbe(0); ClearVRTorchProbe(1);
        ConsumeSwampweedSampleAt = -1.0f;
        CombatVoiceWindow = false; VoiceContactUntil = -1.0f; NearbySpeaking = 0;
        ClearPouch();
        if (ConsumeStatus == 0) ClearConsumeRequest();
        GrassPending = false;
        ImpactPending = false;
        HasPreviousBlade = false;
        GuardMoving = false;
        BladeTime = -1000.0f;
        GuardRaised = -1000.0f;
        GuardMoving=false; HasPreviousBlade=false; TimedBladeContact=false;
        GuardLeftArm = false; GuardRightArm = false; GuardArmsTime = -1000.0f;
        IncomingFists.Reset(); GuardAttacks.Reset(); GuardLeftMesh=nullptr; GuardRightMesh=nullptr;
        GuardLeftHand = false; GuardRightHand = false;
        Wet = false;
        SwimmingPose = false;
        WaterDiving = false;
        HasWadingSurface = false;
        WaterProbeTime = -1.0f;
        HasSwimFloor = false;
        NextSwimFloorSample = 0.0f;
        SwimForce = FVector::ZeroVector;
        SwimPlanarGoal = FVector::ZeroVector;
        SwimTime = -1000.0f;
        SwimLastSample = -1000.0f;
        SwimVerticalTrim = 0.0f;
        SwimVisionTick(0.0f);
        BodyLeanTick(0.0f);
        for (int I = 0; I < ArmDrives.Num(); I++)
        {
            auto T = ArmDrives[I].Target;
            bool Restore = IsValid(T) && T.GetWorld() == GetWorld() && IsValid(T.CharacterState) &&
                IsValid(T.Mesh) && T.Mesh == ArmDrives[I].Mesh && !T.IsDead() &&
                !T.HasGameplayTag(GameplayTag::State_Ragdoll) && !T.IsDefeated();
            EndArm(I, Restore);
        }
        for (int I = 0; I < Held.Num(); I++) ReleaseHand(I);
        for (int I = 0; I < BodyMotions.Num(); I++) ClearBodyMotion(I);
        FGothicVRBodyInput Empty;
        for (int I = 0; I < Hands.Num(); I++) Hands[I] = Empty;
        PendingHandImpacts.Empty();
        PendingFistBounties.Empty();
        HandDefeats.Empty();
        FaceLaunches.Empty();
        for (int I = 0; I < FistHits.Num(); I++)
        {
            FistHits[I] = Empty;
            RecentPunch[I] = Empty;
            BodyReleases[I] = Empty;
            AirReleasedGrip[I] = Empty;
            PushTravel[I] = 0.0f;
            PalmSamples[I]=Empty;PalmCommitted[I]=false;PalmTravel[I]=0;
        }
        VRFinishingPending.Empty();
        MeleeHits.Empty();
        EntryTarget=nullptr;EntrySwing=-1;EntryDrawn=-1;
        BowFlights.Empty();
        VRCrossbow.Reset();
        if (OwnerWorldAvailable()) LocalWood.SuspendProps();
        LocalWood.Clear();
        LastWoodPart = nullptr;
        VRWoodMesh = n"None";
        VRWoodInstance = -1;
        VRWoodApproximate = false;
        ClearBowRelease();
        if (!PendingDeathReports.IsEmpty())
        {
            WitnessRevision += 1;
            WitnessEligible = PendingDeathReports.Last().Witnesses.Num();
            WitnessDelivered = 0;
            WitnessOutcome = "reset";
            PendingDeathReports.Empty();
            CorpseCuts.Empty();
            BladeMarksPending.Empty();
        }
        for (int J=0; J<LiveContacts.Num(); J++)
            if (LiveContacts[J].CarryRagdoll) EndCarryRagdoll(LiveContacts[J].Target);
        LiveContacts.Empty();
        CorpseContacts.Empty();
        Provocations.Empty();
    }

    UFUNCTION(BlueprintOverride)
    void EndPlay(EEndPlayReason Reason)
    {
        RestoreTravelFPS();
        FlatShortcuts.Restore();
        if (Reason==EEndPlayReason::Destroyed && IsValid(GetWorld())) DistantFires.Reset();
        RisingWake.LeaveRuntime(Reason==EEndPlayReason::Destroyed && IsValid(GetWorld()));
        ReleaseLutePicker();
        Enabled = false;
        WheelMovement = false;
        if (Reason != EEndPlayReason::Destroyed) return;
        if (!OwnerWorldAvailable()) return;
        if (!OwnerSuspended) SuspendOwner();
        else VRLocomotion.Reset(this,true);
    }

    // One stock human reaction is resolved per warm-up call, never loaded on impact.
    void PrepareVRFinishingVariant()
    {
        if (VRFinishingWarmIndex >= 10) return;
        FGameplayTagContainer HitTags;
        HitTags.AddTag(GameplayTag::Combat_HitType_Riposte);
        UAnimMontage Montage;
        int VariantIndex = VRFinishingWarmIndex;
        if (VariantIndex<5) WarmContactSound(VariantIndex);
        if (VariantIndex==5 && IsValid(HeadReaction)) HeadReaction.Warm();
        VRFinishingWarmIndex += 1;
        switch (VariantIndex)
        {
            case 0: Montage = UHitData_Default_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 1: Montage = UHitData_S1H_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 2: Montage = UHitData_S2H_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 3: Montage = UHitData_Fists_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 4: Montage = UHitData_Bow_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 5: Montage = UHitData_Crossbow_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 6: Montage = UHitData_A2H_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 7: Montage = UHitData_M2H_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 8: Montage = UHitData_Sff2H_Tr_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
            case 9: Montage = UHitData_Rune_Human.GetDefaultObject().GetDeathFromDefeatedAnimMontage(HitTags); break;
        }
        if (IsValid(Montage) && Montage.GetPathName().StartsWith("/Game/AnimLibrary/Humanoid/Man/Items/") && !VRFinishingMontages.Contains(Montage)) VRFinishingMontages.Add(Montage);
        if (VRFinishingWarmIndex == 10 && VRFinishingPending.IsEmpty()) VRFinishingStatus = "ready";
    }


}
