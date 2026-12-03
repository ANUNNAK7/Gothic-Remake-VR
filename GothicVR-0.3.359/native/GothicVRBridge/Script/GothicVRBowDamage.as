UCLASS(meta=(ReplaceParentClass))
class UGE_Ex_Damage_GothicVRBow : UGE_Ex_Damage
{
    bool SetVRBowDraw(const FGameplayEffectCustomExecutionParameters& ExecutionParams,
                      FGameplayEffectContextHandle&out HitContext, float&out PreviousDraw) const
    {
        auto VR = UGothicVRInventoryBridge.GetDefaultObject().Runtime;
        if (!IsValid(VR)) return false;
        if (VR.BowFlights.IsEmpty() && VR.VRCrossbow.Phase != 2 && VR.VRCrossbow.Flying.IsEmpty()) return false;

        auto SourceASC = Cast<UGothicAbilitySystemComponent>(ExecutionParams.GetSourceAbilitySystemComponent());
        auto TargetASC = Cast<UGothicAbilitySystemComponent>(ExecutionParams.GetTargetAbilitySystemComponent());
        if (!IsValid(SourceASC) || !IsValid(TargetASC)) return false;
        auto Shooter = Cast<AGothicCharacter>(SourceASC.GetAvatar());
        auto Victim = Cast<AGothicCharacter>(TargetASC.GetAvatar());
        if (!IsValid(Shooter) || Shooter != VR.Hero || !Shooter.IsPlayerControlled() || !IsValid(Victim)) return false;

        HitContext = ExecutionParams.GetOwningSpec().GetContext();
        auto HitData = HitContext.GetHitContext();
        if (HitData.WeaponUsed == nullptr) return false;
        auto Weapon = Cast<UWeaponDefinition>(HitData.WeaponUsed.Get().GetDefaultObject());
        if (!IsValid(Weapon)) return false;
        FHitResult Impact;
        HitContext.GetHitResult(Impact);
        PreviousDraw = HitData.BowStretch;
        if (Weapon.GetItemType().MatchesTag(GameplayTag::Item_Weapon_Crossbow))
        {
            if (!VR.ConsumeCrossbowDamage(Weapon, HitContext.EffectCauser, Victim, Impact)) return false;
            HitData.BowStretch = Math::Max(0.2f, PreviousDraw) * 1.20f;
        }
        else
        {
            if (!Weapon.GetItemType().MatchesTag(GameplayTag::Item_Weapon_Bow)) return false;
            float Draw = VR.ResolveBowDraw(Shooter, Weapon, HitContext.EffectCauser, Victim, Impact, -1.0f);
            if (Draw < 0.0f) return false;
            HitData.BowStretch = Math::Max(0.2f, Draw);
        }
        VR.ObserveProneProjectile(Victim);
        HitContext.SetHitContext(HitData);
        ExecutionParams.GetOwningSpecForPreExecuteMod().SetContext(HitContext);
        return true;
    }

    UFUNCTION(BlueprintOverride)
    void Execute(const FGameplayEffectCustomExecutionParameters& ExecutionParams, FGameplayEffectCustomExecutionOutput& OutExecutionOutput) const
    {
        FGameplayEffectContextHandle HitContext;
        float PreviousDraw = 0.0f;
        bool Changed = SetVRBowDraw(ExecutionParams, HitContext, PreviousDraw);
        Super::Execute(ExecutionParams, OutExecutionOutput);
        if (Changed)
        {
            HitContext = ExecutionParams.GetOwningSpec().GetContext();
            auto HitData = HitContext.GetHitContext();
            HitData.BowStretch = PreviousDraw;
            HitContext.SetHitContext(HitData);
            ExecutionParams.GetOwningSpecForPreExecuteMod().SetContext(HitContext);
        }
    }
}
