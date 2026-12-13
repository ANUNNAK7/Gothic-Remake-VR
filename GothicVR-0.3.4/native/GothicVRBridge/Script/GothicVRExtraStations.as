class UItMi_VRPan : UItemDefinition
{
    default m_UniqueName=n"ItMi_VRPan";
    default m_Name="Pan";
    default m_Icon="/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Stuff_Pan_01.T_ItemIcon_ItMi_Stuff_Pan_01";
    default m_ItemVisual=n"Class'/Game/Items/Misc/BP_ItMi_Stuff_Pan_01_Visual.BP_ItMi_Stuff_Pan_01_Visual_C'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedPan'";
    default m_MaxStack=1;
    default m_CanBeSpawned=true;
    default SetItemType(GameplayTag::Item_Junk);
    default AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
}
class AVRPackedPan : AItemVisualWorld
{
    default m_WorldItemDefinition=UItMi_VRPan::StaticClass();
    UPROPERTY(DefaultComponent) UStaticMeshComponent Pan;
    default Pan.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Items/Misc/SM_ItMi_Stuff_Pan_01.SM_ItMi_Stuff_Pan_01").TryLoad());
}
class UItMi_VREasel : UItemDefinition
{
    default m_UniqueName=n"ItMi_VREasel";
    default m_Name="Easel";
    default m_Icon="/Game/UI/Textures/ItemIcons/T_ItemIcon_ItMs_Scroll_PaintersCave.T_ItemIcon_ItMs_Scroll_PaintersCave";
    default m_ItemVisual=n"Class'/Script/Angelscript.VREaselVisual'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedEasel'";
    default m_MaxStack=1;
    default m_CanBeSpawned=true;
    default SetItemType(GameplayTag::Item_Junk);
    default AddItemSpec(GameplayTag::Item_Property_QuickConsumable);
}
class UItMi_VRBridgeEasel : UItMi_VREasel
{
    default m_UniqueName=n"ItMi_VRBridgeEasel";
    default m_ItemVisual=n"Class'/Script/Angelscript.VRBridgeEaselVisual'";
    default m_ItemVisualWorld=n"Class'/Script/Angelscript.VRPackedBridgeEasel'";
}
class AVRPackedBridgeEasel : AItemVisualWorld
{
    default m_WorldItemDefinition=UItMi_VRBridgeEasel::StaticClass();
    UPROPERTY(DefaultComponent) UStaticMeshComponent Support;
    default Support.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/General/Food/SM_Container_Cap_01.SM_Container_Cap_01").TryLoad());
    UFUNCTION(BlueprintOverride) void BeginPlay()
    {
        Support.SetVisibility(false);
        GothicVRBambooModel::Build(Support,false);
    }
}
class AVRBridgeEaselVisual : AItemVisual
{
    UPROPERTY(DefaultComponent) USceneComponent Support;
    UFUNCTION(BlueprintOverride) void BeginPlay()
    {
        GothicVRBambooModel::Build(Support,false);
    }
}
class AVREaselVisual : AItemVisual
{
    UPROPERTY(DefaultComponent) UStaticMeshComponent Drawing;
    default Drawing.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Mountain_Fortress/General/SM_Easle.SM_Easle").TryLoad());
}
class AVRPackedEasel : AItemVisualWorld
{
    default m_WorldItemDefinition=UItMi_VREasel::StaticClass();
    UPROPERTY(DefaultComponent) UStaticMeshComponent Drawing;
    default Drawing.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Mountain_Fortress/General/SM_Easle.SM_Easle").TryLoad());
}
// Stock decoration must also load in a flat game, before a headset heartbeat.
class UVREaselWorld : UScriptWorldSubsystem
{
    UFUNCTION(BlueprintOverride) void OnWorldBeginPlay()
    {
        if (GetWorld().Name==n"MainMap") {
            auto Keeper=SpawnActor(AVREaselWorldKeeper);
            if (IsValid(Keeper)) {Keeper.SetActorTickEnabled(true);Keeper.SetActorTickInterval(1);}
        }
    }
}
class AVREaselWorldKeeper : AActor
{
    default bNeverApplyTickOptimizations=true;
    UFUNCTION(BlueprintOverride) void Tick(float32 Delta)
    {
        auto Hero=Cast<AGothicCharacter>(Gameplay::GetPlayerCharacter(0));
        auto Store=UVRPortablePipeStorage::Get();
        if (IsValid(Hero) && IsValid(Store) && !Store.Loading) GothicVRExtraStations::RestoreEasels(Store,Hero);
    }
}
class AVRPlacedEasel : AActor
{
    UPROPERTY(DefaultComponent,RootComponent) UStaticMeshComponent Drawing;
    UPROPERTY(DefaultComponent,Attach=Drawing) UStaticMeshComponent Backing;
    default Drawing.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Mountain_Fortress/General/SM_Easle.SM_Easle").TryLoad());
    default Backing.StaticMesh=Cast<UStaticMesh>(FSoftObjectPath("/Game/Assets/Environment/General/Decoration/SM_CuttingBoard_04.SM_CuttingBoard_04").TryLoad());
    int PlacementId;
    UFUNCTION(BlueprintOverride) void BeginPlay()
    {
        Drawing.SetCollisionProfileName(n"BlockAll");
        Drawing.SetGenerateOverlapEvents(false);
        if (IsValid(Backing.StaticMesh)) {
            // The stock wooden panel lies flat in mesh space. Fit its actual
            // bounds around the 48 x 36 cm sheet, independently of its pivot.
            auto Bounds=Backing.StaticMesh.GetBoundingBox();
            FTransform Local(FRotator(0,0,90),FVector::ZeroVector,FVector(1.23,1.15,0.32));
            Local.Location=FVector(0,8.5,125.6)-Local.TransformPosition(Bounds.GetCenter());
            Backing.SetRelativeTransform(Local);
            Backing.SetCollisionProfileName(n"BlockAll");
            Backing.SetGenerateOverlapEvents(false);
        }
    }
}
// A framed drawing supported by six bamboo poles at the guarded bridge.
// The stock scene combines these ten placements into one streamed component.
class AVRBridgeSketchStand : AVRPlacedEasel
{
    UPROPERTY() UStaticMeshComponent Sketch;
    UFUNCTION(BlueprintOverride) void BeginPlay()
    {
        Drawing.SetStaticMesh(nullptr);
        Backing.SetStaticMesh(nullptr);
        Sketch=GothicVRBambooModel::Build(Drawing,true);
    }
    FTransform SheetTransform() const
    {
        auto Box=Sketch.StaticMesh.GetBoundingBox();
        auto Local=Box.GetCenter();
        // The authored drawing lies in the mesh XY plane. Its local X points
        // up, its long Y edge runs horizontally and its positive Z faces out.
        Local.Z+=Box.GetExtent().Z+0.5;
        FVector Center=Sketch.WorldTransform.TransformPosition(Local);
        auto Face=FTransform(FRotator(18.46843056,38.83604645,-0.32141371),FVector::ZeroVector)*ActorTransform;
        return FTransform(Face.Rotation,Center,FVector(1,0.90243,0.82572));
    }
}
namespace GothicVRBambooModel
{
    UStaticMeshComponent AddPiece(USceneComponent Root,bool Blocking,FString Path, FVector Position, FQuat Orientation, FVector Size)
    {
        auto Asset=Cast<UStaticMesh>(FSoftObjectPath(Path).TryLoad());
        if (!IsValid(Asset)) return nullptr;
        auto Piece=UStaticMeshComponent::Create(Root.Owner);
        Piece.AttachToComponent(Root,NAME_None,EAttachmentRule::KeepRelative);
        Piece.SetStaticMesh(Asset);
        Piece.SetRelativeTransform(FTransform(Orientation,Position-FVector(125520.14524909,-88673.81245618,-4534.70199618),Size));
        Piece.SetCollisionProfileName(Blocking ? n"BlockAll" : n"NoCollision");
        Piece.SetGenerateOverlapEvents(false);
        return Piece;
    }
    UStaticMeshComponent Build(USceneComponent Root,bool Blocking)
    {
        auto Sketch=AddPiece(Root,Blocking,"/Game/Assets/Environment/World_Zones/Storytelling/ThePaintersCave/SM_StoryTelling_PaintersHideout_Drawing.SM_StoryTelling_PaintersHideout_Drawing",
            FVector(125520.14524909,-88673.81245618,-4534.70199618),FQuat(-0.55177015,-0.19276582,-0.76449865,0.27190598),FVector(1.96633685,2.04953694,2.06844139));
        // This sketch uses the level instance's material override. The mesh
        // on its own has the engine's checkerboard on its drawable surface.
        auto Landscape=Cast<UMaterialInterface>(FSoftObjectPath("/Game/Assets/Environment/World_Zones/Storytelling/ThePaintersCave/Materials/MI_PaintersCave_Landscape_02.MI_PaintersCave_Landscape_02").TryLoad());
        if (IsValid(Sketch) && IsValid(Landscape)) Sketch.SetMaterial(0,Landscape);
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Food/SM_Container_Cap_01.SM_Container_Cap_01",
            FVector(125519.52671059,-88674.11563074,-4535.37197275),FQuat(0.72708281,-0.36001079,-0.26075010,0.52321334),FVector(1.54836321,1.00000000,1.00000000));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_03.SM_BambooStick_03",
            FVector(125517.75036903,-88675.95706977,-4533.16408838),FQuat(-0.68701213,0.19870354,0.57951844,0.39075517),FVector(0.61326027,0.44188300,0.44188300));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_Nail_01_MedievalProps2.SM_Nail_01_MedievalProps2",
            FVector(125528.79131238,-88689.38611583,-4523.43592988),FQuat(-0.18470826,0.15576607,-0.02966364,0.96991745),FVector(0.50000000,0.50000000,0.29078609));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_Nail_01_MedievalProps2.SM_Nail_01_MedievalProps2",
            FVector(125504.75524140,-88661.65189855,-4523.98483346),FQuat(-0.25752164,0.41567582,0.12397583,0.86343860),FVector(0.50000000,0.50000001,0.31150514));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_03.SM_BambooStick_03",
            FVector(125526.20662555,-88669.33774498,-4558.54634290),FQuat(-0.02888059,-0.06638950,0.89580787,0.43850497),FVector(0.50772035,0.62390888,0.44188300));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_01.SM_BambooStick_01",
            FVector(125512.47820797,-88677.57037379,-4589.85782879),FQuat(-0.28575543,-0.65653765,0.28912113,-0.63538265),FVector(1.00000000,0.79900789,0.79900789));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_03.SM_BambooStick_03",
            FVector(125530.69049988,-88664.27118611,-4594.48011576),FQuat(0.06572454,-0.03036343,-0.41828804,0.90542446),FVector(0.39488885,0.44188252,0.44188252));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_05.SM_BambooStick_05",
            FVector(125529.22503861,-88651.44781976,-4617.83776639),FQuat(-0.21488726,-0.64491978,-0.40444838,0.61181979),FVector(1.00000000,0.57095800,0.57095800));
        AddPiece(Root,Blocking,"/Game/Assets/Environment/General/Industry/SM_BambooStick_05.SM_BambooStick_05",
            FVector(125545.66526527,-88670.75954969,-4617.83776629),FQuat(0.38556816,0.55085425,-0.23760661,0.70102773),FVector(1.00000000,0.57095820,0.57095820));
        return Sketch;
    }
}
namespace GothicVRExtraStations
{
    void Localize()
    {
        auto Pan=UItMi_VRPan.GetDefaultObject();
        auto Easel=UItMi_VREasel.GetDefaultObject();
        Pan.m_Name=GothicVRPortablePipe::PortableText("pan.name","Frying pan","Сковорода","Bratpfanne","Patelnia","Sartén");
        Pan.m_Description=GothicVRPortablePipe::PortableText("pan.description",
            "Place the pan from a quick slot to cook over a small campfire.",
            "Выберите сковороду в быстром слоте, чтобы поставить её на небольшой костёр.",
            "Wähle die Pfanne in einem Schnellslot, um eine kleine Feuerstelle zum Braten aufzubauen.",
            "Wybierz patelnię w polu szybkiego dostępu, aby ustawić ją nad ogniskiem.",
            "Selecciona la sartén en una ranura de acceso rápido para cocinar sobre una hoguera.");
        Easel.m_Description=GothicVRPortablePipe::PortableText("easel.description",
            "Place the easel from a quick slot. Press A to paint or hold A to pack it.",
            "Поставьте мольберт из быстрого слота. Нажмите A, чтобы рисовать, или удерживайте A, чтобы забрать мольберт.",
            "Stelle die Staffelei über einen Schnellslot auf. Drücke A zum Malen oder halte A zum Einpacken.",
            "Ustaw sztalugę z pola szybkiego dostępu. Naciśnij A, aby malować, lub przytrzymaj A, aby ją spakować.",
            "Coloca el caballete desde una ranura de acceso rápido. Pulsa A para pintar o mantén A para recogerlo.");
        Easel.m_Name=GothicVRPortablePipe::PortableText("easel.name","Easel","Мольберт","Staffelei","Sztaluga","Caballete");
        auto BridgeEasel=UItMi_VRBridgeEasel.GetDefaultObject();
        BridgeEasel.m_Description=Easel.m_Description;
        BridgeEasel.m_Name=GothicVRPortablePipe::PortableText("easel.bridge.name","Bamboo easel","Бамбуковый мольберт","Bambusstaffelei","Bambusowa sztaluga","Caballete de bambú");
    }

