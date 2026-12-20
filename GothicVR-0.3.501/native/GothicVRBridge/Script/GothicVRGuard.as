// Damage execution is already inside the game's world context. Grant the stock
// guard only for a fresh geometric intersection, then restore the prior stance.
UCLASS(meta=(ReplaceParentClass))
class UGE_Ex_Damage_GothicVR : UGE_Ex_Damage
{
    float SegmentDistance(FVector A, FVector B, FVector C, FVector D) const
    {
        FVector U = B - A; FVector V = D - C; FVector W = A - C;
        float AA = U.DotProduct(U); float BB = U.DotProduct(V);
        float CC = V.DotProduct(V); float DD = U.DotProduct(W); float EE = V.DotProduct(W);
        if (AA < 1.0f) return 10000.0f;
        if (CC < 0.0001f) return (A+U*Math::Clamp(-DD/AA,0.0f,1.0f)-C).Size();
        float Denom = AA * CC - BB * BB;
        float S = Denom > 0.001f ? Math::Clamp((BB * EE - CC * DD) / Denom, 0.0f, 1.0f) : 0.0f;
        float T = Math::Clamp((BB * S + EE) / CC, 0.0f, 1.0f);
        S = Math::Clamp((BB * T - DD) / AA, 0.0f, 1.0f);
        return (A + U * S - C - V * T).Size();
    }

    bool ArmInTrace(FVector Elbow, FVector Wrist, FVector Start, FVector Stop, FVector HeroOrigin, float Radius) const
    {
        float Length = (Elbow - Wrist).Size();
        if (Length < 10.0f || Length > 65.0f || (Elbow - HeroOrigin).Size() > 165.0f ||
            (Wrist - HeroOrigin).Size() > 175.0f) return false;
        return SegmentDistance(Elbow, Wrist, Start, Stop) <= Radius;
    }

    bool BladeFresh(AGothicVRRuntime R) const
    {
        float Age=R.GetGameTimeSinceCreation()-R.BladeTime;
        return Age>=0 && Age<=0.12f && R.Hero.HasDrawnMeleeWeapon() && !R.Hero.HasDrawnFists();
    }

    bool FingerIntercept(USkinnedMeshComponent Mesh, bool Left, FVector Wrist, float Yaw, FVector A, FVector B, float Pad) const
    {
        if (!IsValid(Mesh)) return false;
        FString Side=Left ? "_l" : "_r";
        FName Hand=Left ? n"hand_l" : n"hand_r";
        if (!Mesh.DoesSocketExist(Hand)) return false;
        FVector Base=Mesh.GetSocketLocation(Hand);

        TArray<FString> Digits; Digits.Add("thumb"); Digits.Add("index"); Digits.Add("middle"); Digits.Add("ring"); Digits.Add("pinky");
        for (const auto& Digit : Digits)
        {
            FVector Previous;
            bool Have=false;
            for (int I=1; I<=3; I++)
            {
                FName Bone=FName(Digit+f"_0{I}"+Side);
                if (!Mesh.DoesSocketExist(Bone)) break;
                FVector Current=Wrist+(Mesh.GetSocketLocation(Bone)-Base).RotateAngleAxis(Yaw,FVector::UpVector);
                if ((Current-Wrist).SizeSquared()>32.0f*32.0f) break;
                if (Have)
                {
                    FVector End=I==3 ? Current+(Current-Previous)*0.8f : Current;
                    if (SegmentDistance(Previous,End,A,B)<=1.2f+Pad) return true;
                }
                Previous=Current; Have=true;
            }
        }
        return false;
    }

