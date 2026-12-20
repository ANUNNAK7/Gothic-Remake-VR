// The Lua callbacks only stage input. Build106 resolves and runs the player's
// own abilities on the game thread, including stamina, collision and root motion.
struct FGothicVRLocomotion
{
    FVector Direction;
    bool RollRequested=false;
    bool Sprint=false;
    bool SprintHeld=false;
    UPROPERTY() UAbilityTaskGeneric Pending;
    UPROPERTY() UAnimMontage Montage;
    UPROPERTY() UMotionWarpingComponent Warp;

    bool NeedsTick() const
    {
        return RollRequested || Sprint!=SprintHeld || Pending!=nullptr;
    }

    void ClearMotion(bool Release)
    {
        if (Release && IsValid(Warp)) Warp.RemoveWarpTarget(n"GothicVRStep");
        Warp=nullptr;
        Montage=nullptr;
    }

    // Redirect the roll's horizontal travel while preserving its root curve and collision sweep.
    void GuideMotion(AGothicCharacter Hero)
    {
        auto Anim=Hero.Mesh.GetAnimInstance();
        if (!IsValid(Montage) || !IsValid(Anim) || !Anim.Montage_IsPlaying(Montage))
        {
            ClearMotion(true);
            return;
        }
        float32 Position=Anim.Montage_GetPosition(Montage);
        auto Remaining=UMotionWarpingUtilities::ExtractRootMotionFromAnimation(Montage,Position,Montage.PlayLength);
        double Distance=Remaining.GetLocation().Size2D();
        if (Distance<1.0) { ClearMotion(true); return; }
        // A perpendicular target makes UE5.4's skew singular. Keep a tiny axial
        // component and recompute from the actual position so walls never store motion.
        FVector Axis=Hero.Mesh.GetWorldTransform().TransformVectorNoScale(Remaining.GetLocation()).GetSafeNormal2D();
        double Dot=Axis.DotProduct(Direction);
        FVector Aim=Direction;
        if (Math::Abs(Dot)<0.04) Aim=(Direction+Axis*(0.04-Dot)).GetSafeNormal2D();
        bool Start=Warp==nullptr;
        if (Start) Warp=UMotionWarpingComponent::GetOrCreate(Hero);
        if (!IsValid(Warp)) { ClearMotion(false); return; }
        Warp.AddOrUpdateWarpTargetFromLocation(n"GothicVRStep",Hero.GetActorLocation()+Aim*Distance);
        if (Start)
            URootMotionModifier_SkewWarp::AddRootMotionModifierSkewWarp(Warp,Montage,0.0f,Montage.PlayLength,
                n"GothicVRStep",EWarpPointAnimProvider::None,FTransform(),NAME_None,true,true,false);
    }

    void Reset(AGothicVRRuntime Runtime, bool Release)
    {
        if (Release && SprintHeld)
        {
            auto ASC=Runtime.Hero.GetGothicAbilitySystemComponent();
            if (IsValid(ASC)) ASC.ReleaseInputID(int(EAbilityInputID::SprintAction));
        }
        Sprint=false;
        SprintHeld=false;
        RollRequested=false;
        Pending=nullptr;
        ClearMotion(Release);
        Runtime.VRRolling=false;
    }

    void Tick(AGothicVRRuntime Runtime)
    {
        auto Hero=Runtime.Hero;
        auto ASC=Hero.GetGothicAbilitySystemComponent();
        if (!IsValid(ASC) || Runtime.InteractionOwnsMovement || Hero.IsInConversation())
        {
            Reset(Runtime,true);
            return;
        }
        if (RollRequested && !Runtime.VRCanRoll()) RollRequested=false;
        if (RollRequested || (Sprint && !SprintHeld))
        {
            auto Movement=Hero.GetGothicMovementComponent();
            if (!IsValid(Movement) || !Movement.IsWalking() || Hero.IsMoveInputIgnored() ||
                Hero.HasGameplayTag(GameplayTag::State_IgnoreMovementInput) ||
                Hero.HasGameplayTag(GameplayTag::State_NoInput_Character))
            {
                RollRequested=false;
                Sprint=false;
            }
        }
        if (Sprint!=SprintHeld)
        {
            if (!Sprint) ASC.ReleaseInputID(int(EAbilityInputID::SprintAction));
            else if (!ASC.IsAbilityActive(UGameplayAbilitySprint::StaticClass()))
                ASC.PressInputID(int(EAbilityInputID::SprintAction));
            else Sprint=false;
            SprintHeld=Sprint;
        }
        if (RollRequested)
        {
            RollRequested=false;
            FGameplayAbilitySpec Spec;
            if (!Runtime.VRRolling && Hero.CanDodgeNow() &&
                ASC.FindAbilitySpecFromClass(UGameplayAbilityGroundedMovement::StaticClass(),Spec) && Spec.ActiveCount>0)
            {
                auto Grounded=Spec.GetPrimaryInstance();
                auto Anim=Hero.Mesh.GetAnimInstance();
                if (IsValid(Grounded) && IsValid(Anim))
                {
                    Pending=TaskRoll(Grounded,Direction);
                    if (IsValid(Pending))
                    {
                        // A second montage can mask the root clip in GetCurrentMontage().
                        Anim.OnMontageStarted.AddUFunction(Runtime,n"OnVRRollMontage");
                        Pending.ReadyForActivation();
                        Anim.OnMontageStarted.Unbind(Runtime,n"OnVRRollMontage");
                    }
                }
            }
        }
        // A sprint edge must not claim an unrelated roll (e.g. on landing).
        if (Pending==nullptr && !Runtime.VRRolling && Montage==nullptr) return;
        if (!IsValid(Pending) || Pending.IsFinished()) Pending=nullptr;
        Runtime.VRRolling=ASC.IsAbilityActive(UGameplayAbilityRoll::StaticClass());
        if (Montage!=nullptr)
        {
            if (Runtime.VRRolling) GuideMotion(Hero);
            else ClearMotion(true);
        }
    }
}
