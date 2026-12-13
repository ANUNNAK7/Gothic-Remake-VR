// Registered on successful detachment. The same fitted Chaos body serves the
// hand and the blade; the remaining character is never a target of these calls.
class UGothicVRLooseParts : UActorComponent
{
    UPROPERTY() TArray<AGothicVRSeveredPart> Pieces;
    UPROPERTY() int BladePushes=0;
    UPROPERTY() UPhysicsHandleComponent TipHandle;
    UPROPERTY() AGothicVRSeveredPart PinnedPiece;
    UPROPERTY() AGothicVRSeveredPart OfferedPiece;
    UPROPERTY() UWeaponMeleeDefinition PinWeapon;
    FVector PinLocal;
    float PinInset=0;
    float Withdrawal=0;
    int BladePins=0;

    void ReleaseBlade()
    {
        if (IsValid(TipHandle) && IsValid(TipHandle.GetGrabbedComponent())) TipHandle.ReleaseComponent();
        PinnedPiece=nullptr; OfferedPiece=nullptr; PinWeapon=nullptr;
        Withdrawal=0; PinInset=0;
    }

    bool Pin(AGothicVRSeveredPart P,UWeaponMeleeDefinition Weapon,FVector Point,FVector Tip,FVector Axis)
    {
        if (IsValid(PinnedPiece) || P.LooseHand>=0 || !P.LooseBody.IsSimulatingPhysics()) return false;
        if (!IsValid(TipHandle)) TipHandle=UPhysicsHandleComponent::Create(GetOwner());
        if (!IsValid(TipHandle)) return false;
        TipHandle.SetLinearStiffness(1700.0f);
        TipHandle.SetLinearDamping(130.0f);
        TipHandle.GrabComponentAtLocation(P.LooseBody,NAME_None,Point);
        if (TipHandle.GetGrabbedComponent()!=P.LooseBody) { ReleaseBlade(); return false; }
        PinLocal=P.LooseBody.GetWorldTransform().InverseTransformPosition(Point);
        PinInset=Math::Clamp(float((Tip-Point).DotProduct(Axis)),0.0f,9.0f);
        PinWeapon=Weapon; PinnedPiece=P; OfferedPiece=nullptr; Withdrawal=0; ++BladePins;
        TipHandle.SetTargetLocation(Tip-Axis*PinInset);
        return true;
    }

    void RegisterPiece(AGothicVRSeveredPart P)
    {
        if (IsValid(P) && P.GetWorld()==GetWorld() && !Pieces.Contains(P)) {
            Pieces.Add(P);
            if(!P.JawSurfaces.IsEmpty())P.JawDriver=Cast<AGothicVRRuntime>(GetOwner());
        }
    }
    UPROPERTY() AGothicVRSeveredPart LeftGrip;
    UPROPERTY() AGothicVRSeveredPart RightGrip;
    void TickGrips()
    {
        if (IsValid(LeftGrip) && LeftGrip.LooseHand==0) LeftGrip.ApplyHandTick();
        if (IsValid(RightGrip) && RightGrip.LooseHand==1) RightGrip.ApplyHandTick();
        if (!IsValid(LeftGrip) || LeftGrip.LooseHand!=0) LeftGrip=nullptr;
        if (!IsValid(RightGrip) || RightGrip.LooseHand!=1) RightGrip=nullptr;
    }
    UFUNCTION(BlueprintCallable)
    AGothicVRSeveredPart HeldPiece(int Hand)
    {
        if (Hand==0 && IsValid(LeftGrip) && LeftGrip.LooseHand==0) return LeftGrip;
        if (Hand==1 && IsValid(RightGrip) && RightGrip.LooseHand==1) return RightGrip;
        return nullptr;
    }
    bool ReservePiece(AGothicVRSeveredPart P,int Hand,FVector At)
    {
        if (!P.BeginLooseGrip(Hand,At)) return false;
        if (PinnedPiece==P) ReleaseBlade();
        if (Hand==0) LeftGrip=P; else RightGrip=P;
        return true;
    }
    bool TransferPiece(AGothicVRSeveredPart P,int Hand,FVector At)
    {
        if (!IsValid(P) || !Pieces.Contains(P) || IsValid(HeldPiece(Hand))) return false;
        FVector Surface;
        float Gap=P.LooseBody.GetClosestPointOnCollision(At,Surface,NAME_None);
        if (Gap<0 || Gap>14.0f) return false;
        bool Reserved=ReservePiece(P,Hand,Gap>0 ? Surface : At);
        if(Reserved)P.TransferAnchor=true;
        return Reserved;
    }
    UFUNCTION(BlueprintCallable)
    AGothicVRSeveredPart GrabNear(int Hand,FVector Palm,float Limit)
    {
        if (Hand<0 || Hand>1 || IsValid(HeldPiece(Hand))) return nullptr;
        AGothicVRSeveredPart Best;FVector BestPoint;
        float Nearest=Math::Clamp(Limit,0.0f,5.0f);
        for (int I=Pieces.Num()-1;I>=0;--I) {
            auto P=Pieces[I];
            if (!IsValid(P)) {Pieces.RemoveAt(I);continue;}
            if (P.LooseHand>=0 || P.GetActorLocation().Distance(Palm)>P.LooseBody.GetScaledCapsuleHalfHeight()+6.0) continue;
            FVector Point;
            float Gap=P.LooseBody.GetClosestPointOnCollision(Palm,Point,NAME_None);
            if (Gap<0 || Gap>=Nearest) continue;
            Best=P; BestPoint=Gap>0 ? Point : Palm; Nearest=Gap;
        }
        if (IsValid(Best) && ReservePiece(Best,Hand,BestPoint)) return Best;
        return nullptr;
    }