    bool NaturalAttack(AGothicCharacter Source, UWeaponDefinition Weapon) const
    {
        if (!IsValid(Weapon)) return false;
        auto Kind=Weapon.GetItemType();
        return Source.IsCreature() && (Kind.MatchesTag(GameplayTag::Item_Weapon_Jaw) ||
            Kind.MatchesTag(GameplayTag::Item_Weapon_Claw) || Kind.MatchesTag(GameplayTag::Item_Weapon_MinecrawlerLeg) ||
            Kind.MatchesTag(GameplayTag::Item_Weapon_Swimming) || Kind.MatchesTag(GameplayTag::Item_Weapon_WaterWalking));
    }
    int InterceptPart(AGothicVRRuntime Runtime, FVector Start, FVector Stop, bool Fist, float MeasuredRadius=0.0f) const
    {
        if (BladeFresh(Runtime))
        {
            // A lateral sphere sweep can touch the broad face without its
            // centreline crossing the defender's blade.
            float ContactRadius=Runtime.GuardBladeRadius+(Fist ? 2.0f : Math::Clamp(MeasuredRadius+1.25f,3.25f,9.0f));
            if (SegmentDistance(Runtime.BladeA,Runtime.BladeB,Start,Stop)<=ContactRadius) return 3;
            if (Runtime.HasPreviousBlade)
            {
                FVector GripTravel=Runtime.BladeA-Runtime.PreviousBladeA;
                FVector TipTravel=Runtime.BladeB-Runtime.PreviousBladeB;
                float Travel=Math::Max(float(GripTravel.Size()),float(TipTravel.Size()));
                if (Travel<45.0f)
                {
                    int Steps=1+int(Travel/(Runtime.GuardBladeRadius+2.0f));
                    for (int I=0; I<Steps; I++)
                    {
                        float T=float(I)/float(Steps);
                        if (SegmentDistance(Runtime.PreviousBladeA+GripTravel*T,Runtime.PreviousBladeB+TipTravel*T,Start,Stop)<=ContactRadius) return 3;
                    }
                }
            }
        }
        if (!Fist) return 0;
        float Age=Runtime.GetGameTimeSinceCreation()-Runtime.GuardArmsTime;
        if (Age<0 || Age > 0.12f) return 0;
        FVector Origin = Runtime.Hero.GetActorLocation();
        float Pad = Math::Max(2.5f,MeasuredRadius);
        if (Runtime.GuardLeftHand && (Runtime.GuardLeftPalmBase-Origin).Size() < 175.0f &&
            (Runtime.GuardLeftKnuckles-Runtime.GuardLeftPalmBase).SizeSquared() < 28.0f*28.0f &&
            SegmentDistance(Runtime.GuardLeftPalmBase, Runtime.GuardLeftKnuckles, Start, Stop) <= 4.5f+Pad) { Runtime.GuardContactLeft=true; return 2; }
        if (Runtime.GuardRightHand && (Runtime.GuardRightPalmBase-Origin).Size() < 175.0f &&
            (Runtime.GuardRightKnuckles-Runtime.GuardRightPalmBase).SizeSquared() < 28.0f*28.0f &&
            SegmentDistance(Runtime.GuardRightPalmBase, Runtime.GuardRightKnuckles, Start, Stop) <= 4.5f+Pad) { Runtime.GuardContactLeft=false; return 2; }
        float Radius = 4.8f+Pad;
        if (Runtime.GuardLeftArm && ArmInTrace(Runtime.GuardLeftElbow, Runtime.GuardLeftWrist, Start, Stop, Origin, Radius)) { Runtime.GuardContactLeft=true; return 1; }
        if (Runtime.GuardRightArm && ArmInTrace(Runtime.GuardRightElbow, Runtime.GuardRightWrist, Start, Stop, Origin, Radius)) { Runtime.GuardContactLeft=false; return 1; }
        if (Runtime.GuardLeftHand && FingerIntercept(Runtime.GuardLeftMesh,true,Runtime.GuardLeftPalmBase,Runtime.GuardPoseYaw,Start,Stop,Pad)) { Runtime.GuardContactLeft=true; return 4; }
        if (Runtime.GuardRightHand && FingerIntercept(Runtime.GuardRightMesh,false,Runtime.GuardRightPalmBase,Runtime.GuardPoseYaw,Start,Stop,Pad)) { Runtime.GuardContactLeft=false; return 4; }
        return 0;
    }

