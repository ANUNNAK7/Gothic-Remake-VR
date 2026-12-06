// A candidate travels with the original damage/finisher request. Only its
// owner can acknowledge the hit after the game's damage rules have run.
struct FGothicVRBladeContact
{
    UPROPERTY() AGothicCharacter Target;
    UPROPERTY() UWeaponMeleeDefinition Weapon;
    FName Bone;
    FVector LocalPoint;
    FVector LocalNormal;
    int Swing = -1;
    float32 Speed;
    bool Thrust;
    bool TipHold;
    bool ExactSegment;
    bool CutOnly;
    bool AfterRecovery;
    bool KillingBlow;
    FVector TravelDirection;
    float Time;
}

namespace GothicVRSwordContact
{
    bool IsSword(UWeaponMeleeDefinition W)
    {
        return IsValid(W) && (W.ItemType==GameplayTag::Item_Weapon_Sword_OneHand ||
            W.ItemType==GameplayTag::Item_Weapon_Sword_TwoHand);
    }

    bool AllowsFlesh(AGothicCharacter T,const FHitResult&in Hit)
    {
        auto Physical=Hit.GetPhysMaterial();
        if (IsValid(Physical))
        {
            FString Surface=Physical.GetName().ToString().ToLower();
            if (Surface.Contains("metal") || Surface.Contains("leather") || Surface.Contains("armor")) return false;
        }
        auto Region=Cast<UMeshComponent>(Hit.GetComponent());
        if (IsValid(Region) && Region.GetNumMaterials()==1)
        {
            auto Material=Region.GetMaterial(0);
            if (IsValid(Material))
            {
                FString Name=Material.GetName().ToString().ToLower();
                if (Name.Contains("armor") || Name.Contains("metal") || Name.Contains("leather")) return false;
                if (Name.Contains("skin") || Name.Contains("face")) return true;
            }
        }
        // Gothic applies the armor visual's material tag to the character. A
        // generic skeletal surface alone does not establish that skin is exposed.
        return !T.HasGameplayTag(GameplayTag::ArmorMaterial_Metal) &&
            !T.HasGameplayTag(GameplayTag::ArmorMaterial_Ore) &&
            !T.HasGameplayTag(GameplayTag::ArmorMaterial_Leather) &&
            !T.HasGameplayTag(GameplayTag::ArmorMaterial_MineCrawler);
    }

    bool Locate(AGothicCharacter T,const FHitResult&in Hit,FGothicVRBladeContact&out Out)
    {
        if (!IsValid(T.Mesh) || (IsValid(Hit.GetActor()) && Hit.GetActor()!=T) || !AllowsFlesh(T,Hit)) return false;
        auto M=T.Mesh;
        FVector Point=Hit.ImpactPoint;
        FVector Normal=Hit.ImpactNormal;
        FName Bone=Hit.BoneName;
        if (Hit.GetComponent()!=M || M.GetBoneIndex(Bone)<0)
        {
            FVector Closest,SurfaceNormal;
            float32 Dist;
            if (!M.GetClosestPointOnPhysicsAsset(Point,Closest,SurfaceNormal,Bone,Dist) ||
                M.GetBoneIndex(Bone)<0 || (Closest-Point).SizeSquared()>144.0f) return false;
            Point=Closest;
            if (!SurfaceNormal.IsNearlyZero()) Normal=SurfaceNormal;
        }
        auto Frame=M.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        if (Normal.IsNearlyZero()) Normal=(Point-Frame.Location).GetSafeNormal();
        if (Normal.IsNearlyZero()) Normal=T.GetActorForwardVector();
        Out.Target=T;Out.Bone=Bone;Out.LocalPoint=Frame.InverseTransformPosition(Point);
        Out.LocalNormal=Frame.InverseTransformVectorNoScale(Normal);
        return true;
    }

