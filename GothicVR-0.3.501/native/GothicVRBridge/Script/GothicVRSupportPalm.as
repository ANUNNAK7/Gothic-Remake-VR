// The visible left hand is a poseable copy of the hero with its hand bone
// enlarged to compensate for the component's 0.001 scale. Keep the finger
// targets in wrist space, independent of both scales and of copied animation.
class UVRSupportPalmCache : UActorComponent
{
    UPROPERTY() USkinnedAsset Model;
    TArray<FName> Bones;
    TArray<FQuat> WristRelative;

    // Fit only the two pinching digits once, after the hand has taken its
    // usual paper pose. The two distal pads straddle the actual print plane.
    TArray<FName> PinBones;
    TArray<FQuat> PinAngles;
    FVector PinPoint(UPoseableMeshComponent Hand,FName Bone) const
    {
        // Socket transforms can still reflect the render pose of the last tick.
        return Hand.GetBoneTransformByName(Bone,EBoneSpaces::WorldSpace).Location;
    }
    bool PinDigit(UPoseableMeshComponent Hand,FName A,FName B,FName C,FVector Goal)
    {
        FVector Root=PinPoint(Hand,A),Joint=PinPoint(Hand,B),End=PinPoint(Hand,C);
        FVector Forward=(Goal-Root).GetSafeNormal();
        double L=Root.Distance(Joint),R=Joint.Distance(End)+.85;
        double D=Math::Clamp(Goal.Distance(Root),Math::Abs(L-R)+.01,L+R-.01);
        FVector Bend=Joint-Root;
        Bend=(Bend-Forward*Bend.DotProduct(Forward)).GetSafeNormal();
        if(Bend.IsNearlyZero() || Forward.IsNearlyZero() || D<.1)return false;
        double X=(L*L+D*D-R*R)/(2*D);
        FVector Elbow=Root+Forward*X+Bend*Math::Sqrt(Math::Max(.0,L*L-X*X));
        FQuat Wrist=Hand.GetBoneTransformByName(n"hand_l",EBoneSpaces::WorldSpace).Rotation;
        for(int I=0;I<3;I++){
            FName Bone=I==0 ? A : I==1 ? B : C;
            FVector Old=(I==0 ? Joint-Root : End-Joint).GetSafeNormal();
            FVector Aim=(I==0 ? Elbow-Root : Root+Forward*D-Elbow).GetSafeNormal();
            FVector Axis=Old.CrossProduct(Aim);
            FQuat Swing(Axis.X,Axis.Y,Axis.Z,1+Old.DotProduct(Aim));
            if(Swing.SizeSquared()<.000001)return false;
            Swing.Normalize();
            PinBones.Add(Bone);
            PinAngles.Add(Wrist.Inverse()*Swing*Hand.GetBoneTransformByName(Bone,EBoneSpaces::WorldSpace).Rotation);
        }
        return true;
    }
    bool Pin(UPoseableMeshComponent Hand,FVector Normal)
    {
        PinBones.Empty();PinAngles.Empty();
        if(!Hand.DoesSocketExist(n"index_03_l") || !Hand.DoesSocketExist(n"thumb_03_l") || Normal.IsNearlyZero())return false;
        FVector T=PinPoint(Hand,n"thumb_03_l"),I=PinPoint(Hand,n"index_03_l");
        FVector A=PinPoint(Hand,n"thumb_01_l"),B=PinPoint(Hand,n"index_01_l");
        FVector J=PinPoint(Hand,n"thumb_02_l"),K=PinPoint(Hand,n"index_02_l");
        double Thumb=A.Distance(J)+J.Distance(T)+.82,Index=B.Distance(K)+K.Distance(I)+.82;
        FVector Face=Normal.GetSafeNormal()*(Normal.DotProduct(T-I)<0 ? -.88 : .88);
        FVector Mid=(T+I)*.5+((T-J).GetSafeNormal()+(I-K).GetSafeNormal())*.425;
        // Project into the reach of both chains without scaling a joint.
        for(int Iteration=0;Iteration<5;Iteration++){
            if((Mid+Face).Distance(A)>Thumb)Mid=A+(Mid+Face-A).GetSafeNormal()*Thumb-Face;
            if((Mid-Face).Distance(B)>Index)Mid=B+(Mid-Face-B).GetSafeNormal()*Index+Face;
        }
        return PinDigit(Hand,n"thumb_01_l",n"thumb_02_l",n"thumb_03_l",Mid+Face) &&
            PinDigit(Hand,n"index_01_l",n"index_02_l",n"index_03_l",Mid-Face) && ApplyPin(Hand);
    }
    bool ApplyPin(UPoseableMeshComponent Hand)
    {
        if(PinAngles.Num()!=6)return false;
        FQuat Wrist=Hand.GetBoneTransformByName(n"hand_l",EBoneSpaces::ComponentSpace).Rotation;
        for(int I=0;I<6;I++)
            Hand.SetBoneRotationByName(PinBones[I],(Wrist*PinAngles[I]).Rotator(),EBoneSpaces::ComponentSpace);
        return true;
    }