    int FistCrossing(AGothicVRRuntime Runtime,FVector A,FVector B,bool ImpactKnown,FVector Impact) const
    {
        FVector D=B-A;
        float Sq=D.SizeSquared();
        if (Sq<1.0f || Sq>45.0f*45.0f || (B-Runtime.Hero.GetActorLocation()).SizeSquared()>145.0f*145.0f) return 0;
        FVector Aim=ImpactKnown ? Impact : Runtime.Hero.GetActorLocation();
        if (ImpactKnown && (B-Impact).SizeSquared()>45.0f*45.0f) return 0;
        float T=(Aim-A).DotProduct(D)/Sq;
        if (T<=0.0f) return 0;
        Runtime.GuardFistSweeps+=1;
        return InterceptPart(Runtime,A,A+D*Math::Min(1.0f,T),true);
    }

    int EarlierFistContact(AGothicVRRuntime R,const FVRIncomingFists& H,FVector Impact,float Now) const
    {
        // The notify may arrive several animation samples after the fist crossed
        // the raised arm. Compare positions from the same time interval.
        for (int I=H.Frames.Num()-1; I>=1; I--)
        {
            FVRGuardFistFrame F=H.Frames[I];
            FVRGuardFistFrame Prev=H.Frames[I-1];
            if (Now-Prev.Time>0.095f) break;
            if (F.Time<=Prev.Time || F.Time-Prev.Time>0.05f) continue;
            for (int Side=0; Side<2; Side++)
            {
                FVector A=Side==0 ? Prev.Left : Prev.Right;
                FVector B=Side==0 ? F.Left : F.Right;
                FVector D=B-A;float Sq=D.SizeSquared();
                if (Sq<1 || Sq>45*45 || (B-Impact).SizeSquared()>32*32) continue;
                float T=(Impact-A).DotProduct(D)/Sq;
                if (T<=0 || (Impact-A-D*T).SizeSquared()>20*20) continue;
                B=A+D*Math::Min(1.0f,T);
                for (int Arm=0; Arm<2; Arm++)
                {
                    bool Left=Arm==0;
                    FVector Elbow=Left ? F.LE : F.RE,Wrist=Left ? F.LW : F.RW;
                    FVector OldElbow=Left ? Prev.LE : Prev.RE,OldWrist=Left ? Prev.LW : Prev.RW;
                    bool HaveArm=Left ? F.LeftArm && Prev.LeftArm : F.RightArm && Prev.RightArm;
                    if (HaveArm && Elbow.Distance(OldElbow)<3 && Wrist.Distance(OldWrist)<3 &&
                        ArmInTrace(Elbow,Wrist,A,B,R.Hero.GetActorLocation(),7.3f))
                    { R.GuardContactLeft=Left;return 1; }
                    FVector Palm=Left ? F.LP : F.RP,Knuckles=Left ? F.LK : F.RK;
                    FVector OldPalm=Left ? Prev.LP : Prev.RP,OldKnuckles=Left ? Prev.LK : Prev.RK;
                    bool HavePalm=Left ? F.LeftPalm && Prev.LeftPalm : F.RightPalm && Prev.RightPalm;
                    if (HavePalm && Palm.Distance(OldPalm)<3 && Knuckles.Distance(OldKnuckles)<3 &&
                        Palm.Distance(R.Hero.GetActorLocation())<175 && Palm.Distance(Knuckles)<28 &&
                        SegmentDistance(Palm,Knuckles,A,B)<=7.0f)
                    { R.GuardContactLeft=Left;return 2; }
                }
            }
        }
        return 0;
    }

    int FistPath(AGothicVRRuntime Runtime, AGothicCharacter Source, bool ImpactKnown, FVector Impact) const
    {
        float Now=Runtime.GetGameTimeSinceCreation();
        for (const auto& H : Runtime.IncomingFists)
        {
            if (H.Source!=Source || Now<H.Time || Now-H.Time>0.095f) continue;
            for (int Side=0; Side<2; Side++)
            {
                FVector B=Side==0 ? H.Left : H.Right;
                FName Bone=Side==0 ? n"middle_01_l" : n"middle_01_r";
                if (!Source.Mesh.DoesSocketExist(Bone)) continue;
                // Damage can execute between two Lua pose samples.
                int Part=FistCrossing(Runtime,B,Source.Mesh.GetSocketLocation(Bone),ImpactKnown,Impact);
                if (Part>0) return Part;
                if (Now-H.PreviousTime>0.095f || H.Time<=H.PreviousTime) continue;
                FVector A=Side==0 ? H.PreviousLeft : H.PreviousRight;
                Part=FistCrossing(Runtime,A,B,ImpactKnown,Impact);
                if (Part>0) return Part;
            }
            if (ImpactKnown)
            {
                int Earlier=EarlierFistContact(Runtime,H,Impact,Now);
                if (Earlier>0) { Runtime.GuardFistSweeps+=1;return Earlier; }
            }
        }
        return 0;
    }

