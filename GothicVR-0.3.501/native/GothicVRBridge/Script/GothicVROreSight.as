class UVROreObserverClaim : UActorComponent
{
    UPROPERTY() AItemVisualWorld Target;
}

// Lifetime follows this physical piece of ore. The timer exists only during a throw.
class UVRReleasedOreSight : UPerceivableItemComponent
{
    default ActivationType=EPerceptionActivationType::Enabled;
    UPROPERTY() AGothicCharacter Thrower;
    UPROPERTY() AGothicCharacter Observer;
    UPROPERTY() UAbilityTask_PickUpItem Pickup;
    UPROPERTY() UVROreObserverClaim Claim;
    int Checks=0;
    int PendingChecks=0;

    bool Eligible(AGothicCharacter N) const
    {
        return VRLuteCanInterrupt(N,Thrower) && N.CanWalk() &&
            !N.HasGameplayTag(GameplayTag::CampRole_Leadership) &&
            !N.HasGameplayTag(GameplayTag::State_CantBeDistracted) &&
            !N.HasGameplayTag(GameplayTag::Debuff_Fear) &&
            !N.HasGameplayTag(GameplayTag::AIState_Conflict_Flee) &&
            !N.HasGameplayTag(GameplayTag::AIState_Conflict_Disengage) &&
            !N.HasGameplayTag(GameplayTag::AIState_Conflict_Warning);
    }

    bool Sees(AGothicCharacter N,AItemVisualWorld Item) const
    {
        FVector Eye; FRotator Facing;
        N.GetActorEyesViewPoint(Eye,Facing);
        FVector Point=Item.ActorLocation+FVector(0,0,3);
        FVector Direction=Point-Eye;
        if (Direction.SizeSquared()>400*400 || Facing.Vector().DotProduct(Direction.GetSafeNormal())<0.5) return false;
        TArray<AActor> Ignore; Ignore.Add(N); Ignore.Add(Item);
        FHitResult Hit;
        return !System::LineTraceSingle(Eye,Point,ETraceTypeQuery::Visibility,true,Ignore,EDrawDebugTrace::None,Hit,true);
    }

    void Cancel()
    {
        System::ClearTimer(this,"Consider");
        if (IsValid(Pickup) && !Pickup.IsFinished()) Pickup.EndTask();
        if (IsValid(Claim) && Claim.Target==Owner) Claim.Target=nullptr;
        Claim=nullptr; Pickup=nullptr; Observer=nullptr;
    }

    UFUNCTION()
    void Consider()
    {
        auto Item=Cast<AItemVisualWorld>(GetOwner());
        if (!IsValid(Item) || !IsValid(Thrower)) {Cancel();return;}
        if (IsValid(Pickup)) {
            PendingChecks++;
            if (Pickup.IsFinished() || PendingChecks>35 || !Eligible(Observer)) Cancel();
            return;
        }
        Checks++;
        if (Checks>12) {Cancel();return;}
        if (Item.GetVelocity().Size()>30.0f) return;
        auto Ownership=UOwnershipSubsystem::Get();
        if (!IsValid(Ownership) || !IsValid(Thrower.CharacterState)) return;
        if ((int(Ownership.GetOwnershipRelationOfItemInWorld(Thrower.CharacterState,Item)) & int(EOwnershipRelationFlags::Other))!=0) {Cancel();return;}
        FGameplayTagContainer Empty;
        auto Perception=UPerceptionSystem::Get();
        if (!IsValid(Perception)) return;
        auto Witnesses=Perception.GetAllCharactersSensing(Item,EPerceptionSense::See,Empty,Empty,99.0f);
        for (auto Witness : Witnesses) {
            if (Eligible(Witness) && Witness.HasGameplayTag(GameplayTag::AIState_InteractWithItem)) {
                Cancel();
                return;
            }
        }
        auto Nearby=UNearbyActorsSubsystem::Get();
        if (!IsValid(Nearby)) return;
        AGothicCharacter Best=nullptr;
        double Nearest=401;
        for(auto Actor:Nearby.FindActorsOfClassInRadius(AGothicCharacter,Item.ActorLocation,400.0f)) {
            auto N=Cast<AGothicCharacter>(Actor);
            if (!Eligible(N) || N.HasGameplayTag(GameplayTag::AIState_InteractWithItem)) continue;
            auto Existing=UVROreObserverClaim::Get(N);
            if(IsValid(Existing) && IsValid(Existing.Target)) continue;
            double D=N.ActorLocation.Distance(Item.ActorLocation);
            if (D<Nearest && Sees(N,Item)) {Best=N;Nearest=D;}
        }
        if (!IsValid(Best)) return;
        auto AI=Cast<UGameplayAbility_CharacterAI_Gothic>(Best.CharacterState.GetAI());
        if (!IsValid(AI)) return;
        Claim=UVROreObserverClaim::GetOrCreate(Best);
        if (!IsValid(Claim)) {Cancel();return;}
        Claim.Target=Item; Observer=Best;
        Pickup=TaskPickUpSpecificItem(AI,Item);
        if (IsValid(Pickup)) Pickup.ReadyForActivation();
        else Cancel();
    }
}

namespace GothicVROreSight
{
    bool IsOre(AItemVisualWorld Item)
    {
        return IsValid(Item) && Item.m_WorldItemDefinition==UItMi_Orenugget::StaticClass();
    }

    void Update(AItemVisualWorld Item,bool Released)
    {
        if (!IsOre(Item)) return;
        auto Source=UVRReleasedOreSight::Get(Item);
        if (!Released) {
            if (IsValid(Source)) { Source.Cancel(); Source.DestroyComponent(Item); }
            return;
        }
        if (IsValid(Source)) return;
        auto Stock=Cast<UPerceivableItemComponent>(Item.m_PerceptionComponent);
        if (IsValid(Stock) && Stock.ActivationType==EPerceptionActivationType::Enabled && Stock.IsActive()) return;
        Source=UVRReleasedOreSight::Create(Item);
        if (IsValid(Source)) {
            Source.Activate(true);
            Source.Thrower=Cast<AGothicCharacter>(Gameplay::GetPlayerCharacter(0));
            System::SetTimer(Source,n"Consider",0.3f,true,false,0.75f);
        }
    }
}
