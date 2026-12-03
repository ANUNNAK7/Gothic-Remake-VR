// The loose part is an independent physics actor. Only bone visibility changes on the corpse.
class AGothicVRSeveredPart : AGothicVRPoseOwner
{
    UPROPERTY(DefaultComponent, RootComponent) UCapsuleComponent LooseBody;
    UPROPERTY() AGothicCharacter Corpse;
    UPROPERTY() TArray<USkeletalMeshComponent> HiddenMeshes;
    UPROPERTY() TArray<USkinnedAsset> HiddenAssets;
    FName HiddenJoint;
    UPROPERTY() USceneComponent PalmSource;
    UPROPERTY() TArray<UProceduralMeshComponent> GripMeshes;
    TArray<FTransform> GripFrames;
    FName PalmSocket;
    bool GripKinematic=false;
    bool PresentedOnHand=false;
    bool HaveSocketFrame=false;
    bool PresentationDirty=false;
    FVector SocketGripPoint;
    FQuat SocketGripRotation;
    FVector ReleaseLinear,ReleaseAngular;
    float PreviousMotionTime=-1;
    int LooseHand=-1;
    float LastHandSample=-1;
    FVector LastPalm;
    FQuat HandToBody;
    FVector GripOffset;
    bool FirstPalm=false;
    bool TransferAnchor=false;
    bool BladeTouching=false;

    bool BeginLooseGrip(int Hand,FVector At)
    {
        if (Hand<0 || Hand>1 || LooseHand>=0 || !LooseBody.IsSimulatingPhysics()) return false;
        FirstPalm=true; ReleaseRequested=false; TransferAnchor=false; LooseHand=Hand; LastPalm=At;
        GripLocal=LooseBody.GetWorldTransform().InverseTransformPosition(At);
        LastHandSample=GetGameTimeSinceCreation(); return true;
    }
    bool ReleaseRequested=false;
    bool TrackingBroken=false;
    FVector GripLocal, TargetGrip;
    FRotator TargetGripRotation;
    UFUNCTION(BlueprintCallable)
    void BindLoosePalm(int Hand,USceneComponent Source,FName Socket)
    {
        if (Hand!=LooseHand || ReleaseRequested || !IsValid(Source) ||
            Source.GetWorld()!=GetWorld() || Socket==NAME_None || !Source.DoesSocketExist(Socket)) return;
        if (PalmSource==Source && PalmSocket==Socket) return;
        PalmSource=Source; PalmSocket=Socket; HaveSocketFrame=false; PresentationDirty=true;
    }

    void ShowOnPalm(bool Follow)
    {
        if (PresentedOnHand==Follow) return;
        for(int I=0;I<GripMeshes.Num();++I) {
            auto M=GripMeshes[I]; if(!IsValid(M))continue;
            M.AttachToComponent(LooseBody,NAME_None,EAttachmentRule::KeepRelative);
            M.SetRelativeTransform(GripFrames[I]);
            if (Follow) M.AttachToComponent(PalmSource,PalmSocket,EAttachmentRule::KeepWorld);
        }
        PresentedOnHand=Follow;
    }

    void EndHandTick()
    {
        ShowOnPalm(false);
        if(GripKinematic) {
            LooseBody.SetSimulatePhysics(true);
            bool Fresh=!TrackingBroken && GetGameTimeSinceCreation()-PreviousMotionTime<=0.10f &&
                       GetGameTimeSinceCreation()-LastHandSample<=0.15f;
            LooseBody.SetPhysicsLinearVelocity(Fresh ? ReleaseLinear : FVector::ZeroVector,false,NAME_None);
            LooseBody.SetPhysicsAngularVelocityInDegrees(Fresh ? ReleaseAngular : FVector::ZeroVector,false,NAME_None);
        }
        GripKinematic=false; GripMeshes.Reset(); GripFrames.Reset();
        PalmSource=nullptr; PalmSocket=NAME_None; HaveSocketFrame=false; PreviousMotionTime=-1;
        ReleaseLinear=FVector::ZeroVector;ReleaseAngular=FVector::ZeroVector;
        LooseHand=-1; FirstPalm=false; ReleaseRequested=false; TrackingBroken=false;
    }