    int ForearmIntercept(AGothicVRRuntime Runtime, AGothicCharacter Source, bool HasHit, const FHitResult& Hit,
                         UWeaponDefinition Weapon, AActor Causer, FVector HitVelocity) const
    {
        Runtime.LastGuardSource=Source.GetName().ToString();
        Runtime.LastGuardPart=0;
        float EventTime=Runtime.GetGameTimeSinceCreation();
        Runtime.GuardDamageBladeAge=EventTime-Runtime.BladeTime;
        Runtime.GuardDamageArmAge=EventTime-Runtime.GuardArmsTime;
        Runtime.GuardLastWeapon=IsValid(Weapon) ? Weapon.GetClass().GetName().ToString() : "none";
        Runtime.GuardLastReason="missing_weapon";
        if (!IsValid(Weapon)) return 0;
        if (Weapon.HasItemSpec(GameplayTag::Item_Property_Throwable)) { Runtime.GuardLastReason="throwable"; return 0; }
        bool HumanFist=Source.IsHuman() && Weapon.GetItemType().MatchesTag(GameplayTag::Item_Weapon_Fist);
        bool Animal=NaturalAttack(Source,Weapon);
        bool Fist=HumanFist || (Animal && Runtime.Hero.CharacterState.GetStrengthAttribute(10.0f)>100.0f);
        if (!HumanFist && !Animal && !IsValid(Cast<UWeaponMeleeDefinition>(Weapon))) { Runtime.GuardLastReason="not_melee"; return 0; }
        Runtime.GuardIncomingMelee += 1;
        float Age = Runtime.GetGameTimeSinceCreation() - Runtime.GuardArmsTime;
        if (!BladeFresh(Runtime))
        {
            if (!Fist)
            {
                if (Runtime.Hero.HasDrawnMeleeWeapon() && !Runtime.Hero.HasDrawnFists())
                    Runtime.GuardLastReason="drawn_blade_pose_stale";
                else Runtime.GuardLastReason=Animal ? "animal_strength_threshold" : "weapon_requires_blade";
                return 0;
            }
            if (Age<0.0f || Age>0.12f) { Runtime.GuardLastReason="hand_pose_stale"; return 0; }
            if (!Runtime.GuardLeftArm && !Runtime.GuardRightArm && !Runtime.GuardLeftHand && !Runtime.GuardRightHand)
            { Runtime.GuardLastReason="no_hand_pose"; return 0; }
        }
        auto Carry = Source.GetCarryComponent();
        if (IsValid(Causer) && Causer != Source && Causer != Source.CharacterState &&
            (!IsValid(Carry) || Causer != Carry.GetItemVisual())) { Runtime.GuardLastReason="cause_mismatch"; return 0; }
        if (HasHit && IsValid(Hit.GetActor()) && Hit.GetActor() != Runtime.Hero) { Runtime.GuardLastReason="wrong_hit_target"; return 0; }
        Runtime.GuardLastReason="no_intersection";

        FVector Origin = Runtime.Hero.GetActorLocation();
        FVector Path = Hit.TraceEnd - Hit.TraceStart;
        float LengthSq = Path.SizeSquared();
        bool ImpactKnown = HasHit && (Hit.ImpactPoint-Origin).Size() <= 160.0f;
        if (ImpactKnown && !Hit.bStartPenetrating && LengthSq >= 4.0f && LengthSq <= 350.0f*350.0f &&
            (Hit.TraceStart-Source.GetActorLocation()).Size() < 260.0f)
        {
            FVector ToImpact = Hit.ImpactPoint-Hit.TraceStart;
            float T = ToImpact.DotProduct(Path)/LengthSq;
            if (T > 0.0f && T <= 1.15f && (ToImpact-Path*T).Size() < 27.0f)
            {
                Runtime.GuardMeasuredSweeps += 1;
                float EndT = Math::Min(1.0f,T);
                if (Hit.Time > 0.0f && Hit.Time < EndT) EndT = Hit.Time;
                // For a shape sweep Location is the *centre* at contact, while
                // ImpactPoint is on the struck surface. A line trace has no radius.
                float Radius=0.0f;
                if (Hit.Time>0.0f && Hit.Time<=1.0f &&
                    Hit.Location.Distance(Hit.TraceStart+Path*Hit.Time)<2.0f)
                {
                    FVector Offset=Hit.Location-Hit.ImpactPoint;
                    if (Offset.GetSafeNormal().DotProduct(Hit.ImpactNormal)>0.85f)
                        Radius=Math::Min(float(Offset.Size()),HumanFist ? 7.0f : 9.0f);
                }
                int Measured=InterceptPart(Runtime, Hit.TraceStart, Hit.TraceStart+Path*EndT, Fist,Radius);
                if (Measured>0) return Measured;
            }
        }

        // Overlaps and some native hits have no usable incoming trace. Test the
        // attacking model at the confirmed damage event, never a generic guard cone.
        if (!IsValid(Source.Mesh)) { Runtime.GuardLastReason="no_source_mesh"; return 0; }
        if ((Source.GetActorLocation()-Origin).Size() > 270.0f) { Runtime.GuardLastReason="source_range"; return 0; }
        Runtime.GuardContactFallbacks += 1;
        // Native sphere overlaps can first report contact already inside the guard.
        // Reconstruct only the last short approach, ending at the measured impact.
        if (ImpactKnown && HitVelocity.SizeSquared()>0.25f)
        {
            FVector Incoming=HitVelocity.GetSafeNormal();
            // Build106 human fist sphere hits can report a unit vector pointing back
            // along the sweep. Use measured travel only on a nearby, forward hit.
            if (HumanFist && LengthSq>=4.0f && LengthSq<=45.0f*45.0f &&
                (Hit.ImpactPoint-Hit.TraceEnd).SizeSquared()<=32.0f*32.0f &&
                (Hit.ImpactPoint-Hit.TraceStart).DotProduct(Path)>0.0f)
            {
                FVector Travel=Path.GetSafeNormal();
                if (Incoming.DotProduct(Travel)<-0.85f) Incoming=Travel;
            }
            // A hook travels across the hero and an overhead blow travels down.
            // The attacker's capsule centre does not describe either trajectory.
            // When the surface supplies a normal, reject motion away from it.
            if (Hit.ImpactNormal.SizeSquared()<0.25f || Incoming.DotProduct(Hit.ImpactNormal.GetSafeNormal())<=0.10f)
            {
                Runtime.GuardVelocitySweeps+=1;
                int Part=InterceptPart(Runtime,Hit.ImpactPoint-Incoming*(Fist ? 32.0f : 18.0f),Hit.ImpactPoint,Fist);
                if (Part>0) return Part;
            }
        }
        if (Animal) return 0;
        if (HumanFist)
        {
            int Swept=FistPath(Runtime,Source,ImpactKnown,Hit.ImpactPoint);
            if (Swept>0) return Swept;
            for (int I = 0; I < 2; I++)
            {
                FName Wrist = I == 0 ? n"hand_l" : n"hand_r";
                FName Knuckle = I == 0 ? n"middle_01_l" : n"middle_01_r";
                if (!Source.Mesh.DoesSocketExist(Wrist) || !Source.Mesh.DoesSocketExist(Knuckle)) continue;
                FVector A = Source.Mesh.GetSocketLocation(Wrist);
                FVector B = Source.Mesh.GetSocketLocation(Knuckle);
                if (ImpactKnown && (B-Hit.ImpactPoint).Size() > 36.0f) continue;
                int Contact = InterceptPart(Runtime,A,B,true);
                if (Contact > 0) return Contact;
            }
            return 0;
        }
        if (!IsValid(Carry) || !IsValid(Carry.GetItemVisual())) return 0;
        auto Visual = Carry.GetItemVisual();
        TArray<UStaticMeshComponent> Parts;
        Visual.GetComponentsByClass(UStaticMeshComponent::StaticClass(),Parts);
        for (auto Mesh : Parts)
        {
            if (!IsValid(Mesh) || !IsValid(Mesh.StaticMesh) || !Mesh.IsVisible()) continue;
            FVector Low, High;
            Mesh.GetLocalBounds(Low,High);
            FVector Half = (High-Low)*0.5f;
            FVector Axis = FVector(Half.X,0,0);
            if (Half.Y > Half.X) Axis = FVector(0,Half.Y,0);
            if (Half.Z > Math::Max(Half.X,Half.Y)) Axis = FVector(0,0,Half.Z);
            FVector Mid = (High+Low)*0.5f;
            FTransform Pose = Mesh.GetWorldTransform();
            FVector A = Pose.TransformPosition(Mid-Axis);
            FVector B = Pose.TransformPosition(Mid+Axis);
            float Length = (B-A).Size();
            if (Length < 22.0f || Length > 240.0f) continue;
            // Clip at the actual hit when Gothic supplies it, from grip outward.
            if (ImpactKnown && Source.Mesh.DoesSocketExist(n"hand_r"))
            {
                FVector Hand = Source.Mesh.GetSocketLocation(n"hand_r");
                if ((B-Hand).SizeSquared() < (A-Hand).SizeSquared())
                { FVector Swap=A; A=B; B=Swap; }
                FVector Dir=(B-A)/Length;
                B=A+Dir*Math::Clamp(float((Hit.ImpactPoint-A).DotProduct(Dir)),0.0f,Length);
            }
            FVector Scale=Pose.GetScale3D();
            float Thickness=float(Math::Min(Math::Abs(Half.X*Scale.X),Math::Min(Math::Abs(Half.Y*Scale.Y),Math::Abs(Half.Z*Scale.Z))));
            int Contact = InterceptPart(Runtime,A,B,false,Thickness);
            if (Contact > 0) return Contact;
        }
        return 0;
    }

