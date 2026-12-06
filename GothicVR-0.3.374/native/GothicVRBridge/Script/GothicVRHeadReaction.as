struct FGothicVRJawClip
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UAnimInstance Anim;
    UPROPERTY() UAnimMontage Clip;
    float Remaining;
}
struct FGothicVRHeadRecoil
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() USkeletalMeshComponent Mesh;

    float Age;
}

class UGothicVRHeadReaction : UObject
{
    UPROPERTY() TArray<FGothicVRHeadRecoil> Active;
    UPROPERTY() UAnimSequence JawStartle;
    UPROPERTY() UAnimSequence JawBreath;
    UPROPERTY() TArray<FGothicVRJawClip> Faces;
    bool AssetsTried=false;
    int FacialPlays=0;
    void Warm()
    {
        if (AssetsTried) return;
        AssetsTried=true;
        FSoftObjectPath A("/Game/PhotoMode/PosesFacial/Surprised.Surprised");
        FSoftObjectPath B("/Game/AnimLibrary/Humanoid/Man/Facial/GeneralExpressions/FA_Man_Breathe_01.FA_Man_Breathe_01");
        JawStartle=Cast<UAnimSequence>(A.TryLoad());JawBreath=Cast<UAnimSequence>(B.TryLoad());
    }
    bool Jaw(AGothicCharacter T,bool Breath)
    {
        if (!IsValid(T) || T.IsActorBeingDestroyed() || !T.IsHuman() || !IsValid(T.Mesh) ||
            T.IsInConversation() || T.Mesh.GetBoneIndex(n"face_C_jaw")<0) return false;
        auto Anim=T.Mesh.GetAnimInstance();
        if (!IsValid(Anim) || Faces.Num()>=8 || Anim.IsSlotActive(n"DialogFacials")) return false;
        bool Replacing=false;
        for (int I=Faces.Num()-1;I>=0;I--)
        {
            if (Faces[I].Target!=T) continue;
            if (!Breath) return false;
            auto Prev=Faces[I];
            if (Prev.Anim==Anim && IsValid(Prev.Clip) && Anim.Montage_IsPlaying(Prev.Clip))
            { Anim.Montage_Stop(0.05f,Prev.Clip);Replacing=true; }
            Faces.RemoveAt(I);
        }
        if (!Replacing && Anim.IsSlotActive(n"ActionFacials")) return false;
        Warm();
        UAnimSequence Sequence=Breath ? JawBreath : JawStartle;
        if (!IsValid(Sequence)) return false;
        auto Clip=Anim.PlaySlotAnimationAsDynamicMontage(Sequence,n"ActionFacials",0.045f,0.10f,1.0f,Breath ? 1 : 12);
        if (!IsValid(Clip)) return false;
        FGothicVRJawClip F;F.Target=T;F.Anim=Anim;F.Clip=Clip;F.Remaining=Breath ? 0.55f : 0.18f;
        Faces.Add(F);FacialPlays++;return true;
    }
    bool Exhale(AGothicCharacter T)
    {
        return IsValid(T) && IsValid(T.CharacterState) && T.IsDead() && Jaw(T,true);
    }
    void FaceTick(float Delta)
    {
        for (int I=Faces.Num()-1; I>=0; I--)
        {
            auto F=Faces[I];F.Remaining-=Delta;
            if (!IsValid(F.Anim) || !IsValid(F.Clip) || !F.Anim.Montage_IsPlaying(F.Clip)) { Faces.RemoveAt(I);continue; }
            if (F.Remaining<=0 || !IsValid(F.Target) || F.Target.IsActorBeingDestroyed() || !IsValid(F.Target.Mesh) ||
                F.Target.Mesh.GetAnimInstance()!=F.Anim || F.Target.IsInConversation())
            { F.Anim.Montage_Stop(0.10f,F.Clip);Faces.RemoveAt(I); }
            else Faces[I]=F;
        }
    }
    // Own only the kinematic bodies we enable. Downed recovery releases these
    // together with its other leases, before the stock get-up montage starts.
    void FreeCarriedJaw(AGothicCharacter T,FGothicVRDownedBody& Body)
    {
        auto Mesh=T.Mesh;
        FName JawBone=n"face_C_jaw";
        if (!Body.OwnPelvis || Body.Mesh!=Mesh || !IsValid(Mesh) || !Mesh.IsSimulatingPhysics(n"head") ||
            Mesh.GetBoneIndex(JawBone)<0 || !Mesh.BoneIsChildOf(JawBone,n"head") ||
            Mesh.GetBoneMass(JawBone)<=0 || Mesh.IsSimulatingPhysics(JawBone)) return;
        Mesh.SetBodySimulatePhysics(JawBone,true);
        if (!Mesh.IsSimulatingPhysics(JawBone)) return;
        Body.OwnedSpine.Add(JawBone);
        // The small body follows its skeleton joint; the face below it still uses facial animation.
        Mesh.SetAllBodiesBelowPhysicsBlendWeight(JawBone,0.0f,false,true);
    }