    FTransform RestAtWrist(UPoseableMeshComponent Hand,FName StartBone) const
    {
        FTransform Result;
        FName Bone=StartBone;
        while(Bone!=n"hand_l" && Bone!=NAME_None){
            int Index=Hand.GetBoneIndex(Bone);
            if(Index<0)break;
            Result=Result*Hand.GetRefPoseTransform(Index);
            Bone=Hand.GetParentBone(Bone);
        }
        return Result;
    }
    bool Prepare(UPoseableMeshComponent Hand)
    {
        Bones.Empty();WristRelative.Empty();
        FVector Index=RestAtWrist(Hand,n"index_01_l").Location;
        FVector Across=RestAtWrist(Hand,n"pinky_01_l").Location-Index;
        FVector Normal=Index.CrossProduct(Across).GetSafeNormal();
        if(Normal.IsNearlyZero())return false;
        FQuat ReferencePlane=FRotator::MakeFromXZ(Index,Normal).Quaternion();
        TArray<FString> Fingers;Fingers.Add("index");Fingers.Add("middle");Fingers.Add("ring");Fingers.Add("pinky");Fingers.Add("thumb");
        for(auto Finger:Fingers){
            FVector Aim=RestAtWrist(Hand,FName(Finger+"_01_l")).Location;
            if(Finger=="thumb")Aim=Index.GetSafeNormal()*.45-Across.GetSafeNormal()*.89;
            Aim=(Aim-Normal*Aim.DotProduct(Normal)).GetSafeNormal();
            for(int Joint=1;Joint<=3;Joint++){
                FName Bone=FName(f"{Finger}_0{Joint}_l"),Next=FName(f"{Finger}_0{Joint+1}_l");
                int BI=Hand.GetBoneIndex(Bone),NI=Hand.GetBoneIndex(Next);
                if(BI<0 || Aim.IsNearlyZero())return false;
                FTransform Rest=RestAtWrist(Hand,Bone);
                FVector Shaft=Hand.GetRefPoseTransform(NI>=0 ? NI : BI).Location;
                FVector From=Rest.Rotation.RotateVector(Shaft).GetSafeNormal();
                if(From.IsNearlyZero())return false;
                FVector Axis=From.CrossProduct(Aim);
                FQuat Swing(Axis.X,Axis.Y,Axis.Z,1+From.DotProduct(Aim));
                if(Swing.SizeSquared()<.000001)return false;
                Swing.Normalize();
                FQuat Desired=Swing*Rest.Rotation;
                Bones.Add(Bone);WristRelative.Add(ReferencePlane.Inverse()*Desired);
            }
        }
        Model=Hand.GetSkinnedAsset();
        return true;
    }
    bool Apply(UPoseableMeshComponent Hand)
    {
        if(!IsValid(Hand.GetSkinnedAsset()))return false;
        if((Model!=Hand.GetSkinnedAsset() || Bones.Num()!=15) && !Prepare(Hand))return false;
        FVector Wrist=Hand.GetBoneTransformByName(n"hand_l",EBoneSpaces::ComponentSpace).Location;
        FVector LongAxis=Hand.GetBoneTransformByName(n"index_01_l",EBoneSpaces::ComponentSpace).Location-Wrist;
        FVector SideAxis=Hand.GetBoneTransformByName(n"pinky_01_l",EBoneSpaces::ComponentSpace).Location-Wrist;
        FVector Normal=LongAxis.CrossProduct(SideAxis).GetSafeNormal();
        if(Normal.IsNearlyZero())return false;
        FQuat Plane=FRotator::MakeFromXZ(LongAxis,Normal).Quaternion();
        for(int I=0;I<Bones.Num();I++)
            Hand.SetBoneRotationByName(Bones[I],(Plane*WristRelative[I]).Rotator(),EBoneSpaces::ComponentSpace);
        return true;
    }
}