    AVRPlacedEasel SpawnPlaced(FVRPipePlacement Row)
    {
        if (!Row.BridgeEasel) return Cast<AVRPlacedEasel>(SpawnActor(AVRPlacedEasel::StaticClass(),Row.Location,Row.Rotation));
        // The authored bridge pivot is at the drawing, about 140 cm above the feet.
        // Rows keep the same floor reference and placement yaw as the wooden stand.
        FRotator Facing(0,Row.Rotation.Yaw+51.16395355,0);
        auto Stand=Cast<AVRPlacedEasel>(SpawnActor(AVRBridgeSketchStand::StaticClass(),Row.Location,Facing));
        if (IsValid(Stand)) {
            FVector Center,Extent;
            Stand.GetActorBounds(true,Center,Extent);
            Stand.SetActorLocation(Stand.ActorLocation+FVector(0,0,Row.Location.Z+7.425f-(Center.Z-Extent.Z)));
        }
        return Stand;
    }

    bool IsPan(AActor Actor)
    {
        return IsValid(Actor) && Actor.Class.GetPathName()=="/Game/InteractiveObjects/Food/Interactive_Pan.Interactive_Pan_C";
    }
    USkeletalMeshComponent PanMesh(AActor Actor)
    {
        if (!IsPan(Actor)) return nullptr;
        TArray<USkeletalMeshComponent> Meshes;
        Actor.GetComponentsByClass(USkeletalMeshComponent::StaticClass(),Meshes);
        for (auto Mesh : Meshes) {
            if (IsValid(Mesh) && IsValid(Mesh.GetSkinnedAsset()) && Mesh.GetSkinnedAsset().GetName()==n"SK_ItMi_Stuff_Pan_01_ALL") return Mesh;
        }
        return nullptr;
    }
    UStaticMeshComponent Drawing(AActor Actor)
    {
        auto E=Cast<AVRPlacedEasel>(Actor);
        if (!IsValid(E)) return nullptr;
        return E.Drawing;
    }
    FString CanvasKey(AActor Actor)
    {
        auto E=Cast<AVRPlacedEasel>(Actor);
        if (!IsValid(E)) return "";
        if (E.PlacementId<0) return f"easel.original.{-E.PlacementId}";
        return f"easel.placed.{E.PlacementId}";
    }
    USceneComponent GetAnchor(UVRPortablePipeStorage Store,UStaticMeshComponent Mesh,FString Key,FTransform Pose)
    {
        if (!IsValid(Mesh) || !Mesh.IsVisible() || Key.IsEmpty()) return nullptr;
        USceneComponent Anchor;
        if (Store.Anchors.Find(Key,Anchor) && IsValid(Anchor) && Anchor.Owner==Mesh.Owner) return Anchor;
        Anchor=USceneComponent::Create(Mesh.Owner);
        if (!IsValid(Anchor)) return nullptr;
        Anchor.AttachToComponent(Mesh,NAME_None,EAttachmentRule::KeepWorld);
        FTransform Offset(FRotator(0,90,0),FVector(0,9.7,125.6));
        auto Bridge=Cast<AVRBridgeSketchStand>(Mesh.Owner);
        if (IsValid(Bridge) && IsValid(Bridge.Sketch) && IsValid(Bridge.Sketch.StaticMesh))
            Anchor.SetWorldTransform(Bridge.SheetTransform());
        else Anchor.SetWorldTransform(Offset*Pose);
        Store.Anchors.Add(Key,Anchor);
        return Anchor;
    }
    USceneComponent CanvasAnchor(AActor Actor)
    {
        auto Mesh=Drawing(Actor);auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading || !IsValid(Mesh)) return nullptr;
        FString Key=CanvasKey(Actor);
        return GetAnchor(Store,Mesh,Key,Mesh.WorldTransform);
    }
    FString AnchorKey(USceneComponent Anchor)
    {
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading || !IsValid(Anchor)) return "";
        for (auto Pair : Store.Anchors) {if (Pair.Value==Anchor) return Pair.Key;}
        return "";
    }
    TArray<USceneComponent> NearbyCanvases(AGothicCharacter Hero)
    {
        TArray<USceneComponent> Out;
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading || !IsValid(Hero)) return Out;
        for (auto Pair : Store.Easels) {
            auto E=Pair.Value;
            if (!IsValid(E) || E.World!=Hero.World || E.ActorLocation.Distance(Hero.ActorLocation)>800) continue;
            auto Anchor=GetAnchor(Store,E.Drawing,CanvasKey(E),E.Drawing.WorldTransform);
            if (IsValid(Anchor)) Out.Add(Anchor);
        }
        return Out;
    }

    // Named recipe stations explicitly assigned by the Build106 AI daily routines
    // or carrying unique-name restrictions remain available to those actors all day.
    bool ScheduledPan(FName Name)
    {
        return Name==n"IO_NC_CAMPFIRE_PAN_06" ||
                Name==n"IO_NC_CAMPFIRE_PAN_07" ||
                Name==n"IO_NC_PAN_HAENNO" ||
                Name==n"IO_OC_CAMPFIRE_PAN_01" ||
                Name==n"IO_OC_CAMPFIRE_PAN_02" ||
                Name==n"IO_OC_CAMPFIRE_PAN_03" ||
                Name==n"IO_OC_CAMPFIRE_PAN_04" ||
                Name==n"IO_OC_CAMPFIRE_PAN_06" ||
                Name==n"IO_OC_CAMPFIRE_PAN_07" ||
                Name==n"IO_OC_CAMPFIRE_PAN_08" ||
                Name==n"IO_PAN_JAN_942" ||
                Name==n"IO_SC_CAMPFIRE_PAN_06" ||
                Name==n"IO_UL_PAN_01" ||
                Name==n"IO_UL_PAN_COHSEL";
    }

    bool LightPlacedPan(AInteractiveObjectActor Station)
    {
        auto Fire=Cast<UNiagaraSystem>(FSoftObjectPath("/Game/Assets/VFX/Particles/Ambient/P_Routine_Bonfire_Small.P_Routine_Bonfire_Small").TryLoad());
        if (!IsValid(Fire)) return false;
        auto Flames=UNiagaraComponent::Create(Station,n"VRPanBonfire");
        auto Light=UPointLightComponent::Create(Station,n"VRPanFirelight");
        if (!IsValid(Flames) || !IsValid(Light)) return false;
        // Create on the station itself: no secondary world actor or interaction spot.
        Flames.AttachToComponent(Station.RootComponent,NAME_None,EAttachmentRule::KeepRelative);
        Flames.SetRelativeLocation(FVector(-10,2,4));
        Flames.SetRelativeScale3D(FVector(0.42));
        Flames.SetAsset(Fire);Flames.Activate(true);
        Light.AttachToComponent(Station.RootComponent,NAME_None,EAttachmentRule::KeepRelative);
        Light.SetRelativeLocation(FVector(-10,2,17));Light.SetMobility(EComponentMobility::Movable);
        Light.SetIntensityUnits(ELightUnits::Lumens);Light.SetIntensity(95);Light.SetAttenuationRadius(210);
        Light.SetLightColor(FLinearColor(1,0.45,0.13));Light.SetCastShadows(true);
        Light.MaxDrawDistance=850;
        return true;
    }

    bool PanFree(AInteractiveObjectActor Pan,AGothicCharacter Hero)
    {
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading || !IsValid(Pan) || Store.Data.CollectedExtras.Contains(Pan.GetPathName())) return false;
        auto Skillet=PanMesh(Pan);
        if (!IsValid(Skillet) || Skillet.GetBoneIndex(n"pan")<=0 || Skillet.IsBoneHiddenByName(n"pan") || GothicVRPortablePipe::BedrollOwnedByOther(Pan,Hero)) return false;
        auto Use=Pan.GetInteractiveComponent();
        if (!IsValid(Use) || Use.GetForceDisableInteraction() || !Use.IsUsable() || Use.IsBeingUsed() || Use.GetIsBeingUsed()) return false;
        bool Found=false;
        for (auto S : InteractionSpots::FindSpotsInRadius(Pan.ActorLocation,320)) {
            if (S.ActorToInteractWith!=Pan) continue;
            if (!S.IsUnclaimed() || ScheduledPan(S.SpotName)) return false;
            if (S.IsActionPossibleHere(GameplayTag::Action_Crafting_Cook_Pan) && S.CanBeClaimedBy(Hero.CharacterState,GameplayTag::Action_Crafting_Cook_Pan)) Found=true;
        }
        return Found;
    }
    AVRPlacedEasel EaselFocus(AGothicCharacter Hero)
    {
        if (!IsValid(Hero) || Hero.IsDead() || Hero.IsDefeated() || Hero.IsInConversation()) return nullptr;
        auto Camera=Hero.m_FollowCamera;
        if (!IsValid(Camera)) return nullptr;
        // gothic_gaze aligns this component to the current tracked eye. The
        // camera manager may still contain the previous or third-person view.
        FVector Eye=Camera.WorldLocation;
        FVector Forward=Camera.WorldRotation.Vector();
        TArray<AActor> Skip; Skip.Add(Hero); FHitResult Hit;
        bool Blocked=System::LineTraceSingle(Eye,Eye+Forward*320,ETraceTypeQuery::Visibility,true,Skip,EDrawDebugTrace::None,Hit,true);
        double ClearDistance=320;
        if (Blocked) {
            ClearDistance=Eye.Distance(Hit.ImpactPoint);
            auto Direct=Cast<AVRPlacedEasel>(Hit.GetActor());
            if (IsValid(Direct) && Hit.ImpactPoint.Distance(Hero.ActorLocation)<270) return Direct;
            if (IsValid(Cast<AInteractiveObjectActor>(Hit.GetActor())) || IsValid(Cast<AGothicCharacter>(Hit.GetActor()))) return nullptr;
            auto Sensor=UInteractSensor::Get(Hero);
            if (IsValid(Sensor) && Sensor.GetNearestInteraction()==Hit.GetActor()) return nullptr;
        }
        // A small margin around the actual sheet covers thin edges and gaps.
        // A second ray must strike this stand, and a nearer blocker wins.
        auto Store=UVRPortablePipeStorage::Get();
        if (!IsValid(Store) || Store.Loading) return nullptr;
        AVRPlacedEasel Candidate;FVector VisiblePoint;
        for (auto Pair : Store.Easels) {
            auto E=Pair.Value;
            if (!IsValid(E) || E.World!=Hero.World || E.ActorLocation.Distance(Hero.ActorLocation)>340) continue;
            auto Anchor=CanvasAnchor(E);
            if (!IsValid(Anchor)) continue;
            auto Normal=Anchor.ForwardVector;
            double Facing=Forward.DotProduct(Normal);
            if (Math::Abs(Facing)<0.1) continue;
            double Along=(Anchor.WorldLocation-Eye).DotProduct(Normal)/Facing;
            if (Along<4 || Along>ClearDistance) continue;
            auto Pose=Anchor.WorldTransform;
            auto Local=Pose.InverseTransformPosition(Eye+Forward*Along);
            double Margin=Math::Min(5.0,Along*0.05);
            if (Math::Abs(Local.Y)>24+Margin || Math::Abs(Local.Z)>18+Margin) continue;
            auto Point=Pose.TransformPosition(FVector(0,Math::Clamp(Local.Y,-21.0,21.0),Math::Clamp(Local.Z,-15.0,15.0)));
            if (Point.Distance(Hero.ActorLocation)>=270) continue;
            Candidate=E;VisiblePoint=Point;ClearDistance=Along;
        }
        if (IsValid(Candidate)) {
            auto Towards=(VisiblePoint-Eye).GetSafeNormal();
            FHitResult Verification;
            if (System::LineTraceSingle(Eye,VisiblePoint+Towards*12,ETraceTypeQuery::Visibility,true,Skip,EDrawDebugTrace::None,Verification,true) &&
                Verification.GetActor()==Candidate) return Candidate;
        }
        return nullptr;
    }
    AActor Focus(AGothicCharacter Hero)
    {
        if (!IsValid(Hero) || Hero.IsDead() || Hero.IsDefeated() || Hero.IsInConversation()) return nullptr;
        auto Sensor=UInteractSensor::Get(Hero);
        if (IsValid(Sensor) && Sensor.CanInteract()) {
            auto Stock=Cast<AInteractiveObjectActor>(Sensor.GetNearestInteraction());
            if (IsPan(Stock) && PanFree(Stock,Hero)) return Stock;
        }
        return EaselFocus(Hero);
    }
    bool TargetFocused(AGothicCharacter Hero,AActor Target)
    {
        if (!IsValid(Target)) return false;
        auto Easel=Cast<AVRPlacedEasel>(Target);
        if (IsValid(Easel)) return EaselFocus(Hero)==Easel;
        return Focus(Hero)==Target;
    }
    bool Collect(AGothicVRRuntime VR,AGothicCharacter Hero,AActor Target)
    {
        if (!TargetFocused(Hero,Target)) return false;
        if (!GothicVRPortablePipe::Begin(VR,Hero,6)) return false;
        VR.PortablePipe.Station=Target;VR.PortablePipe.TargetKey=CanvasKey(Target);
        return true;
    }
}
namespace GothicVRExtraStations
{
    void HideOriginal(AActor Target)
    {
        auto Pan=Cast<AInteractiveObjectActor>(Target);
        auto Skillet=PanMesh(Pan);
        if (!IsValid(Skillet)) return;
        if (Skillet.GetBoneIndex(n"pan")>0 && !Skillet.IsBoneHiddenByName(n"pan")) Skillet.HideBoneByName(n"pan",EPhysBodyOp(0));
        auto Use=Pan.GetInteractiveComponent();
        if (IsValid(Use) && !Use.GetForceDisableInteraction()) Use.SetForceDisableInteraction(true);
    }
    // Build106 puts exactly two SM_Easle placements in Alkimia compound decorations.
    // The optional two-cell override relocates only those baked records so their
    // separately spawned counterparts can be packed without disabling nearby scenery.
    void RestoreEasels(UVRPortablePipeStorage Store,AGothicCharacter Hero)
    {
        if (Hero.World.Name!=n"MainMap") return;
        if (Store.HasEaselPatch<0)
            Store.HasEaselPatch=FPaths::FileExists(FPaths::ProjectContentDir()+"Paks/~mods/zzz_GothicVREasels_P.utoc") ? 1 : 0;
        if (Store.HasEaselPatch==0) return;
        for (int Id=-1;Id>=-3;--Id) {
            AVRPlacedEasel Actor;
            FVector Origin=Id==-1 ? FVector(121783.248117,-115523.034120,-1509.842598) : FVector(87319.214220,-147909.887408,7174.226510);
            FString Cell=Id==-1 ? "7ZF36PK5S1H0GBGK3PI1SVARJ" : "1JMAPTC6TN0Z898Q4I0ERIC36";
            if (Id==-3) {Origin=FVector(125520.14524909,-88673.81245618,-4534.70199618);Cell="EUFL11H9SXUTXGFL63JNK0ZGW";}
            FString Path="/Game/Maps/MainMap/MainMap/_Generated_/"+Cell+".MainMap:PersistentLevel.AlkimiaLightweightDecorationActor_0";
            // ResolveObject observes the resident cell without asking the streamer to load it.
            auto Host=Cast<AActor>(FSoftObjectPath(Path).ResolveObject());
            bool Resident=IsValid(Host) && Host.World==Hero.World;
            if (Store.Easels.Find(Id,Actor) && IsValid(Actor)) {
                if (!Resident) {Actor.DestroyActor(); Store.Easels.Remove(Id);}
                continue;
            }
            if (!Resident || Store.Data.CollectedEasels.Contains(Id)) continue;
            FRotator Facing(0,Id==-1 ? -165.275196f : 123.101953f,0);
            if (Id==-3) Actor=Cast<AVRPlacedEasel>(SpawnActor(AVRBridgeSketchStand::StaticClass(),Origin,FRotator::ZeroRotator));
            else Actor=Cast<AVRPlacedEasel>(SpawnActor(AVRPlacedEasel::StaticClass(),Origin,Facing));
            if (IsValid(Actor)) {Actor.PlacementId=Id; Store.Easels.Add(Id,Actor);}
        }
    }
    void RestoreOriginalPan(FString Path)
    {
        auto A=Cast<AInteractiveObjectActor>(FSoftObjectPath(Path).ResolveObject());
        auto Mesh=PanMesh(A);
        if (!IsValid(Mesh)) return;
        if (Mesh.IsBoneHiddenByName(n"pan")) Mesh.UnHideBoneByName(n"pan");
        auto C=A.GetInteractiveComponent();if (IsValid(C)) C.SetForceDisableInteraction(false);
    }