    void RecordFistResult(AGothicVRRuntime R, AGothicCharacter Source, bool HasHit, const FHitResult& Hit, FVector HitVelocity, int StoppedPart) const
    {
        R.GuardHumanFistIncoming++;
        if (StoppedPart==1) R.GuardHumanFistForearm++;
        else if (StoppedPart==2) R.GuardHumanFistPalm++;
        else if (StoppedPart==4) R.GuardHumanFistFingers++;
        R.GuardLastFistReason=R.GuardLastReason;
        float EventTime=R.GetGameTimeSinceCreation();
        float SampleAge=-1.0f;
        for (int I=0; I<R.IncomingFists.Num(); I++)
        {
            if (R.IncomingFists[I].Source==Source) SampleAge=EventTime-R.IncomingFists[I].Time;
        }
        FVector TraceStart=Hit.TraceStart, TraceEnd=Hit.TraceEnd, Impact=Hit.ImpactPoint;
        FString Bone=Hit.BoneName.ToString();
        FString Event=f"t={EventTime} source={R.LastGuardSource} part={StoppedPart} has_hit={HasHit} bone={Bone}";
        FString Trajectory=f" trace_start={TraceStart} trace_end={TraceEnd} hit={Impact} velocity={HitVelocity}";
        FString Pose=f" arm_age={R.GuardDamageArmAge} attacker_pose_age={SampleAge} arms={R.GuardLeftArm},{R.GuardRightArm} hands={R.GuardLeftHand},{R.GuardRightHand}";
        R.GuardLastFistGeometry=Event+Trajectory+Pose;
    }