    bool GripRotationBlocked(FVector At,FQuat Turn)
    {
        TArray<EObjectTypeQuery> Types;Types.Add(EObjectTypeQuery::WorldStatic);
        TArray<AActor> Ignore;Ignore.Add(this);
        TArray<UPrimitiveComponent> Obstacles;
        if(!System::ComponentOverlapComponents(LooseBody,FTransform(Turn,At,GetActorScale3D()),Types,
                    UPrimitiveComponent::StaticClass(),Ignore,Obstacles))return false;
        for(auto C:Obstacles) {
            if(IsValid(C) && !IsValid(Cast<AVolume>(C.GetOwner())) &&
               C.GetCollisionResponseToChannel(ECollisionChannel::ECC_PhysicsBody)==ECollisionResponse::ECR_Block) return true;
        }
        return false;
    }

    void ApplyHandTick()
    {
        if (LooseHand<0) return;
        float Now=GetGameTimeSinceCreation();
        if (HaveSocketFrame && (!IsValid(PalmSource) || PalmSource.GetWorld()!=GetWorld())) TrackingBroken=true;
        if (TrackingBroken || (ReleaseRequested && (!GripKinematic || !HaveSocketFrame)) || Now-LastHandSample>0.35f) {
            EndHandTick(); return;
        }
        if(PresentationDirty){ShowOnPalm(false);PresentationDirty=false;}
        if (!GripKinematic) {
            if (!LooseBody.IsSimulatingPhysics()) {EndHandTick();return;}
            TArray<UProceduralMeshComponent> Meshes;GetComponentsByClass(UProceduralMeshComponent,Meshes);
            for(auto M:Meshes) {
                if (!IsValid(M) || M.GetAttachParent()!=LooseBody) continue;
                GripMeshes.Add(M); GripFrames.Add(M.GetRelativeTransform());
            }
            LooseBody.SetSimulatePhysics(false);
            GripKinematic=true;PreviousMotionTime=Now;
        }
        if (FirstPalm) return;
        FVector Goal=TargetGrip;
        FQuat Turn=TargetGripRotation.Quaternion();
        if (IsValid(PalmSource) && HaveSocketFrame) {
            auto Wrist=PalmSource.GetSocketTransform(PalmSocket,ERelativeTransformSpace::RTS_World);
            Goal=Wrist.TransformPosition(SocketGripPoint);
            Turn=Wrist.Rotator().Quaternion()*SocketGripRotation;
            if (Goal.Distance(TargetGrip)>55.0) {TrackingBroken=true;EndHandTick();return;}
        }
        FVector Previous=GetActorLocation();
        auto OldRotation=GetActorRotation().Quaternion();
        FVector Center=Goal-Turn.RotateVector(GripLocal*GetActorScale3D());
        // A transform sweep covers translation; a long capsule can also reach
        // a wall purely by turning about the grabbed point.
        bool BlockedTurn=false;
        if(LooseBody.GetScaledCapsuleHalfHeight()>LooseBody.GetScaledCapsuleRadius()+0.5f) {
            double Dot=OldRotation.RotateVector(FVector::UpVector).DotProduct(Turn.RotateVector(FVector::UpVector));
            if (Dot<0.99999 && GripRotationBlocked(Center,Turn)) {
                Turn=OldRotation;Center=Goal-Turn.RotateVector(GripLocal*GetActorScale3D());BlockedTurn=true;
            }
        }
        FHitResult Stop;
        SetActorLocationAndRotation(Center,Turn.Rotator(),true,Stop,false);
        ShowOnPalm(IsValid(PalmSource) && HaveSocketFrame && !BlockedTurn && !Stop.bBlockingHit && GetActorLocation().Distance(Center)<0.2);
        float DT=Now-PreviousMotionTime;
        if (DT>0.0001f) {
            ReleaseLinear=((GetActorLocation()-Previous)/DT).GetClampedToMaxSize(1800.0);
            auto Delta=GetActorRotation().Quaternion()*OldRotation.Inverse();
            FVector Axis=FVector(Delta.X,Delta.Y,Delta.Z).GetSafeNormal();
            double W=Delta.W;
            if(W<0.0){W=-W;Axis=-Axis;}
            ReleaseAngular=Axis*Math::Min(1600.0,2.0*Math::RadiansToDegrees(Math::Acos(Math::Clamp(W,0.0,1.0)))/DT);
            PreviousMotionTime=Now;
        }
        if(ReleaseRequested)EndHandTick();
    }
    UFUNCTION(BlueprintCallable)
    void ReleaseLooseGrip(int Hand)
    {
        if (Hand!=LooseHand || Hand<0) return;
        ReleaseRequested=true;
    }
    UFUNCTION(BlueprintCallable)
    bool MoveLooseGrip(int Hand,FVector Palm,FRotator Angle)
    {
        if (Hand!=LooseHand || Hand<0) return false;
        if (ReleaseRequested ||
            Palm.Distance(LastPalm)>55.0 || Palm.Distance(LooseBody.GetWorldTransform().TransformPosition(GripLocal))>125.0)
        {TrackingBroken=true;ReleaseLooseGrip(Hand);return false;}
        auto Q=Angle.Quaternion();
        if (FirstPalm)
        {
            // Snap the selected surface (up to 5 cm away) to the fingers on
            // pickup. A branch severed inside an existing grip keeps its anchor.
            GripOffset=TransferAnchor ? Q.UnrotateVector(LastPalm-Palm) : FVector::ZeroVector;
            HandToBody=Q.Inverse()*LooseBody.GetWorldRotation().Quaternion();
            FirstPalm=false;
        }
        TargetGrip=Palm+Q.RotateVector(GripOffset);
        TargetGripRotation=(Q*HandToBody).Rotator();
        if(IsValid(PalmSource) && !HaveSocketFrame) {
            auto Wrist=PalmSource.GetSocketTransform(PalmSocket,ERelativeTransformSpace::RTS_World);
            SocketGripPoint=Wrist.InverseTransformPosition(TargetGrip);
            SocketGripRotation=Wrist.Rotator().Quaternion().Inverse()*TargetGripRotation.Quaternion();
            HaveSocketFrame=true;
        }
        LastPalm=Palm;LastHandSample=GetGameTimeSinceCreation();return true;
    }

