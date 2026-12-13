// The loose part is an independent physics actor. Only bone visibility changes on the corpse.
class AGothicVRSeveredPart : AGothicVRPoseOwner
{
    UPROPERTY(DefaultComponent, RootComponent) UCapsuleComponent LooseBody;
    UPROPERTY() AGothicCharacter Corpse;
    UPROPERTY() TArray<USkeletalMeshComponent> HiddenMeshes;
    UPROPERTY() TArray<USkinnedAsset> HiddenAssets;
    FName HiddenJoint;
    UPROPERTY() TArray<FVRJawSurface> JawSurfaces;
    UPROPERTY() AGothicVRRuntime JawDriver;
    FVRJawTouch JawContact;
    FVector JawLastLocation,JawVelocity,JawLastDirection;
    float JawAngularRate=0;
    float JawAngle=0,JawSpeed=0,JawDrawn=0,NextPulse=0;
    bool JawSampled=false,JawResting=false;
    void SetJawResting(bool Rest)
    {
        if (JawResting==Rest || JawSurfaces.IsEmpty()) return;
        JawResting=Rest;
        SetActorTickInterval(Rest ? 0.20f : 1.0f/30.0f);
    }
    void AddJawSurface(UProceduralMeshComponent Mesh,int Section,const FVRJawSource&in Source,int Row,
        const TArray<FVector>&in P,const TArray<FVector>&in N,const TArray<FVector2D>&in UV,const TArray<FProcMeshTangent>&in T)
    {
        FVRJawSurface S;
        int Start=Source.Offsets[Row];
        if(Source.StockMorph) {
            FGothicVRPartReader Reader=Source.Reader;
            Reader.Offset=Start;
            int Active=Reader.Word();
            for(int M=0;M<Active;++M) {
                int Vertex=Reader.Word();
                if(Vertex<0 || Vertex>=P.Num())return;
                double DX=Reader.SignedWord()*0.01;
                double DY=Reader.SignedWord()*0.01;
                double DZ=Reader.SignedWord()*0.01;
                S.Moving.Add(Vertex);S.Weights.Add(1.0f);S.StockDeltas.Add(FVector(DX,DY,DZ));
            }
            if(Reader.Failed || Reader.PackedRange>255)return;
        } else for (int I=0;I<P.Num();++I) {
            int W=Source.Reader.Text[Start+I]-256;
            if (W<0 || W>255) return;
            if (W>0) {S.Moving.Add(I);S.Weights.Add(W/255.0f);}
        }
        if (S.Moving.IsEmpty()) return;
        S.Mesh=Mesh;S.Section=Section;S.Pivot=Source.Pivot;S.Axis=Source.Axis;S.Lever=Source.Lever;
        S.P=P;S.N=N;S.T=T;S.UV=UV;S.DrawP=P;S.DrawN=N;S.DrawT=T;
        if(JawSurfaces.IsEmpty() || JawSurfaces[0].Mesh==Mesh){
            int Stride=1+int((S.Moving.Num()-1)/80.0);
            auto Rotation=FQuat(Source.Axis,Math::DegreesToRadians(double(28)));
            double Peak=0;
            if(Source.StockMorph){
                for(int M=0;M<S.StockDeltas.Num();++M){
                    double Magnitude=S.StockDeltas[M].SizeSquared();
                    if(Magnitude>Peak)Peak=Magnitude;
                }
            }
            double Best=-100000;
            int Lead=-1;
            for(int H=0;H<S.Moving.Num();++H){
                if(Source.StockMorph){
                    if(S.StockDeltas[H].SizeSquared()<Peak*.4225)continue;
                }else if(S.Weights[H]<.65f)continue;
                FVector D=P[S.Moving[H]]-Source.Pivot;
                double Value=D.DotProduct(Source.Lever)-.25*Math::Abs(D.DotProduct(Source.Axis));
                if(Value>Best){Best=Value;Lead=H;}
            }
            for(int J=-Stride;J<S.Moving.Num();J+=Stride){
                int K=J<0 ? Lead : J;
                if(K<0 || S.Weights[K]<.38f)continue;
                FVector Site=P[S.Moving[K]];
                FVector Relative=Site-Source.Pivot;
                FVector Offset;
                if(Source.StockMorph)Offset=S.StockDeltas[K];
                else Offset=(Rotation.RotateVector(Relative)-Relative)*S.Weights[K];
                if(Offset.SizeSquared()>=.16)JawContact.Add(Site,Offset,J<0);
            }
            JawContact.Bounds();
        }
        JawSurfaces.Add(S);
    }
    void MoveJaw(float Dt)
    {
        if (JawSurfaces.IsEmpty() || Dt<=0.001f || !IsValid(JawSurfaces[0].Mesh)) return;
        auto& Main=JawSurfaces[0];
        auto Frame=Main.Mesh.GetWorldTransform();
        auto Location=Frame.TransformPosition(Main.Pivot);
        FVector Force=FVector(0,0,-980);
        auto Travel=Location-JawLastLocation;
        FVector SampleVelocity=FVector::ZeroVector;
        if (JawSampled && Dt<0.15f && Travel.SizeSquared()<60.0*60.0) {
            SampleVelocity=Travel/Dt;
            Force-=(SampleVelocity-JawVelocity).GetClampedToMaxSize(1500.0*Dt)/Dt;
        }
        JawLastLocation=Location;JawVelocity=SampleVelocity;JawSampled=true;
        // A wrist can rotate about the hinge with almost no translation.
        // Transfer angular acceleration to the free lower jaw in that case.
        FVector Direction=Frame.TransformVectorNoScale(Main.Lever).GetSafeNormal();
        FVector Hinge=Frame.TransformVectorNoScale(Main.Axis).GetSafeNormal();
        float HingeAcceleration=0;
        float Rate=0;
        if (Dt<0.15f && !JawLastDirection.IsNearlyZero() && Direction.DotProduct(JawLastDirection)>0.65) {
            double Sine=JawLastDirection.CrossProduct(Direction).DotProduct(Hinge);
            Rate=float(Math::RadiansToDegrees(Math::Atan2(Sine,JawLastDirection.DotProduct(Direction)))/Dt);
            HingeAcceleration=Math::Clamp((JawAngularRate-Rate)/Dt,-1600.0f,1600.0f);
        }
        JawAngularRate=Rate;
        JawLastDirection=Direction;
        auto Local=Frame.InverseTransformVectorNoScale(Force);
        double Torque=Main.Lever.CrossProduct(Local).DotProduct(Main.Axis);
        float Goal=Math::Clamp(float(Torque*(21.0/980.0)),0.0f,28.0f);
        bool Nearby=JawContact.Sample(JawDriver,LooseHand,Frame,JawDrawn,Dt);
        if(JawContact.Signal!=0 && IsValid(JawDriver)){
            JawDriver.JawPulse=JawDriver.JawPulse | JawContact.Signal;
            JawDriver.JawPulseAt=JawDriver.GetGameTimeSinceCreation();
        }
        bool Pressed=Math::Abs(JawContact.Drive)>.05f;
        float TouchGoal=Pressed ? Math::Clamp(JawDrawn+JawContact.Drive,0.0f,28.0f) : 0.0f;
        // Bounded steps keep impacts and delayed ticks stable at both angle stops.
        // Skip only exact equilibrium. Sampling, sleep transitions and any
        // pending redraw still run, including the first touch after sleep.
        bool Settled=!Pressed && Goal==JawAngle && JawSpeed==0 && HingeAcceleration==0;
        float Remaining=Settled ? 0.0f : Math::Min(Dt,0.12f);
        while (Remaining>0.0001f) {
            float Step=Math::Min(Remaining,0.012f);
            if(Pressed)
                JawSpeed+=((TouchGoal-JawAngle)*530.0f-JawSpeed*28.0f)*Step;
            JawSpeed+=((Goal-JawAngle)*92.0f-JawSpeed*11.5f+HingeAcceleration*1.45f)*Step;
            JawAngle=Math::Clamp(JawAngle+JawSpeed*Step,0.0f,28.0f);
            if ((JawAngle<=0 && JawSpeed<0) || (JawAngle>=28 && JawSpeed>0)) JawSpeed=0;
            Remaining-=Step;
        }
        SetJawResting(!Nearby && LooseHand<0 && !LooseBody.IsAnyRigidBodyAwake() && Math::Abs(JawSpeed)<1.0f && Math::Abs(Goal-JawAngle)<0.25f);
        if (Math::Abs(JawAngle-JawDrawn)<0.20f) return;
        for (int I=0;I<JawSurfaces.Num();++I)
            if (IsValid(JawSurfaces[I].Mesh)) JawSurfaces[I].Draw(JawAngle);
        JawDrawn=JawAngle;
    }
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
    UPROPERTY() UProceduralMeshComponent StumpSource;
    UPROPERTY() TArray<UProceduralMeshComponent> RetainedSections;
    UPROPERTY() UNiagaraSystem StumpSplash;
    FLinearColor StumpColor;
    FVector SplashOffset;
    FRotator SplashFacing;
    float BleedUntil=-1;
    int StumpPulses=0;