    UFUNCTION(BlueprintOverride)
    void Execute(const FGameplayEffectCustomExecutionParameters& Params, FGameplayEffectCustomExecutionOutput& Output) const
    {
        auto Runtime = UGothicVRInventoryBridge.GetDefaultObject().Runtime;
        auto TargetASC = Cast<UGothicAbilitySystemComponent>(Params.GetTargetAbilitySystemComponent());
        auto SourceASC = Cast<UGothicAbilitySystemComponent>(Params.GetSourceAbilitySystemComponent());
        auto Target = IsValid(TargetASC) ? Cast<AGothicCharacter>(TargetASC.GetAvatar()) : nullptr;
        auto Source = IsValid(SourceASC) ? Cast<AGothicCharacter>(SourceASC.GetAvatar()) : nullptr;
        bool Valid = IsValid(Runtime) && Runtime.Ready() && Target == Runtime.Hero && IsValid(Source) && Source != Target;
        if (!Valid) { Super::Execute(Params, Output); return; }
        const FGameplayEffectSpec& Spec = Params.GetOwningSpec();
        auto Context = Spec.GetContext();
        auto HitData = Context.GetHitContext();
        FHitResult Hit;
        bool HasHit = Context.GetHitResult(Hit);
        auto Weapon = HitData.WeaponUsed != nullptr ? Cast<UWeaponDefinition>(HitData.WeaponUsed.Get().GetDefaultObject()) : nullptr;
        int Part = ForearmIntercept(Runtime, Source, HasHit, Hit, Weapon, Context.GetEffectCauser(), HitData.AttackLinearVelocity);
        bool Arm=Part==1 || Part==2 || Part==4;
        bool Blade=Part==3;
        bool Melee=IsValid(Weapon) && !Weapon.HasItemSpec(GameplayTag::Item_Property_Throwable) &&
            IsValid(Cast<UWeaponMeleeDefinition>(Weapon));
        auto Causer=Context.GetEffectCauser();
        auto AttackerCarry=Source.GetCarryComponent();
        bool Direct=!IsValid(Causer) || Causer==Source || Causer==Source.CharacterState ||
            (IsValid(AttackerCarry) && Causer==AttackerCarry.GetItemVisual());
        bool CanReuseBlade=Melee && BladeFresh(Runtime) && Direct && (!HasHit || !IsValid(Hit.GetActor()) || Hit.GetActor()==Target);
        bool HumanPunch=Direct && Source.IsHuman() && IsValid(Weapon) && Weapon.GetItemType().MatchesTag(GameplayTag::Item_Weapon_Fist) &&
            !Weapon.HasItemSpec(GameplayTag::Item_Property_Throwable) && (!HasHit || !IsValid(Hit.GetActor()) || Hit.GetActor()==Target);
        if (!Arm && !Blade && !CanReuseBlade)
        {
            if (HumanPunch) RecordFistResult(Runtime,Source,HasHit,Hit,HitData.AttackLinearVelocity,0);
            Super::Execute(Params, Output); return;
        }
        int Decision=Runtime.GuardDecision(Source,Part>0,Blade);
        if (Decision!=1)
        {
            if (Part>0) Runtime.GuardLastReason="contact_attack_inactive";
            if (HumanPunch) RecordFistResult(Runtime,Source,HasHit,Hit,HitData.AttackLinearVelocity,0);
            Super::Execute(Params, Output); return;
        }
        if (!Arm) Blade=true;
        auto Combat = DataModule::GetCombatDataModule(Target);
        if (!IsValid(Combat))
        {
            Runtime.GuardLastReason="no_combat_module";
            if (HumanPunch) RecordFistResult(Runtime,Source,HasHit,Hit,HitData.AttackLinearVelocity,0);
            Super::Execute(Params, Output); return;
        }
        Runtime.GuardLastReason="already_deflected";
        if (!Runtime.ClaimGuardReaction(Source)) return;
        Runtime.GuardLastReason=Part>0 ? "contact_blocked" : "cached_blade_blocked";
        auto PreviousBlock = Combat.GetBlockState();
        auto PreviousDirection = Combat.GetCurrentParryDirection();
        float Raised=Runtime.GuardContactLeft ? Runtime.GuardLeftRaised : Runtime.GuardRightRaised;
        bool Parry=HitData.CanBeParried && (Blade ? Runtime.TimedBladeContact : Runtime.GetGameTimeSinceCreation()-Raised<0.20f);
        if (Parry) Runtime.GuardLastReason="contact_parried";
        Combat.Server_SetCurrentParryDirection(HitData.SourceAttackDirection);
        Combat.Server_SetBlockState(Parry ? GameplayTag::Combat_BlockState_Parry : GameplayTag::Combat_BlockState_Block);
        if (Parry) Runtime.Parries += 1; else Runtime.Blocks += 1;
        Runtime.LastGuardPart=Blade ? 3 : Part;
        if (Blade)
        {
            Runtime.WeaponGuardSignal++;
            FVector Point=HasHit ? Hit.ImpactPoint : (Runtime.BladeA+Runtime.BladeB)*0.5;
            FVector Axis=Runtime.BladeB-Runtime.BladeA;
            float Along=Math::Clamp(float((Point-Runtime.BladeA).DotProduct(Axis)/Math::Max(1.0,Axis.SizeSquared())),0.0f,1.0f);
            Runtime.QueueVRClashSound(Source,Runtime.BladeA+Axis*Along);
        }
        if (Part == 1 && !Blade) Runtime.ForearmBlocks += 1;
        if ((Part == 2 || Part == 4) && !Blade) Runtime.PalmBlocks += 1;
        if (HumanPunch) RecordFistResult(Runtime,Source,HasHit,Hit,HitData.AttackLinearVelocity,Arm ? Part : 3);
        // The intersection already stopped this attack. Use Gothic's response without
        // asking the stock armour calculation to charge HP for a blocked weapon.
        if (Parry)
        {
            FGameplayEffectContext_HitResponse Reply=HitData;
            Reply.Impact=GameplayTag::Combat_HitType_Parried;
            FGameplayEventData ToAttacker;
            ToAttacker.Target=Source; ToAttacker.Instigator=Target;
            auto SourceCombat=DataModule::GetCombatDataModule(Source);
            if (IsValid(SourceCombat)) ToAttacker.OptionalObject=SourceCombat.CurrentCombo;
            GothicGAS::InitializeHitData(ToAttacker,Reply);
            GothicGAS::SendGameplayEvent(Source,GameplayTag::Action_Parried,ToAttacker);

            auto ParryConfig=Cast<UCombatConfig>(UCombatConfig::StaticClass().GetDefaultObject());
            if (IsValid(ParryConfig) && ParryConfig.GetParryMode()==EParryMode::ModeB)
            {
                FGameplayEventData ToDefender;
                ToDefender.Target=Source; ToDefender.Instigator=Target;
                GothicGAS::InitializeHitData(ToDefender,Reply);
                GothicGAS::AddTargetInputData(ToDefender,HitData.SourceAttackDirection);
                GothicGAS::SendGameplayEvent(Target,GameplayTag::Action_Parry,ToDefender);
            }
            auto MeleeItem=Cast<UWeaponMeleeDefinition>(Weapon);
            auto PC=TargetASC.GetPlayerController();
            if (IsValid(PC) && PC.IsLocalController() && IsValid(MeleeItem) && Spec.GetPeriod()==0)
            {
                auto Feedback=MeleeItem.GetFeedbackControl();
                if (IsValid(Feedback))
                {
                    auto HitFreeze=Feedback.GetHitFreezeParams(GameplayTag::Combat_HitType_Parried);
                    auto AttackFreeze=Feedback.GetAttackFreezeParams(GameplayTag::Combat_HitType_Parried);
                    if (HitFreeze.m_FreezeDuration>0)
                    {
                        if (IsValid(Source)) Source.ActiveFreezeFrame(HitFreeze.m_CustomTimeDilation,HitFreeze.m_FreezeDuration,HitFreeze.m_BlendOutDuration);
                        if (IsValid(Target)) Target.ActiveFreezeFrame(AttackFreeze.m_CustomTimeDilation,AttackFreeze.m_FreezeDuration,AttackFreeze.m_BlendOutDuration);
                    }
                }
            }
        }
        else
        {
            Runtime.GuardDeflections+=1;
            SendGameplayEvent(EReceiverEventActor::INSTIGATOR, GameplayTag::Action_Deflected, 0.0f, Params);
        }
        if (IsValid(Target) && IsValid(Combat))
        {
            Combat.Server_SetCurrentParryDirection(PreviousDirection);
            Combat.Server_SetBlockState(PreviousBlock);
        }
    }
}