    FString Pack(UVRPortablePipeStorage Store,AGothicCharacter Hero,AActor Target)
    {
        auto Pan=Cast<AInteractiveObjectActor>(Target);
        bool Cooking=IsPan(Target);
        if (Cooking && !PanFree(Pan,Hero)) return "unavailable";
        if (!Cooking && !IsValid(Drawing(Target))) return "unavailable";
        if (Cooking && Store.Data.CollectedExtras.Contains(Target.GetPathName())) return "unavailable";
        int Index=-1;
        for (int I=0;I<Store.Data.Placed.Num();I++) {
            auto Row=Store.Data.Placed[I];
            AInteractiveObjectActor P;
            AVRPlacedEasel E;
            if ((Row.ExtraKind==4 && Store.Actors.Find(Row.Id,P) && P==Target) ||
                (Row.ExtraKind==5 && Store.Easels.Find(Row.Id,E) && E==Target)) {Index=I;break;}
        }
        GothicVRPortablePipe::MigrateEasel(Store,Hero);
        auto Type=Cooking ? UItMi_VRPan::StaticClass() : UItMi_VREasel::StaticClass();
        if (IsValid(Cast<AVRBridgeSketchStand>(Target))) Type=UItMi_VRBridgeEasel::StaticClass();
        auto Bridge=UGothicVRInventoryBridge.GetDefaultObject();
        auto Bag=DataModule::GetContainerDataModule(Hero);
        if (!IsValid(Bag)) return "unavailable";
        TSet<int> Previous;
        if (!Cooking) {
            for (const auto& Row : Bag.GetItemsInConst(EInventoryTypes::MainContainer)) {
                if (Row.m_SlotData.m_ItemDefinition==Type && Row.m_SlotData.m_ItemCount>0) Previous.Add(Row.m_Id);
            }
        }
        int Before=Bridge.CountVRItem(Hero,Type);
        Hero.Inventory.AddItemOfClass(Type,1);
        if (Bridge.CountVRItem(Hero,Type)!=Before+1) return "inventory_declined";
        if (!Cooking && !GothicVRPaintings::Harvest(Hero,CanvasKey(Target))) {
            for (const auto& Row : Bag.GetItemsInConst(EInventoryTypes::MainContainer)) {
                if (Row.m_SlotData.m_ItemDefinition==Type && Row.m_SlotData.m_ItemCount==1 && !Previous.Contains(Row.m_Id)) {
                    Bag.Multicast_ConsumeItem(EInventoryTypes::MainContainer,uint(Row.m_Id),1,false);break;
                }
            }
            return "painting_declined";
        }
        if (Cooking) {
            for (auto Spot : InteractionSpots::FindSpotsInRadius(Pan.ActorLocation,320)) {
                if (Spot.ActorToInteractWith==Pan && Spot.IsActionPossibleHere(GameplayTag::Action_Crafting_Cook_Pan)) {
                    Store.Data.PanSeat=Pan.ActorTransform.InverseTransformPosition(Spot.Location);
                    Store.Data.PanYaw=Spot.GetForwardDirection().Rotation().Yaw-Pan.ActorRotation.Yaw;
                    Store.Data.HasPanSeat=true;break;
                }
            }
        }
        if (!Cooking) {
            FString Key=CanvasKey(Target);
            USceneComponent Anchor;
            if (Store.Anchors.Find(Key,Anchor) && IsValid(Anchor)) {
                Anchor.SetVisibility(false,true);Anchor.DestroyComponent(Anchor.Owner);
            }
            Store.Anchors.Remove(Key);
        }
        if (Index>=0) {
            int Id=Store.Data.Placed[Index].Id;
            if (Cooking) GothicVRPortablePipe::RemovePlaced(Store,Id,Pan);
            else {Store.Easels.Remove(Id);Target.DestroyActor();}
            Store.Data.Placed.RemoveAt(Index);
        } else {
            if (Cooking) {
                Store.Data.CollectedExtras.Add(Target.GetPathName());
                HideOriginal(Target);
            } else {
                auto E=Cast<AVRPlacedEasel>(Target);
                Store.Data.CollectedEasels.Add(E.PlacementId);
                // Later wooden items may never be treated as a missing 376 bridge stand.
                Store.Data.EaselVariantsKnown=true;
                Store.Easels.Remove(E.PlacementId);
                E.DestroyActor();
            }
        }
        return "collected";
    }
}
namespace GothicVRExtraStations
{
    bool UsePan(AGothicVRRuntime VR,AGothicCharacter Hero,AActor Target)
    {
        if (!IsPan(Target) || Focus(Hero)!=Target || !GothicVRPortablePipe::Begin(VR,Hero,7)) return false;
        VR.PortablePipe.Station=Target;return true;
    }
    FString UseFocusedPan(AGothicCharacter Hero,AActor Target)
    {
        if (!IsPan(Target) || Focus(Hero)!=Target) return "unavailable";
        auto ASC=Hero.GetGothicAbilitySystemComponent();
        if (IsValid(ASC) && ASC.TryActivateAbilityByClass(UGameplayAbilityInteract::StaticClass())) return "using";
        return "declined";
    }
}
