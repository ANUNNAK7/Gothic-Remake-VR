// Contact runs on the loose actor's existing jaw tick. All points below are
// in the local space of the moving face, independent of the grip transform.
struct FVRJawPin
{
    FVector Start,Travel;
}

struct FVRJawHand
{
    TArray<FVector> Previous;
    bool Sampled=false;
    bool Touching=false;
    float LastTouch=-10;
    float NextPulse=-10;
}

struct FVRJawTouch
{
    TArray<FVRJawPin> Pins;
    FVector Center;
    double Radius=0;
    FVRJawHand Left,Right;
    float Drive=0;
    int Signal=0;

    void Add(FVector Location,FVector Delta,bool Front)
    {
        FVRJawPin Site;
        Site.Start=Location;
        Site.Travel=Delta;
        if(Front){
            if(Pins.Num()>=128)Pins.RemoveAt(127);
            Pins.Insert(Site,0);
        }else if(Pins.Num()<128)Pins.Add(Site);
    }

    void Bounds()
    {
        if(Pins.Num()==0)return;
        Center=FVector::ZeroVector;
        for(int I=0;I<Pins.Num();++I){
            Center+=Pins[I].Start+Pins[I].Travel*.5;
        }
        double Share=1.0/Pins.Num();
        Center=Center*Share;
        Radius=0;
        for(int J=0;J<Pins.Num();++J){
            FVector Delta=Pins[J].Start-Center;
            double A=Delta.Size();
            double B=(Delta+Pins[J].Travel).Size();
            if(A>Radius)Radius=A;
            if(B>Radius)Radius=B;
        }
    }

    // A close approach pushes along the actual path of a lower-jaw vertex.
    // The projected sign distinguishes pressure from below from an opening
    // stroke. Sweep short inter-frame motion, never a tracking discontinuity.
    void Probe(FVRJawHand& InHand,int Slot,FVector At,double Size,double Fraction,bool Sweep,float& Pressure,bool& Hit)
    {
        FVector Prev=InHand.Previous[Slot];
        InHand.Previous[Slot]=At;
        FVector Motion=At-Prev;
        double Length2=Motion.SizeSquared();
        bool Trace=Sweep && Length2>.0025 && Length2<22*22;
        // The sphere encloses both ends of every pin's travel and the complete
        // chord. If the current point misses, test the nearest point of the
        // swept segment instead of growing the sphere by the whole stroke.
        double Range=Radius+Size+.0001;
        FVector ToCenter=Center-At;
        if(ToCenter.SizeSquared()>Range*Range){
            if(!Trace)return;
            ToCenter+=Motion*Math::Clamp(-ToCenter.DotProduct(Motion)/Length2,0.0,1.0);
            if(ToCenter.SizeSquared()>Range*Range)return;
        }
        for(const auto& P:Pins){
            FVector Gap=P.Start+P.Travel*Fraction-At;
            if(Trace)Gap+=Motion*Math::Clamp(-Gap.DotProduct(Motion)/Length2,0.0,1.0);
            double Distance2=Gap.SizeSquared();
            if(Distance2>=Size*Size)continue;
            Hit=true;
            double Along=Gap.DotProduct(P.Travel);
            if(Trace && Math::Abs(Along)<.35)Along=Motion.DotProduct(P.Travel);
            double Sign=Along<0 ? -1.0 : 1.0;
            double Push=(Size-Math::Sqrt(Distance2))*28.0/Math::Max(1.0,P.Travel.Size());
            float Candidate=float(Sign*Math::Min(17.0,Push));
            if(Math::Abs(Candidate)>Math::Abs(Pressure))Pressure=Candidate;
        }
    }

