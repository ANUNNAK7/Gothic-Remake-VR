// Fist marks belong to the struck character and follow its animated bone.
struct FVRHandMark
{
    UPROPERTY() UDecalComponent Patch;
    UPROPERTY() UMaterialInstanceDynamic Tint;
    FName Bone;
    FVector LocalPoint;
    int Hits;
}

class UVRHandMarkState : UActorComponent
{
    UPROPERTY() TArray<FVRHandMark> Marks;
    UPROPERTY() UMaterialInterface Material;
}

namespace GothicVRHandMarks
{
    float32 BeginFist(UGothicBloodComponent Blood)
    {
        if (!IsValid(Blood)) return 0.0f;
        float32 Previous=Blood.HitBloodAmount;
        Blood.HitBloodAmount=Previous*0.16f;
        return Previous;
    }
    void EndFist(UGothicBloodComponent Blood,float32 Previous)
    {
        if (IsValid(Blood)) Blood.HitBloodAmount=Previous;
    }

    void RecordHit(AGothicCharacter Target,FName Bone,FVector Point,FVector Velocity)
    {
        if (!IsValid(Target) || !Target.IsHuman() || !IsValid(Target.Mesh) ||
            Target.Mesh.GetBoneIndex(Bone)<0 || Velocity.SizeSquared()<1.0f) return;
        auto Frame=Target.Mesh.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        auto Local=Frame.InverseTransformPosition(Point);
        auto State=UVRHandMarkState::GetOrCreate(Target);
        if (!IsValid(State)) return;
        int Index=-1;
        for (int I=State.Marks.Num()-1; I>=0; --I)
        {
            if (!IsValid(State.Marks[I].Patch) || !IsValid(State.Marks[I].Tint))
                State.Marks.RemoveAt(I);
        }
        for (int I=0; I<State.Marks.Num(); ++I)
        {
            if (State.Marks[I].Bone==Bone && State.Marks[I].LocalPoint.Distance(Local)<=3.5f)
            { Index=I;break; }
        }
        bool Face=Bone==n"head";
        if (Index<0)
        {
            if (!IsValid(State.Material))
            {
                FSoftObjectPath Asset("/Game/Assets/VFX/Particles/Magic/AdditionalResources/TransformAssets/Materials/Decals/MI_BloodDecal_02.MI_BloodDecal_02");
                State.Material=Cast<UMaterialInterface>(Asset.TryLoad());
            }
            if (!IsValid(State.Material)) return;
            auto D=UDecalComponent::Create(Target);
            if (!IsValid(D)) return;
            D.AttachToComponent(Target.Mesh,Bone,EAttachmentRule::KeepWorld);
            if (D.GetAttachParent()!=Target.Mesh) { D.DestroyComponent(D);return; }
            D.DecalSize=Face ? FVector(1.6,2.6,2.1) : FVector(2.0,3.5,2.6);
            D.SetWorldLocationAndRotation(Point,Velocity.Rotation());
            D.SetDecalMaterial(State.Material);
            auto M=D.CreateDynamicMaterialInstance();
            if (!IsValid(M)) { D.DestroyComponent(D);return; }
            // Keep the oldest visible mark until a replacement actually exists.
            if (State.Marks.Num()>=8)
            {
                auto OldPatch=State.Marks[0].Patch;
                OldPatch.DestroyComponent(OldPatch);
                State.Marks.RemoveAt(0);
            }
            FVRHandMark NewMark;
            NewMark.Patch=D;NewMark.Tint=M;NewMark.Bone=Bone;NewMark.LocalPoint=Local;
            Index=State.Marks.Num();State.Marks.Add(NewMark);
        }
        State.Marks[Index].Hits=Math::Min(State.Marks[Index].Hits+1,5);
        int Count=State.Marks[Index].Hits;
        auto MID=State.Marks[Index].Tint;
        float32 Wear=float32(Count-1)*0.25f;
        FLinearColor Color=Face ? FLinearColor(0.13f+0.07f*Wear,0.045f-0.022f*Wear,0.105f-0.042f*Wear,1.0f)
                                : FLinearColor(0.17f+0.09f*Wear,0.048f-0.025f*Wear,0.027f-0.012f*Wear,1.0f);
        MID.SetVectorParameterValue(n"MainColor",Color);
        MID.SetVectorParameterValue(n"SecondaryColor",Color*0.65f);
        MID.SetScalarParameterValue(n"Alpha",0.10f+0.12f*Count);
        MID.SetScalarParameterValue(n"Roughness",Face ? 0.85f : 0.60f);
    }
}