    bool FitCollision(FVector Joint,FName End)
    {
        TArray<UProceduralMeshComponent> Meshes;
        GetComponentsByClass(UProceduralMeshComponent,Meshes);
        TArray<UProceduralMeshComponent> LooseMeshes;
        TArray<FTransform> Frames;
        FVector Low,High;
        for (auto M : Meshes) {
            if (!IsValid(M) || M.GetAttachParent()!=LooseBody || M.GetNumSections()==0) continue;
            auto Bounds=M.GetBounds();
            auto A=Bounds.Origin-Bounds.BoxExtent;
            auto B=Bounds.Origin+Bounds.BoxExtent;
            if (LooseMeshes.IsEmpty()) {Low=A;High=B;}
            else {
                Low=FVector(Math::Min(Low.X,A.X),Math::Min(Low.Y,A.Y),Math::Min(Low.Z,A.Z));
                High=FVector(Math::Max(High.X,B.X),Math::Max(High.Y,B.Y),Math::Max(High.Z,B.Z));
            }
            LooseMeshes.Add(M);Frames.Add(M.GetWorldTransform());
        }
        if (LooseMeshes.IsEmpty()) return false;
        FVector Center=(High+Low)*0.5;
        FVector Along=Center-Joint;
        float Radius=End==n"head" ? 9.0f : 5.5f;
        float HalfHeight=Math::Clamp(float(Along.Size())+Radius*0.45f,Radius,55.0f);
        if (IsValid(Corpse) && !Corpse.IsHuman()) {
            FVector Extent=(High-Low)*0.5;
            Radius=Math::Max(1.0f,float(Math::Min(Extent.X,Math::Min(Extent.Y,Extent.Z))));
            HalfHeight=Math::Max(Radius,float(Along.Size())+0.35f*Radius);
        }
        SetActorLocation(Center);
        if (!Along.IsNearlyZero()) SetActorRotation(FRotator::MakeFromZ(Along.GetSafeNormal()));
        LooseBody.SetCapsuleSize(Radius,HalfHeight,false);
        for (int I=0;I<LooseMeshes.Num();++I) LooseMeshes[I].SetWorldTransform(Frames[I]);
        return true;
    }

