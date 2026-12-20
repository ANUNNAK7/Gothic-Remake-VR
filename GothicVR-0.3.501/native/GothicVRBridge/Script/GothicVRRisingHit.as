// A real standing-up montage can overlap State_Defeated. Relative pose, weapon type,
// strength and the existence of a recovery watcher do not identify this transition.
namespace GothicVRRisingHit
{
    UAnimMontage ExitClip(AGothicCharacter T)
    {
        if (!IsValid(T) || !IsValid(T.CharacterState) || !IsValid(T.Mesh) || T.IsDead() ||
            T.IsPlayerControlled() || !T.IsHuman() || T.Mesh.IsSimulatingPhysics(n"pelvis")) return nullptr;
        auto Clip=T.GetCurrentMontage();
        auto Anim=T.Mesh.GetAnimInstance();
        if (!IsValid(Clip) || !IsValid(Anim) || !Anim.Montage_IsPlaying(Clip)) return nullptr;
        FString Path=Clip.GetPathName();
        if (!Path.Contains("/Hits/Defeated/") || !Path.Contains("_Hit_Defeated_") || !Path.Contains("_Out_"))
            return nullptr;
        return Clip;
    }

    bool Allows(AGothicVRRuntime R, AGothicCharacter T)
    {
        return IsValid(T) && T!=R.Hero && T.GetWorld()==R.GetWorld() && IsValid(T.CharacterState) &&
            !T.IsPlayerControlled() && !T.IsDead() && !T.IsInConversation() &&
            !T.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
            !T.HasGameplayTag(GameplayTag::State_Immortal) && !T.HasGameplayTag(GameplayTag::State_UnKillable) &&
            !T.HasGameplayTag(GameplayTag::State_Invulnerable) && !T.HasGameplayTag(GameplayTag::State_IgnoreAllDamage) &&
            !T.HasGameplayTag(GameplayTag::Character_StayDefeated) && R.FinishingDamageFilterAllows(T);
    }

    // 0 discard, 1 submit the ordinary GAS hit once, 2 retain the untouched contact.
    // Wait only on native stand-up HP. Never submit twice based on an unchanged HP readback.
    int Disposition(AGothicVRRuntime R, AGothicCharacter T, FGothicVRMeleeHit& Hit, float Now)
    {
        if (!Allows(R,T) || Now-Hit.Time>6.0f || !IsValid(R.Hero) ||
            (R.Hero.GetActorLocation()-T.GetActorLocation()).Size()>300.0f) return 0;
        auto Current=ExitClip(T);
        if (IsValid(Current) && Current!=Hit.RisingClip) return 0;
        if (Current!=Hit.RisingClip) {
            // The outgoing montage may stop reporting IsPlaying before the
            // ability applies StandUp and removes Defeated. Keep the original
            // contact during this gap, without applying or repeating healing.
            if (Now-Hit.RisingSeen>0.75f || T.HasGameplayTag(GameplayTag::State_Ragdoll)) return 0;
            auto Other=T.GetCurrentMontage();
            if (IsValid(Other) && Other!=Hit.RisingClip) return 0;
            if (T.GetHealthAttribute()<=0 || T.IsDefeated()) return 2;
            return 1;
        }
        Hit.RisingSeen=Now;
        // Stock UGE_Ex_Damage suppresses the Health output for this precise pair.
        if (T.HasGameplayTag(GameplayTag::State_Defeated) && R.Hero.HasGameplayTag(GameplayTag::State_Attack))
        { R.RisingWake.LastDecision=1;return 2; }
        if (T.GetHealthAttribute()<=0) R.RisingWake.Advance(R,T,Current);
        return T.GetHealthAttribute()>0 ? 1 : 2;
    }
}

struct FGothicVRWakeReceipt
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UGA_Defeated_NPC Ability;
    UPROPERTY() UAnimMontage Clip;
    bool LeftKO=false;
    float InactiveSince=-1;
    bool Depleted=false;
}