    int FloorDropsCreated=0;
    float NextFloorProbe=0;
    TWeakObjectPtr<UPrimitiveComponent> DropSurface;
    FVector DropPoint,DropNormal,DropDirection;
    bool PoolNext=false;

    // Predict the centre of one pulse, without polling Niagara or ticking
    // individual droplets. Stop at the first blocker, even if it is a wall.
    void StumpFloorDrop()
    {
        float Now=GetGameTimeSinceCreation();
        if (FloorDropsCreated>=3 || Now<NextFloorProbe) return;
        NextFloorProbe=Now+1.25f;
        auto Frame=StumpSource.GetWorldTransform();
        FVector Origin=Frame.TransformPosition(SplashOffset);
        FVector Aim=Frame.TransformVectorNoScale(SplashFacing.Vector());
        float Strength=Math::Clamp((BleedUntil-Now)/5.0f,0.0f,1.0f);
        FVector V=Aim*(75.0+100.0*Strength);
        V.Z=Math::Clamp(V.Z,-50.0,65.0)+25.0;
        TArray<AActor> Ignore;Ignore.Add(this);Ignore.Add(Corpse);
        TArray<EObjectTypeQuery> Types;Types.Add(EObjectTypeQuery::WorldStatic);
        FVector Start=Origin+FVector(0,0,3);
        for (int I=1;I<=6;++I) {
            double T=0.13*I;
            FVector End=Origin+V*T-FVector(0,0,490.0*T*T);
            FHitResult Floor;
            if (System::LineTraceSingleForObjects(Start,End,Types,true,Ignore,EDrawDebugTrace::None,Floor,true)) {
                auto Ground=Floor.GetComponent();
                if (!Floor.bBlockingHit || Floor.bStartPenetrating || Floor.ImpactNormal.Z<0.42 ||
                    !IsValid(Ground) || !IsValid(Ground.GetOwner()) || IsValid(Cast<AVolume>(Ground.GetOwner()))) return;
                DropPoint=Floor.ImpactPoint;DropNormal=Floor.ImpactNormal;
                DropSurface=Ground;DropDirection=Aim;
                PoolNext=Strength<0.55f && DropNormal.Z>0.88;
                float Flight=Math::Max(0.02f,float(0.13*(I-1+Floor.Time)));
                System::SetTimer(this,n"LandStumpDrop",Flight,false,false,Flight);
                return;
            }
            Start=End;
        }
    }

