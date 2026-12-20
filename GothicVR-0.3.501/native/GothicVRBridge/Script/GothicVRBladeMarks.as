// Sword wounds belong to the struck actor. Impact FX use the same confirmed
// surface point on both sides of the living/dead transition.
class UVRBladeWounds : UActorComponent
{
    UPROPERTY() TArray<UDecalComponent> Marks;
    UPROPERTY() UMaterialInterface Blood;
    UPROPERTY() UNiagaraSystem Burst;
    bool ColoredBurst=false;
    int LastSwing=-1;
    int BurstsCreated=0;
    int SoundsPlayed=0;
}

namespace GothicVRBladeMarks
{
    UMaterialInterface LoadMarkMaterial()
    {
        FSoftObjectPath Mat("/Game/Assets/VFX/Particles/Magic/AdditionalResources/TransformAssets/Materials/Decals/MI_BloodDecal_02.MI_BloodDecal_02");
        return Cast<UMaterialInterface>(Mat.TryLoad());
    }
    bool MetalName(const FString&in SourceName)
    {
        FString Name=SourceName.ToLower();
        return Name.Contains("metal") || Name.Contains("chainmail") || Name.Contains("chain_mail") ||
            Name.Contains("steel") || Name.Contains("ironplate");
    }

    bool Accepts(AGothicCharacter Target,const FHitResult&in Hit)
    {
        auto Physical=Hit.GetPhysMaterial();
        if (IsValid(Physical) && (Physical.SurfaceType==EPhysicalSurface::Metal ||
            MetalName(Physical.GetName().ToString()))) return false;
        auto Piece=Cast<UMeshComponent>(Hit.GetComponent());
        UMaterialInterface Material;
        if (IsValid(Piece)) {
            if (Hit.FaceIndex>=0) {
                int Section=-1;
                Material=Piece.GetMaterialFromCollisionFaceIndex(Hit.FaceIndex,Section);
            }
            if (!IsValid(Material) && Piece.GetNumMaterials()==1) Material=Piece.GetMaterial(0);
        }
        if (IsValid(Material)) {
            FString Name=Material.GetName().ToString().ToLower();
            if (MetalName(Name)) return false;
            // Some prebaked outfits use a material called Base_Skin for the
            // entire costume, including plates. Such a name cannot prove skin.
            if (Name.Contains("face") || Name.Contains("cloth") ||
                Name.Contains("leather")) return true;
        }
        // A shared character physics asset can report the same generic surface
        // on a breastplate and a face. Allow an uncovered head on a metal kit.
        bool MetalKit=Target.HasGameplayTag(GameplayTag::ArmorMaterial_Metal) ||
            Target.HasGameplayTag(GameplayTag::ArmorMaterial_Ore);
        auto Inventory=Target.GetInventory();
        if (!MetalKit && IsValid(Inventory) && IsValid(Inventory.EquippedArmor))
            MetalKit=Inventory.EquippedArmor.HasItemSpec(GameplayTag::ArmorMaterial_Metal) ||
                Inventory.EquippedArmor.HasItemSpec(GameplayTag::ArmorMaterial_Ore);
        if (MetalKit) {
            return GothicVRSeveredPart::Inside(Target.Mesh,Hit.BoneName,n"head") &&
                GothicVRSwordContact::BareHead(Target,Hit);
        }
        return true;
    }