namespace GothicVRRisingHit
{
    bool RegularActive(AGothicCharacter T)
    {
        auto ASC=T.GetGothicAbilitySystemComponent();
        FGameplayAbilitySpec S;
        return IsValid(ASC) && ASC.FindAbilitySpecFromClass(UGA_Defeated_NPC::StaticClass(),S) && S.ActiveCount>0;
    }
    UGA_Defeated_NPC Instance(AGothicCharacter T)
    {
        if (!IsValid(T) || !IsValid(T.CharacterState)) return nullptr;
        auto ASC=T.GetGothicAbilitySystemComponent();
        FGameplayAbilitySpec S;
        if (!IsValid(ASC) || !ASC.FindAbilitySpecFromClass(UGA_Defeated_NPC::StaticClass(),S))return nullptr;
        auto A=Cast<UGA_Defeated_NPC>(S.GetPrimaryInstance());
        if (!IsValid(A)) A=Cast<UGA_Defeated_NPC>(GothicGAS::GetAbilityInstanceByClass(T,UGA_Defeated_NPC::StaticClass()));
        if (!IsValid(A) || A==UGA_Defeated_NPC.GetDefaultObject() ||
            A.GetClass()!=UGA_Defeated_NPC::StaticClass() || A.GetAvatarActorFromActorInfo()!=T) return nullptr;
        return A;
    }
}

struct FGothicVRWakeLedger
{
    UPROPERTY() TArray<FGothicVRWakeReceipt> Paid;
    int Advanced=0;
    int Spent=0;
    int Cleaned=0;
    int LastDecision=0;
    int Attempts=0;
    int RepeatedKO=0;

    void MarkHit(AGothicCharacter T,float Before,float After)
    {
        if(Before<=0 || After>0)return;
        for(int I=0;I<Paid.Num();I++){
            if(Paid[I].Target==T){Paid[I].Depleted=true;return;}
        }
    }

    void RestoreOwned()
    {
        for(auto W : Paid) {
            auto A=W.Ability;
            if(IsValid(A) && A!=UGA_Defeated_NPC.GetDefaultObject() && IsValid(W.Target) &&
                A.GetAvatarActorFromActorInfo()==W.Target && A.m_StandUpEffect.Get()==UGE_GothicVRSpentWake::StaticClass())
                A.m_StandUpEffect=UGE_StandUp::StaticClass();
        }
        Paid.Empty();
    }

    void LeaveRuntime(bool StillPlaying)
    {
        if(Paid.IsEmpty())return;
        if(StillPlaying){
            auto Owner=Cast<AGothicVRWakeCleanup>(SpawnActor(AGothicVRWakeCleanup::StaticClass()));
            if(IsValid(Owner)){Owner.Ledger.Paid=Paid;Paid.Empty();return;}
        }
        RestoreOwned();
    }

    bool Consume(AGothicCharacter T)
    {
        for(int I=Paid.Num()-1;I>=0;I--){
            auto W=Paid[I];auto A=W.Ability;
            if(W.Target!=T || !IsValid(A) || A==UGA_Defeated_NPC.GetDefaultObject() ||
                A.GetAvatarActorFromActorInfo()!=T || A.m_StandUpEffect.Get()!=UGE_GothicVRSpentWake::StaticClass())continue;
            // More than one native callback may execute within the same
            // ability shutdown. Do not expose the original class between them.
            Spent++;return true;
        }
        return false;
    }

    bool Advance(AGothicVRRuntime R, AGothicCharacter T, UAnimMontage Clip)
    {
        Attempts++;
        if (!IsValid(Clip) || GothicVRRisingHit::ExitClip(T)!=Clip || !T.IsDefeated() ||
            T.GetHealthAttribute()>0 || !GothicVRRisingHit::Allows(R,T)) {LastDecision=2;return false;}
        for(auto Prior : Paid){if(Prior.Target==T){LastDecision=3;return false;}}
        auto A=GothicVRRisingHit::Instance(T);
        if (!IsValid(A)){LastDecision=4;return false;}
        if (!GothicVRRisingHit::RegularActive(T)){LastDecision=5;return false;}
        if (A.m_StandUpEffect.Get()!=UGE_StandUp::StaticClass()){LastDecision=6;return false;}
        auto ASC=T.GetGothicAbilitySystemComponent();
        auto Spec=ASC.MakeOutgoingSpec(UGE_StandUp::StaticClass(),1.0f,ASC.MakeEffectContext());
        FGothicVRWakeReceipt W;W.Target=T;W.Ability=A;W.Clip=Clip;
        A.m_StandUpEffect=UGE_GothicVRSpentWake::StaticClass();
        Paid.Add(W);
        ASC.ApplyGameplayEffectSpecToSelf(Spec);
        if(T.GetHealthAttribute()>0){
            // Build106: this precise regular NPC ability submits its StandUp
            // definition twice at the end of Out. Each is 20% of MaxHealth.
            ASC.ApplyGameplayEffectSpecToSelf(Spec);
            Advanced++;LastDecision=8;return true;
        }
        LastDecision=7;
        if(A.m_StandUpEffect.Get()==UGE_GothicVRSpentWake::StaticClass()) A.m_StandUpEffect=UGE_StandUp::StaticClass();
        for(int I=Paid.Num()-1;I>=0;I--){if(Paid[I].Ability==A)Paid.RemoveAt(I);}
        return false;
    }

