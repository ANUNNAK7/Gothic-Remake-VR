// One physical world item can pass between hands before entering inventory.
class UVRWorldItemClaim : UActorComponent
{
    bool Reported=false;
}

// Gothic registers a pickup on the hero. An attached VR item can leave
// the sight sensor before the observer's delayed assessment runs.
struct FVRSeenWorldTheft
{
    UPROPERTY() TArray<AGothicCharacter> Witnesses;
    UPROPERTY() TSubclassOf<UItemDefinition> ItemClass;
    TArray<int> PriorIDs;
    float Due=0;
    float Expires=0;
}

namespace GothicVRWorldTheft
{
    bool AssessMissingWitness(UCrimeMemorySubsystem Memory,UCrimeProcessingSubsystem_Human Crimes,
        AGothicCharacter Hero,AGothicCharacter Witness,const FGlobalCrimeDataEntry&in Global)
    {
        if (!IsValid(Witness) || Witness.GetWorld()!=Hero.GetWorld() || Witness.IsDead() ||
            Witness.IsDefeated() || !IsValid(Witness.CharacterState)) return false;
        auto Self=Witness.CharacterState;
        auto AI=Witness.GetCharacterAI();
        if (!IsValid(AI) || (Self.HasGameplayTag(GameplayTag::State_IgnoreCrimes_Party) &&
            Self.IsInPartyWith(Hero.CharacterState)) || Memory.CharacterHasRelativeCrime(Self,Global.ID)) return false;
        Memory.CreateRelativeMemoriesToCrime(Self,Global.ID,ERelativeCrimeOrigin::Witness);
        FRelativeCrimeDataEntry Relative;
        if (!Memory.GetRelativeCrime(Relative,Global.ID,Self)) return false;
        FCrimeEntry Crime(Global,Relative);
        if (!Crime.bIsValid) return false;
        float Severity=Crimes.EvaluateCrimeEntry(Self,Crime);
        if (Math::Abs(Severity)>0.01f)
            Severity=Crimes.EvaluateCrimesInMemoryForCharacter(Self,Hero.CharacterState).NormalizedSeverity;
        FRememberedPerception Event;
        if (!Crimes.CreateAssessmentPerceptionFromCrime(Event,Crime,Severity)) return false;
        AI.AssessEventWithExtraTags(Event.EventTag,Event,Event.ContextTags);
        return true;
    }
}