    void Blade(FVector OldA,FVector OldB,FVector A,FVector B,float Radius,float Dt,bool Fresh,
               UWeaponMeleeDefinition Pointed=nullptr,bool TipGesture=false)
    {
        FVector Forward=(B-A).GetSafeNormal();
        if (!Fresh || !IsValid(Pointed) || Dt<=0.001f || Forward.IsNearlyZero() ||
            (IsValid(PinWeapon) && Pointed!=PinWeapon)) ReleaseBlade();
        if (IsValid(PinnedPiece)) {
            auto Body=PinnedPiece.LooseBody;
            FVector Goal=B-Forward*PinInset;
            Withdrawal=Math::Max(0.0f,Withdrawal-float((B-OldB).DotProduct(Forward)));
            if (!IsValid(Body) || !IsValid(TipHandle) || TipHandle.GetGrabbedComponent()!=Body ||
                PinnedPiece.LooseHand>=0 || Withdrawal>7.0f ||
                Body.GetWorldTransform().TransformPosition(PinLocal).Distance(Goal)>42.0) ReleaseBlade();
            else TipHandle.SetTargetLocation(Goal);
        }
        for (int I=Pieces.Num()-1;I>=0;--I) {
            auto P=Pieces[I];
            if (!IsValid(P)) {Pieces.RemoveAt(I);continue;}
            if (P==PinnedPiece) continue;
            if (Fresh && IsValid(Pointed) && !IsValid(PinnedPiece) && Dt>0.001f &&
                P.GetGameTimeSinceCreation()>0.20f && P.GetActorLocation().Distance(B)<P.LooseBody.GetScaledCapsuleHalfHeight()+8.0) {
                FVector Surface;
                float Gap=P.LooseBody.GetClosestPointOnCollision(B,Surface,NAME_None);
                bool Inside=Gap>=0.0f && Gap<=Radius;
                if (Inside && P.LooseHand>=0) {OfferedPiece=P;PinWeapon=Pointed;}
                else if (Inside && (OfferedPiece==P || TipGesture) &&
                    Pin(P,Pointed,Gap>0 ? Surface : B,B,Forward)) continue;
                else if (OfferedPiece==P) OfferedPiece=nullptr;
            } else if (P==OfferedPiece) OfferedPiece=nullptr;
            if (!Fresh || Dt<=0.001f || P.LooseHand>=0 || !P.LooseBody.IsSimulatingPhysics() ||
                P.GetGameTimeSinceCreation()<0.20f || P.GetActorLocation().Distance(A)>230) {
                P.BladeTouching=false;continue;
            }
            auto Body=P.LooseBody;
            FVector Center=Body.GetWorldLocation(); float R=Body.GetScaledCapsuleRadius();
            FVector Ext=Body.GetUpVector()*Math::Max(0.0f,float(Body.GetScaledCapsuleHalfHeight())-R);
            FVector V=Ext*2.0; FVector C=Center-Ext;
            double VV=V.SizeSquared(); bool Hit=false;
            // Each sample uses the final, wall-constrained blade segment.
            float Dist=float(Math::Max((A-OldA).Size(),(B-OldB).Size()));
            if (Dist>45.0f) {P.BladeTouching=false;continue;}
            int Steps=Math::Clamp(Math::CeilToInt(Dist/Math::Max(R,2.0f)),1,10);
            for (int J=1;J<=Steps;++J) {
                double T=double(J)/Steps;
                FVector S=OldA+(A-OldA)*T;
                FVector U=OldB+(B-OldB)*T-S;
                FVector W=S-C;double UU=U.SizeSquared();
                if (UU<1.0) continue;
                double UV=U.DotProduct(V),UW=U.DotProduct(W),VW=V.DotProduct(W);
                double Den=UU*VV-UV*UV;
                double Along=Den>0.00001 ? Math::Clamp((UV*VW-VV*UW)/Den,0.0,1.0) : 0.0;
                double Axis=VV>0.00001 ? Math::Clamp((UV*Along+VW)/VV,0.0,1.0) : 0.0;
                Along=Math::Clamp((UV*Axis-UW)/UU,0.0,1.0);
                FVector OnBlade=S+U*Along;FVector OnAxis=C+V*Axis;
                if (OnBlade.Distance(OnAxis)>Radius+R) continue;
                FVector Travel=(A-OldA)*(1.0-Along)+(B-OldB)*Along;
                if (Travel.Size()<8.0*Dt) continue;
                FVector Relative=Travel/Dt-Body.GetPhysicsLinearVelocity(NAME_None);
                FVector Toward=OnAxis-OnBlade;
                if (!Toward.IsNearlyZero() && Relative.DotProduct(Toward)<0) continue;
                if (Relative.Size()<12.0) continue;
                Hit=true;
                if (TipGesture && IsValid(Pointed) && !IsValid(PinnedPiece) && Along>0.88 &&
                    Pin(P,Pointed,OnBlade,B,Forward)) break;
                if (!P.BladeTouching) {
                    Body.AddImpulseAtLocation(Relative.GetClampedToMaxSize(240.0f)*Body.GetMass()*0.72,OnBlade,NAME_None);
                    BladePushes++;
                }
                else {
                    // Continue pushing while the tracked edge is moving into
                    // the piece. Match its normal velocity with a bounded drive.
                    FVector N=Toward.IsNearlyZero() ? Travel.GetSafeNormal() : Toward.GetSafeNormal();
                    double Closing=Math::Clamp(Relative.DotProduct(N),0.0,180.0);
                    Body.AddImpulseAtLocation(N*Closing*Body.GetMass()*Math::Min(1.0f,9.0f*Dt),OnBlade,NAME_None);
                }
                break;
            }
            P.BladeTouching=Hit;
        }
    }
}