    void Launch(FVector Direction,float Speed,FVector Torso)
    {
        // A sweep into a prone torso used to launch the new mesh underneath it.
        // Resolve just the loose object's velocity; keep the body's grip intact.
        FVector Away=(GetActorLocation()-Torso).GetSafeNormal();
        FVector Tangent=Direction-Away*Math::Min(0.0,Direction.DotProduct(Away));
        FVector Travel=(Tangent+Away*0.9+FVector::UpVector*0.18).GetSafeNormal();
        LooseBody.SetPhysicsLinearVelocity(Travel*Math::Clamp(Speed*35.0f,75.0f,180.0f),false,NAME_None);
    }

    UFUNCTION(BlueprintOverride)
    void Tick(float DeltaSeconds)
    {
        if (LooseHand>=0 && GetGameTimeSinceCreation()-LastHandSample>0.35f) ApplyHandTick();
        if (!IsValid(Corpse)) { DestroyActor(); return; }
        if (!IsValid(Corpse.CharacterState) || Corpse.IsDead()) return;
        for (int I=0; I<HiddenMeshes.Num(); ++I)
        {
            auto M=HiddenMeshes[I];
            if (IsValid(M) && M.GetOwner()==Corpse && M.GetSkinnedAsset()==HiddenAssets[I])
                M.UnHideBoneByName(HiddenJoint);
        }
        auto Cuts=UGothicVRBodyCuts::Get(Corpse);
        if (IsValid(Cuts)) {Cuts.Joints.Empty();Cuts.LastSwing=-1;}
        DestroyActor();
    }

    bool InitializeCut(AGothicCharacter Target,FName Bone,FName End)
    {
        if (!IsValid(Target) || !IsValid(Target.CharacterState) || !Target.IsDead() ||
            Target.GetWorld()!=GetWorld()) return false;
        Corpse=Target;
        SetActorHiddenInGame(true);
        TArray<USkeletalMeshComponent> Originals;
        if (!GothicVRPreparedParts::Build(Target,Bone,this,Originals) || Originals.IsEmpty()) return false;
        for (auto M : Originals) {
            if (!IsValid(M) || M.GetOwner()!=Target || M.GetBoneIndex(Bone)<=0 ||
                M.IsBoneHiddenByName(Bone) || !IsValid(M.GetSkinnedAsset())) return false;
        }
        if (!FitCollision(Target.Mesh.GetSocketLocation(Bone),End)) return false;
        LooseBody.SetCollisionObjectType(ECollisionChannel::ECC_PhysicsBody);
        LooseBody.SetCollisionResponseToAllChannels(ECollisionResponse::ECR_Ignore);
        LooseBody.SetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic,ECollisionResponse::ECR_Block);
        LooseBody.SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
        LooseBody.SetEnableGravity(true);
        LooseBody.SetLinearDamping(0.55f);
        LooseBody.SetAngularDamping(1.0f);
        LooseBody.SetSimulatePhysics(true);
        if (!LooseBody.IsSimulatingPhysics()) { return false; }
        // Build106's enum value zero keeps the original physics bodies.
        for (int I=0; I<Originals.Num(); ++I)
        {
            auto M=Originals[I];
            M.HideBoneByName(Bone,EPhysBodyOp(0));
            if (!M.IsBoneHiddenByName(Bone))
            {
                for (int J=0; J<I; ++J) Originals[J].UnHideBoneByName(Bone);
                return false;
            }
        }
        SetActorHiddenInGame(false);
        HiddenJoint=Bone;
        for (auto M : Originals)
        {
            HiddenMeshes.Add(M);
            HiddenAssets.Add(M.GetSkinnedAsset());
        }
        SetActorTickInterval(0.5f);
        return true;
    }
}