// The sponge is a 16 cm roll across the right hand, radius 2.45 cm.
// Store only wrist-space angles, recomputing on a change of skeletal asset.
class UVRArtGripCache : UActorComponent
{
    UPROPERTY() USkinnedAsset Model;
    TArray<FName> Bones;
    TArray<FQuat> Angles;
    FVector Center;
    FVector Axis;
    FVector Palm;

    FTransform Rest(UPoseableMeshComponent Hand,FName StartBone) const
    {
        FTransform Result;
        FName Bone=StartBone;
        while(Bone!=n"hand_r" && Bone!=NAME_None){
            int Index=Hand.GetBoneIndex(Bone);
            if(Index<0)break;
            Result=Result*Hand.GetRefPoseTransform(Index);
            Bone=Hand.GetParentBone(Bone);
        }
        return Result;
    }
    bool Wrap(UPoseableMeshComponent Hand,FString Finger)
    {
        bool Thumb=Finger=="thumb";
        FVector Joint=Rest(Hand,FName(Finger+"_01_r")).Location;
        for(int I=1;I<=3;I++){
            FName Bone=FName(f"{Finger}_0{I}_r");
            int BI=Hand.GetBoneIndex(Bone),Next=Hand.GetBoneIndex(FName(f"{Finger}_0{I+1}_r"));
            if(BI<0 || (Next<0 && I<3))return false;
            FVector Shaft=Hand.GetRefPoseTransform(Next<0 ? BI : Next).Location;
            double Length=Next<0 ? (Thumb ? 2.25 : 1.8) : Shaft.Size();
            if(Length<.05 || Shaft.IsNearlyZero())return false;
            // Keep each phalanx rigid. In cross section its shaft is a chord
            // outside the foam, with space for the pad on the inside.
            FVector Delta=Joint-Center;
            double Along=Delta.DotProduct(Axis);
            FVector Radial=Delta-Axis*Along;
            double Radius=Radial.Size();
            if(Radius<.05)return false;
            Radial=Radial/Radius;
            FVector Roll=Radial.CrossProduct(Axis)*(Thumb ? -1.0 : 1.0);
            double Slide=0;
            if(Thumb)Slide=Math::Clamp((I==1 ? 4.1 : I==2 ? 3.8 : 3.1)-Along,-Length*.44,Length*.44);
            double Chord=Math::Sqrt(Length*Length-Slide*Slide);
            double Contact=I==3 ? 3.09 : 3.20;
            double Target=Math::Sqrt(Contact*Contact+.22*Chord*Chord);
            Target=Math::Clamp(Target,Radius-.965*Chord,Radius+.965*Chord);
            double Inward=Math::Clamp((Radius*Radius+Chord*Chord-Target*Target)/(2*Radius),-Chord,Chord);
            FVector Offset=Roll*Math::Sqrt(Math::Max(.0,Chord*Chord-Inward*Inward))-Radial*Inward+Axis*Slide;
            FQuat Original=Rest(Hand,Bone).Rotation;
            FVector From=Original.RotateVector(Shaft).GetSafeNormal(),Aim=Offset.GetSafeNormal();
            FVector Cross=From.CrossProduct(Aim);
            FQuat Swing(Cross.X,Cross.Y,Cross.Z,1+From.DotProduct(Aim));
            if(Swing.SizeSquared()<.000001)return false;
            Swing.Normalize();
            Bones.Add(Bone);Angles.Add(Swing*Original);
            Joint+=Offset;
        }
        return true;
    }
    bool Ready(UPoseableMeshComponent Hand)
    {
        if(!IsValid(Hand) || !IsValid(Hand.GetSkinnedAsset()))return false;
        if(Model==Hand.GetSkinnedAsset() && Angles.Num()==15)return true;
        Bones.Empty();Angles.Empty();Model=nullptr;
        FVector Index=Rest(Hand,n"index_01_r").Location;
        FVector Pinky=Rest(Hand,n"pinky_01_r").Location;
        FVector Middle=(Index+Pinky)*.5;
        Axis=(Index-Pinky).GetSafeNormal();
        Palm=Middle.CrossProduct(Axis).GetSafeNormal();
        if(Palm.IsNearlyZero())return false;
        Center=Middle+Palm*3.65-Axis.CrossProduct(Palm)*.45;
        if(!Wrap(Hand,"index") || !Wrap(Hand,"middle") || !Wrap(Hand,"ring") ||
           !Wrap(Hand,"pinky") || !Wrap(Hand,"thumb"))return false;
        Model=Hand.GetSkinnedAsset();
        return true;
    }
    bool Apply(UPoseableMeshComponent Hand)
    {
        if(!Ready(Hand))return false;
        auto Wrist=Hand.GetBoneTransformByName(n"hand_r",EBoneSpaces::ComponentSpace).Rotation;
        for(int I=0;I<15;I++)
            Hand.SetBoneRotationByName(Bones[I],(Wrist*Angles[I]).Rotator(),EBoneSpaces::ComponentSpace);
        return true;
    }
    bool Align(UPoseableMeshComponent Hand,USceneComponent Brush)
    {
        if(!IsValid(Brush) || !Ready(Hand))return false;
        auto Wrist=Hand.GetBoneTransformByName(n"hand_r",EBoneSpaces::WorldSpace);
        auto Direction=FRotator::MakeFromXZ(Wrist.Rotation.RotateVector(Axis),Wrist.Rotation.RotateVector(Palm));
        Brush.SetWorldLocationAndRotation(Wrist.TransformPosition(Center),Direction);
        return true;
    }
}