    bool Apply(AGothicVRRuntime Runtime,AGothicCharacter Target,const FHitResult&in Hit,int Swing,bool Thrust,float Speed)
    {
        if (Speed<1.35f || !IsValid(Target) || !IsValid(Target.Mesh) || Hit.GetActor()!=Target || Swing<0 ||
            Target.Mesh.GetBoneIndex(Hit.BoneName)<0 || Target.Mesh.IsBoneHiddenByName(Hit.BoneName) ||
            Hit.ImpactNormal.IsNearlyZero() || !Accepts(Target,Hit)) return false;
        auto State=UVRBladeWounds::GetOrCreate(Target);
        if (!IsValid(State) || State.LastSwing==Swing) return false;
        FLinearColor Fluid;
        if (!GothicVRBloodPalette::Sample(Target,Fluid)) return false;
        if (!IsValid(State.Blood)) {
            if (!IsValid(Runtime.VRImpactMaterial)) Runtime.VRImpactMaterial=LoadMarkMaterial();
            State.Blood=Runtime.VRImpactMaterial;
        }
        bool Colored=GothicVRBloodPalette::Swatch(Fluid)!=0;
        if (!IsValid(State.Burst) || State.ColoredBurst!=Colored) {
            // This cooked system has no particle CameraOffset module. The old
            // generic montage burst could move sprites toward the viewer.
            State.Burst=Colored ? Runtime.VRTintedBurst : Runtime.VRDefaultBurst;
            if (!IsValid(State.Burst)) {
                State.Burst=GothicVRBloodPalette::Burst(Fluid);
                if (Colored) Runtime.VRTintedBurst=State.Burst;
                else Runtime.VRDefaultBurst=State.Burst;
            }
            State.ColoredBurst=Colored;
        }
        if (!IsValid(State.Blood)) return false;
        auto Mark=UDecalComponent::Create(Target);
        if (!IsValid(Mark)) return false;
        Mark.AttachToComponent(Target.Mesh,Hit.BoneName,EAttachmentRule::KeepWorld);
        if (Mark.GetAttachParent()!=Target.Mesh) { Mark.DestroyComponent(Mark);return false; }
        FVector Outward=Hit.ImpactNormal.GetSafeNormal();
        float Amount=Math::Clamp(Speed/3.5f,0.35f,1.0f);
        Mark.DecalSize=FVector(3.0,Thrust?1.8:1.45,Thrust?2.2:3.6+2.2*Amount);
        Mark.SetWorldLocationAndRotation(Hit.ImpactPoint+Outward*0.4f,(-Outward).Rotation());
        Mark.SetDecalMaterial(State.Blood);
        Mark.SetFadeScreenSize(0.0f);
        Mark.SortOrder=4;
        auto Tint=Mark.CreateDynamicMaterialInstance();
        if (!IsValid(Tint)) { Mark.DestroyComponent(Mark);return false; }
        Tint.SetVectorParameterValue(n"MainColor",FLinearColor(0.37f,0.012f,0.007f,1));
        Tint.SetVectorParameterValue(n"SecondaryColor",FLinearColor(0.105f,0.004f,0.002f,1));
        if (Colored) GothicVRBloodPalette::ColorMark(Tint,Fluid);
        Tint.SetScalarParameterValue(n"Alpha",0.76f);
        TArray<USkeletalMeshComponent> Meshes;
        Target.GetComponentsByClass(USkeletalMeshComponent,Meshes);
        for (auto M : Meshes) {
            if (IsValid(M) && M.IsVisible() && !M.bHiddenInGame) M.SetReceivesDecals(true);
        }
        if (State.Marks.Num()>=24) {
            auto Old=State.Marks[0];
            if (IsValid(Old)) Old.DestroyComponent(Old);
            State.Marks.RemoveAt(0);
        }
        State.Marks.Add(Mark);
        State.LastSwing=Swing;
        // Build106 selects FMOD source 5 for blades striking flesh.
        if (Runtime.SoundBodyHitAt(Hit.ImpactPoint,5.0f)) ++State.SoundsPlayed;
        if (IsValid(State.Burst)) {
            float Scale=0.10f+0.09f*Amount;
            // The decal's +X projects into the skin. Spawn at the same moving
            // surface, facing out, before the first particle simulation step.
            auto Splash=Niagara::SpawnSystemAttached(State.Burst,Mark,n"None",FVector(0,0,0),
                FRotator(0,180,0),EAttachLocation::KeepRelativeOffset,true,false);
            if (IsValid(Splash))
            {
                Splash.SetAbsolute(false,false,true);
                Splash.SetWorldScale3D(FVector(Scale));
                GothicVRBloodPalette::ColorBurst(Splash,Fluid);
                Splash.Activate(true);
                ++State.BurstsCreated;
            }
        }
        return true;
    }
}