    bool Hand(FVRJawHand& Track,USkinnedMeshComponent Mesh,bool IsLeft,FVector Wrist,FVector Knuckles,
        float Yaw,const FTransform&in Frame,float Angle,float Now,float Dt)
    {
        if(!IsValid(Mesh)){
            Track.Sampled=false;Track.Touching=false;
            return false;
        }
        FVector Mid=Frame.InverseTransformPosition(Knuckles);
        double Distance2=(Mid-Center).SizeSquared();
        double Range=Radius+15.0;
        if(Distance2>Range*Range){
            Track.Sampled=false;Track.Touching=false;
            return Distance2<(Radius+48)*(Radius+48);
        }
        if(Track.Previous.Num()!=12)Track.Previous.SetNum(12);
        bool Sweep=Track.Sampled && Dt<=.1f;
        double Fraction=Angle/28.0;
        bool Hit=false;
        float Pressure=0;
        Probe(Track,0,Frame.InverseTransformPosition((Wrist+Knuckles)*.5),3.2,Fraction,Sweep,Pressure,Hit);
        Probe(Track,1,Mid,2.4,Fraction,Sweep,Pressure,Hit);
        FVector Base=Mesh.GetSocketLocation(IsLeft ? n"hand_l" : n"hand_r");
        for(int J=0;J<5;++J){
            FName A,B;
            if(J==0){A=IsLeft ? n"thumb_02_l" : n"thumb_02_r";B=IsLeft ? n"thumb_03_l" : n"thumb_03_r";}
            if(J==1){A=IsLeft ? n"index_02_l" : n"index_02_r";B=IsLeft ? n"index_03_l" : n"index_03_r";}
            if(J==2){A=IsLeft ? n"middle_02_l" : n"middle_02_r";B=IsLeft ? n"middle_03_l" : n"middle_03_r";}
            if(J==3){A=IsLeft ? n"ring_02_l" : n"ring_02_r";B=IsLeft ? n"ring_03_l" : n"ring_03_r";}
            if(J==4){A=IsLeft ? n"pinky_02_l" : n"pinky_02_r";B=IsLeft ? n"pinky_03_l" : n"pinky_03_r";}
            FVector U=(Mesh.GetSocketLocation(A)-Base).RotateAngleAxis(Yaw,FVector::UpVector);
            FVector V=(Mesh.GetSocketLocation(B)-Base).RotateAngleAxis(Yaw,FVector::UpVector);
            if(V.SizeSquared()>30*30 || U.SizeSquared()>30*30 || (U-V).SizeSquared()<.01)continue;
            FVector Pad=V+(V-U).GetSafeNormal()*(J==0 ? 1.7 : 1.35);
            Probe(Track,2+J*2,Frame.InverseTransformPosition(Wrist+(U+V)*.5),1.75,Fraction,Sweep,Pressure,Hit);
            Probe(Track,3+J*2,Frame.InverseTransformPosition(Wrist+Pad),1.55,Fraction,Sweep,Pressure,Hit);
        }
        if(Hit){
            if(!Track.Touching && Now>=Track.NextPulse){
                Signal=Signal | (IsLeft ? 1 : 2);
                Track.NextPulse=Now+.15f;
            }
            Track.LastTouch=Now;
            if(Math::Abs(Pressure)>Math::Abs(Drive))Drive=Pressure;
        }
        Track.Sampled=true;
        Track.Touching=Hit || Now-Track.LastTouch<.09f;
        return true;
    }

    bool Sample(AGothicVRRuntime Runtime,int Holding,const FTransform&in Frame,float Angle,float Dt)
    {
        Drive=0;Signal=0;
        if(Pins.IsEmpty() || !IsValid(Runtime))return false;
        float Now=Runtime.GetGameTimeSinceCreation();
        bool Fresh=Now-Runtime.GuardArmsTime<.12f;
        bool Near=false;
        if(Fresh && Holding!=0 && Runtime.GuardLeftHand)
            Near=Hand(Left,Runtime.GuardLeftMesh,true,Runtime.GuardLeftPalmBase,Runtime.GuardLeftKnuckles,Runtime.GuardPoseYaw,Frame,Angle,Now,Dt);
        else {Left.Sampled=false;Left.Touching=false;}
        if(Fresh && Holding!=1 && Runtime.GuardRightHand){
            if(Hand(Right,Runtime.GuardRightMesh,false,Runtime.GuardRightPalmBase,Runtime.GuardRightKnuckles,Runtime.GuardPoseYaw,Frame,Angle,Now,Dt))Near=true;
        }else {Right.Sampled=false;Right.Touching=false;}
        return Near;
    }
}