    bool ReleaseDownedNeck(AGothicCharacter T,FGothicVRDownedBody& Body)
    {
        if (!IsValid(T) || !T.IsHuman() || T.IsDead() || !T.IsDefeated() ||
            !IsValid(T.Mesh) || T.Mesh!=Body.Mesh || T.Mesh.GetBoneIndex(n"head")<0) return false;
        if (Body.PassiveNeck!=n"None") return true;
        auto Mesh=T.Mesh;
        if (T.HasGameplayTag(GameplayTag::State_Ragdoll) || (Mesh.IsSimulatingPhysics(n"pelvis") && !Body.OwnPelvis))
            return Mesh.IsSimulatingPhysics(n"head");
        if ((int(Mesh.GetCollisionEnabled())!=2 && int(Mesh.GetCollisionEnabled())!=3) ||
            Mesh.GetCollisionResponseToChannel(ECollisionChannel::ECC_WorldStatic)!=ECollisionResponse::ECR_Block) return false;
        // Transfer a briefly owned standing recoil without letting its timer
        // disable the head on a later tick of this defeat.
        for (int I=Active.Num()-1; I>=0; --I)
            if (Active[I].Mesh==Mesh)
            {
                if (!Body.OwnedSpine.Contains(n"head")) Body.OwnedSpine.Add(n"head");
                Active.RemoveAt(I);
            }
        if (Mesh.IsSimulatingPhysics(n"head") && !Body.OwnedSpine.Contains(n"head")) return true;
        TArray<FName> Chain;
        Chain.Add(n"neck_01");Chain.Add(n"neck_02");Chain.Add(n"head");
        for (FName Bone : Chain)
        {
            if (Mesh.GetBoneIndex(Bone)<0) continue;
            if (!Mesh.IsSimulatingPhysics(Bone))
            {
                Mesh.SetBodySimulatePhysics(Bone,true);
                if (!Mesh.IsSimulatingPhysics(Bone)) continue;
                if (!Body.OwnedSpine.Contains(Bone)) Body.OwnedSpine.Add(Bone);
            }
            if (Body.PassiveNeck==n"None" && Body.OwnedSpine.Contains(Bone)) Body.PassiveNeck=Bone;
        }
        if (Body.PassiveNeck!=n"None")
        {
            Mesh.SetAllBodiesBelowPhysicsBlendWeight(Body.PassiveNeck,1.0f,false,true);
            if (Body.OwnedSpine.Contains(n"face_C_jaw"))
                Mesh.SetAllBodiesBelowPhysicsBlendWeight(n"face_C_jaw",0.0f,false,true);
        }
        return Mesh.IsSimulatingPhysics(n"head");
    }
    int Applied=0;
    // Whole-body ragdolls remain owned by Gothic. Only acquire a kinematic head.
    bool Hit(AGothicCharacter T,FVector Point,FVector Velocity)
    {
        if (!IsValid(T) || T.IsActorBeingDestroyed() || !IsValid(T.CharacterState) ||
            !T.IsHuman() || !IsValid(T.Mesh) ||
            T.IsInConversation() || T.HasGameplayTag(GameplayTag::State_PartOfCinematic) ||
            T.HasGameplayTag(GameplayTag::State_Invulnerable) || T.Mesh.GetBoneIndex(n"head")<0) return false;
        auto Mesh=T.Mesh;
        FVector Head=Mesh.GetSocketLocation(n"head");
        if ((Head-Point).SizeSquared()>28*28 || Velocity.SizeSquared()<30*30) return false;
        Jaw(T,false);
        bool Owned=false;
        for (int I=0; I<Active.Num(); I++)
        {
            if (Active[I].Mesh==Mesh) { Active[I].Age=0; Owned=true; break; }
        }
        if (!Mesh.IsSimulatingPhysics(n"head"))
        {
            if (Owned || Active.Num()>=8 || Mesh.IsSimulatingPhysics(n"pelvis") ||
                T.HasGameplayTag(GameplayTag::State_Ragdoll)) return false;
            Mesh.SetBodySimulatePhysics(n"head",true);
            if (!Mesh.IsSimulatingPhysics(n"head")) return false;
            FGothicVRHeadRecoil R; R.Target=T; R.Mesh=Mesh;
            Active.Add(R);
            Mesh.SetAllBodiesBelowPhysicsBlendWeight(n"head",0.85f,false,true);
        }
        FVector Center=Mesh.GetCenterOfMass(n"head");
        FVector Lever=(Point-Center).GetClampedToMaxSize(11.0f);
        // A near-central impulse translates the head with almost no rotation.
        // The neck-to-skull axis follows a prone or sideways target as well.
        FVector Up=(Head-Mesh.GetSocketLocation(n"neck_01")).GetSafeNormal();
        bool Passive=T.IsDefeated() || T.IsDead() || Mesh.IsSimulatingPhysics(n"pelvis");
        float Height=Passive ? 8.0f : 4.0f;
        if (Lever.DotProduct(Up)<Height) Lever+=Up*(Height-Lever.DotProduct(Up));
        FVector Contact=Center+Lever.GetClampedToMaxSize(11.0f);
        float Mass=Math::Clamp(float(Mesh.GetBoneMass(n"head")),0.1f,12.0f);
        float SpeedLimit=Passive ? 160.0f : 120.0f;
        float Transfer=Passive ? 0.58f : 0.46f;
        Mesh.AddImpulseAtLocation((Velocity*Transfer).GetClampedToMaxSize(SpeedLimit)*Mass,Contact,n"head");
        Applied++;
        return true;
    }
    void Tick(float Delta)
    {
        FaceTick(Delta);
        for (int I=Active.Num()-1; I>=0; I--)
        {
            auto R=Active[I];
            if (!IsValid(R.Target) || R.Target.IsActorBeingDestroyed() || !IsValid(R.Target.CharacterState) ||
                !IsValid(R.Mesh) || R.Mesh!=R.Target.Mesh ||
                R.Mesh.IsSimulatingPhysics(n"pelvis") || R.Target.HasGameplayTag(GameplayTag::State_Ragdoll))
            { Active.RemoveAt(I); continue; }
            R.Age+=Delta;
            float Weight=0.85f*Math::Clamp((0.25f-R.Age)/0.17f,0.0f,1.0f);
            R.Mesh.SetAllBodiesBelowPhysicsBlendWeight(n"head",Weight,false,true);
            if (Weight<=0) { R.Mesh.SetBodySimulatePhysics(n"head",false); Active.RemoveAt(I); }
            else Active[I]=R;
        }
    }
    void Reset() { Tick(1.0f); }
}