    UFUNCTION()
    void LandStumpDrop()
    {
        auto Ground=DropSurface.Get();
        DropSurface=nullptr;
        if (!IsValid(Ground) || !IsValid(Ground.GetOwner()) || Ground.GetWorld()!=GetWorld() ||
            !IsValid(Corpse) || !IsValid(Corpse.CharacterState) || !Corpse.IsDead() || FloorDropsCreated>=3) return;
        auto Lib=UGothicVRCutLibrary::Get();
        if (!IsValid(Lib)) return;
        for (int I=Lib.FloorMarks.Num()-1;I>=0;--I) {
            auto Other=Lib.FloorMarks[I];
            if (!IsValid(Other)) {Lib.FloorMarks.RemoveAt(I);continue;}
            if (Other.GetAttachParent()==Ground && Other.GetWorldLocation().Distance(DropPoint)<10) return;
        }
        auto Material=GothicVRBloodPalette::GroundMark(Lib,PoolNext);
        if (!IsValid(Material)) return;
        auto Drop=UDecalComponent::Create(Ground.GetOwner());
        if (!IsValid(Drop)) return;
        Drop.AttachToComponent(Ground,NAME_None,EAttachmentRule::KeepWorld);
        if (Drop.GetAttachParent()!=Ground) {Drop.DestroyComponent(Drop);return;}
        // Landscape can be scaled by 100. Keep the projector in world cm.
        Drop.SetWorldScale3D(FVector(1.0));
        Drop.DecalSize=PoolNext ? FVector(5,19,22) : FVector(5,24,32);
        Drop.SetWorldLocationAndRotation(DropPoint+DropNormal*0.25,FRotator::MakeFromXZ(-DropNormal,DropDirection));
        Drop.SetDecalMaterial(Material);Drop.SetFadeScreenSize(0.0075f);
        GothicVRBloodPalette::GroundTint(Drop,StumpColor,PoolNext);
        // The owner can be a whole landscape. Never let a fading decal kill it.
        Drop.SetFadeOut(60.0f,5.0f,false);
        if (Lib.FloorMarks.Num()>=24) {
            auto Old=Lib.FloorMarks[0];Lib.FloorMarks.RemoveAt(0);
            if (IsValid(Old)) Old.DestroyComponent(Old);
        }
        Lib.FloorMarks.Add(Drop);++FloorDropsCreated;
        if (IsValid(StumpSplash)) {
            auto FX=Niagara::SpawnSystemAtLocation(StumpSplash,DropPoint,DropNormal.Rotation(),
                FVector(PoolNext ? 0.028 : 0.05),true,false);
            if (IsValid(FX)) {GothicVRBloodPalette::ColorBurst(FX,StumpColor);FX.Activate(true);}
        }
    }