namespace GothicVRSeveredPart
{
    bool Inside(USkeletalMeshComponent Mesh,FName Point,FName Parent)
    {
        if (!IsValid(Mesh) || Parent==NAME_None) return false;
        FName Joint=Point;
        for (int I=0;I<64 && Mesh.GetBoneIndex(Joint)>=0;I++) {
            if (Joint==Parent) return true;
            Joint=Mesh.GetParentBone(Joint);
        }
        return false;
    }

    FName Distal(FName Bone)
    {
        if (Bone==n"head" || Bone==n"neck_01") return n"head";
        if (Bone==n"upperarm_l" || Bone==n"lowerarm_l" || Bone==n"hand_l") return n"hand_l";
        if (Bone==n"upperarm_r" || Bone==n"lowerarm_r" || Bone==n"hand_r") return n"hand_r";
        if (Bone==n"thigh_l" || Bone==n"calf_l" || Bone==n"foot_l") return n"foot_l";
        if (Bone==n"thigh_r" || Bone==n"calf_r" || Bone==n"foot_r") return n"foot_r";
        return NAME_None;
    }

    FName CutFor(AGothicCharacter Target,FName ContactBone)
    {
        if (!GothicVRPreparedParts::Supports(Target) || !IsValid(Target.CharacterState) || !Target.IsDead()) return NAME_None;
        if (!Target.IsHuman()) {
            FName Zone=ContactBone;
            for (int I=0;I<32 && Target.Mesh.GetBoneIndex(Zone)>0;++I) {
                if (GothicVRPreparedParts::HasPreparedJoint(Target,Zone)) return Zone;
                Zone=Target.Mesh.GetParentBone(Zone);
            }
            return NAME_None;
        }
        FName Bone=ContactBone;
        FName Joint=Bone;
        for (int I=0; I<32 && Joint!=NAME_None && Target.Mesh.GetBoneIndex(Joint)>=0; ++I)
        {
            if (Joint==n"head") { Bone=n"head"; break; }
            Joint=Target.Mesh.GetParentBone(Joint);
        }
        FName End=Distal(Bone);
        if (End==NAME_None || Target.Mesh.GetBoneIndex(Bone)<=0 ||
            Target.Mesh.GetBoneIndex(End)<0 || Target.Mesh.IsBoneHiddenByName(Bone)) return NAME_None;
        return Bone;
    }
}


// Only successful cuts reserve anatomy. This also prevents creating a full
// forearm later if its hand has already been removed.
class UGothicVRBodyCuts : UActorComponent
{
    TArray<FName> Joints;
    int LastSwing=-1;
    bool ContainsBranch(USkeletalMeshComponent Mesh,FName Bone) const
    {
        for (auto Previous : Joints) {
            if (GothicVRSeveredPart::Inside(Mesh,Bone,Previous) ||
                GothicVRSeveredPart::Inside(Mesh,Previous,Bone)) return true;
        }
        return false;
    }
}