    bool BareHead(AGothicCharacter T,const FHitResult&in Hit)
    {
        auto Physical=Hit.GetPhysMaterial();
        if (IsValid(Physical)) {
            FString Surface=Physical.GetName().ToString().ToLower();
            if (Surface.Contains("armor") || Surface.Contains("metal") || Surface.Contains("leather")) return false;
        }
        bool Face=false;
        TArray<UActorComponent> Meshes;
        T.GetComponentsByClass(USkeletalMeshComponent::StaticClass(),Meshes);
        for (auto Component : Meshes) {
            auto M=Cast<USkeletalMeshComponent>(Component);
            if (!IsValid(M) || !M.IsVisible() || M.bHiddenInGame) continue;
            for (auto Slot : M.GetMaterialSlotNames()) {
                int Index=M.GetMaterialIndex(Slot);
                if (Index<0 || !M.IsMaterialSectionShown(Index,0)) continue;
                FString Label=Slot.ToString().ToLower();
                if (Label.Contains("helm") || Label.Contains("hood") ||
                    Label.Contains("headgear") || Label.Contains("headwear") || Label.Contains("mask")) return false;
                if (Label.Contains("face") || Label.Contains("head")) Face=true;
            }
        }
        return Face;
    }

    bool StoreSegment(AGothicCharacter T,const FHitResult&in Hit,FName Selected,const FVector&in Closest,
        const FVector&in SurfaceNormal,const FVector&in Delta,FGothicVRBladeContact&out Out,bool AllowCovered)
    {
        auto M=T.Mesh;
        FName Bone=Selected;
        FVector Normal=SurfaceNormal;
        FName Joint=Bone;
        for (int J=0; J<16 && Joint!=NAME_None; ++J) {
            if (Joint==n"head") { Bone=Joint; break; }
            Joint=M.GetParentBone(Joint);
        }
        Out.CutOnly=!AllowsFlesh(T,Hit) && (Bone!=n"head" || !BareHead(T,Hit));
        if (Out.CutOnly && (!AllowCovered || (T.IsHuman() && GothicVRSeveredPart::Distal(Bone)==NAME_None))) return false;
        auto Frame=M.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        if (Normal.IsNearlyZero()) Normal=-Delta.GetSafeNormal();
        Out.Target=T;Out.Bone=Bone;Out.ExactSegment=true;Out.TravelDirection=Delta.GetSafeNormal();
        Out.LocalPoint=Frame.InverseTransformPosition(Closest);
        Out.LocalNormal=Frame.InverseTransformVectorNoScale(Normal);
        return true;
    }

    bool LocateSegment(AGothicCharacter T,const FHitResult&in Hit,const FVector&in Start,
        const FVector&in End,FGothicVRBladeContact&out Out,bool AllowCovered=false)
    {
        auto M=T.Mesh;
        FVector Delta=End-Start;
        float Length=Delta.Size();
        if (!IsValid(M) || (IsValid(Hit.GetActor()) && Hit.GetActor()!=T) || Length<0.05f || Length>170.0f ||
            (Hit.ImpactPoint-Start).Size()>Length+20.0f) return false;
        FVector Pos,Norm;
        FName Body;
        FHitResult Confirmed;
        if (M.SphereTraceComponent(Start,End,1.3f,false,false,false,Pos,Norm,Body,Confirmed) &&
            M.GetBoneIndex(Body)>=0)
            return StoreSegment(T,Confirmed,Body,Pos,Norm,Delta,Out,AllowCovered);
        int Steps=int(Length/2.5f)+1;
        for (int I=0; I<=Steps; ++I) {
            FVector P=Start+Delta*(float(I)/float(Steps));
            FVector Closest,Normal;
            FName Bone;
            float32 Dist;
            if (!M.GetClosestPointOnPhysicsAsset(P,Closest,Normal,Bone,Dist) || M.GetBoneIndex(Bone)<0 ||
                (P-Closest).SizeSquared()>4.0f) continue;
            return StoreSegment(T,Hit,Bone,Closest,Normal,Delta,Out,AllowCovered);
        }
        return false;
    }
}