    void PulseStump()
    {
        float Remaining=BleedUntil-GetGameTimeSinceCreation();
        if (Remaining<=0 || !IsValid(Corpse) || !Corpse.IsDead() ||
            !IsValid(StumpSource) || !IsValid(StumpSource.GetAttachParent()) ||
            StumpSource.GetAttachParent().GetOwner()!=Corpse || !IsValid(StumpSplash)) {
            StumpSource=nullptr; StumpSplash=nullptr; return;
        }
        auto FX=Niagara::SpawnSystemAttached(StumpSplash,StumpSource,NAME_None,SplashOffset,
            SplashFacing,EAttachLocation::KeepRelativeOffset,true,false);
        if (IsValid(FX)) {
            FX.SetAbsolute(false,false,true);
            FX.SetWorldScale3D(FVector(0.055+0.095*Math::Clamp(Remaining/5.0f,0.0f,1.0f)));
            GothicVRBloodPalette::ColorBurst(FX,StumpColor);
            FX.Activate(true); ++StumpPulses; StumpFloorDrop();
        }
    }

    void StartStumpPulses()
    {
        if (Corpse.Mesh.GetSkinnedAsset().GetPathName().ToLower().Contains("golem")) return;
        TArray<UProceduralMeshComponent> Meshes;
        GetComponentsByClass(UProceduralMeshComponent,Meshes);
        double Largest=0;
        for (auto M : Meshes) {
            if (!IsValid(M) || RetainedSections.Contains(M) || M.GetNumSections()==0 || !IsValid(M.GetAttachParent()) ||
                M.GetAttachParent().GetOwner()!=Corpse) continue;
            auto B=M.GetBounds();
            if (B.SphereRadius<=Largest) continue;
            Largest=B.SphereRadius; StumpSource=M;
            auto Frame=M.GetWorldTransform();
            SplashOffset=Frame.InverseTransformPosition(B.Origin);
            FVector Out=Frame.InverseTransformVectorNoScale(GetActorLocation()-B.Origin);
            SplashFacing=Out.GetSafeNormal().Rotation();
        }
        if (!IsValid(StumpSource)) return;
        if (!GothicVRBloodPalette::Sample(Corpse,StumpColor)) return;
        StumpSplash=GothicVRBloodPalette::Burst(StumpColor);
        BleedUntil=GetGameTimeSinceCreation()+5.0f;
        PulseStump();
    }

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
        if (LooseHand>=0) SetJawResting(false);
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
        if (!IsValid(Corpse.CharacterState)) return;
        if (Corpse.IsDead()) {
            MoveJaw(DeltaSeconds);
            float Now=GetGameTimeSinceCreation();
            if (IsValid(StumpSource) && Now>=NextPulse) {PulseStump();NextPulse=Now+0.5f;}
            return;
        }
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
        SetActorTickInterval(JawSurfaces.IsEmpty() ? 0.5f : 1.0f/30.0f);
        NextPulse=GetGameTimeSinceCreation()+0.5f;
        StartStumpPulses();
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