class UGothicVRSupportPalm : UObject
{
    UFUNCTION(BlueprintCallable) bool ApplyVRSponge(UPoseableMeshComponent Hand) const
    {
        if(!IsValid(Hand) || !IsValid(Hand.Owner))return false;
        auto Cache=UVRArtGripCache::GetOrCreate(Hand.Owner);
        return IsValid(Cache) && Cache.Apply(Hand);
    }
    UFUNCTION(BlueprintCallable) bool FitVRPinch(UPoseableMeshComponent Hand,FVector Normal) const
    {
        if(!IsValid(Hand) || !IsValid(Hand.Owner))return false;
        auto Cache=UVRSupportPalmCache::GetOrCreate(Hand.Owner);
        return IsValid(Cache) && Cache.Pin(Hand,Normal);
    }
    UFUNCTION(BlueprintCallable) bool ApplyVRPinch(UPoseableMeshComponent Hand) const
    {
        if(!IsValid(Hand) || !IsValid(Hand.Owner))return false;
        auto Cache=UVRSupportPalmCache::Get(Hand.Owner);
        return IsValid(Cache) && Cache.ApplyPin(Hand);
    }
    UFUNCTION(BlueprintCallable) bool ApplyVRSupportPalm(UPoseableMeshComponent Hand) const
    {
        if(!IsValid(Hand) || !IsValid(Hand.Owner))return false;
        auto Cache=UVRSupportPalmCache::GetOrCreate(Hand.Owner);
        return IsValid(Cache) && Cache.Apply(Hand);
    }
}