    void Tick()
    {
        for(int I=Paid.Num()-1;I>=0;I--){
            auto W=Paid[I];auto T=W.Target;auto A=W.Ability;
            if(!IsValid(A) || !IsValid(T) || A.m_StandUpEffect.Get()!=UGE_GothicVRSpentWake::StaticClass()){
                Paid.RemoveAt(I);continue;
            }
            // If Gothic cancelled this ability without invoking its ordinary
            // StandUp effect, restore only the original NPC-owned instance.
            bool Active=GothicVRRisingHit::RegularActive(T);
            float Now=T.GetGameTimeSinceCreation();
            if(!Active && W.InactiveSince<0) W.InactiveSince=Now;
            bool Finished=!Active && Now-W.InactiveSince>=0.10f;
            if(Finished || (W.LeftKO && T.IsDefeated())){
                if(A!=UGA_Defeated_NPC.GetDefaultObject() && A.GetAvatarActorFromActorInfo()==T)
                    A.m_StandUpEffect=UGE_StandUp::StaticClass();
                Paid.RemoveAt(I);Cleaned++;
                if(Finished && W.Depleted && !T.IsDead() && !T.IsDefeated() && T.GetHealthAttribute()<=0 &&
                    !T.IsInConversation() && !T.HasGameplayTag(GameplayTag::State_PartOfCinematic) &&
                    !T.HasGameplayTag(GameplayTag::State_Immortal) && !T.HasGameplayTag(GameplayTag::State_Invulnerable) &&
                    !T.HasGameplayTag(GameplayTag::State_IgnoreAllDamage) && IsValid(T.CharacterState)){
                    T.CharacterState.AbilitySystemComponent.SendGameplayEvent(GameplayTag::Action_Defeated);
                    RepeatedKO++;
                }
                continue;
            }
            if(!T.IsDefeated())W.LeftKO=true;
            Paid[I]=W;
        }
    }
}

class UGE_GothicVRSpentWakeExec : UGE_ExecutionCalculationBase
{
    UFUNCTION(BlueprintOverride)
    void Execute(const FGameplayEffectCustomExecutionParameters& ExecutionParams,FGameplayEffectCustomExecutionOutput& OutExecutionOutput) const
    {
        auto ASC=Cast<UGothicAbilitySystemComponent>(ExecutionParams.GetTargetAbilitySystemComponent());
        if(!IsValid(ASC)) return;
        auto T=Cast<AGothicCharacter>(ASC.GetAvatar());
        if(!IsValid(T))return;
        auto R=UGothicVRInventoryBridge.GetDefaultObject().Runtime;
        if(IsValid(R) && R.GetWorld()==T.GetWorld() && R.RisingWake.Consume(T)) return;
        // A detached cleanup owner still holds the private ability until it ends.
        // This effect has no output even with no VR runtime registered.
    }
}

// Only needed when Reset scripts destroys the VR runtime during an already paid recovery.
class AGothicVRWakeCleanup : AActor
{
    default bNeverApplyTickOptimizations=true;
    UPROPERTY() FGothicVRWakeLedger Ledger;
    UFUNCTION(BlueprintOverride) void Tick(float32 Delta)
    {
        Ledger.Tick();
        if(Ledger.Paid.IsEmpty()) DestroyActor();
    }
    UFUNCTION(BlueprintOverride) void EndPlay(EEndPlayReason Reason){Ledger.RestoreOwned();}
}

class UGE_GothicVRSpentWake : UScriptGameplayEffect
{
    default DurationPolicy=EGameplayEffectDurationType::Instant;
    FGameplayEffectExecutionDefinition Def;
    default Def.CalculationClass=UGE_GothicVRSpentWakeExec::StaticClass();
    default Executions.Add(Def);
}
