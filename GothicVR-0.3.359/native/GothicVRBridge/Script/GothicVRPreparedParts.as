// Build106 .gpart files contain independently baked, closed pieces. No source
// skeletal component is modified until the caller commits its complete cut.
struct FGothicVRPartReader
{
    FString Text;
    int Offset=0;
    bool Failed=false;
    bool HasTangents=false;
    bool Packed=false;
    int PackedRange=0;
    double PositionUnit=0.01;
    double UVUnit=1.0/2048.0;

    // The complete header/section is range checked once before these reads.
    int Digit(int C)
    {
        if (C>=48 && C<=57) return C-48;
        if (C>=97 && C<=102) return C-87;
        Failed=true;
        return 0;
    }
    int ByteValue()
    {
        if (Packed) {
            int B=Text[Offset]-256; ++Offset; PackedRange|=B;
            return B&255;
        }
        int P=Offset; Offset+=2;
        return (Digit(Text[P])<<4) | Digit(Text[P+1]);
    }
    int Word()
    {
        if (Packed) {
            int L=Text[Offset]-256; int H=Text[Offset+1]-256;
            Offset+=2; PackedRange|=(L|H); return (L&255) | ((H&255)<<8);
        }
        int P=Offset; Offset+=4;
        return (Digit(Text[P])<<4) | Digit(Text[P+1]) | (Digit(Text[P+2])<<12) | (Digit(Text[P+3])<<8);
    }
    int SignedByte() { int N=ByteValue(); return N>=128 ? N-256 : N; }
    int SignedWord() { int N=Word(); return N>=32768 ? N-65536 : N; }
    int Count() { int Lo=Word(); int Hi=Word(); if (Hi>=32768) Failed=true; return Lo+Hi*65536; }
}

namespace GothicVRPreparedParts
{
    UMaterialInterface CapMaterial(UProceduralMeshComponent Mesh,int Section)
    {
        auto Matte=Cast<UMaterialInterface>(LoadObject(nullptr,"/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        if (!IsValid(Matte)) return nullptr;
        auto Tint=Mesh.CreateDynamicMaterialInstance(Section,Matte);
        if (!IsValid(Tint)) return nullptr;
        Tint.SetVectorParameterValue(n"Color",FLinearColor(0.13f,0.038f,0.034f,1));
        Tint.SetScalarParameterValue(n"Roughness",0.9f);
        return Tint;
    }

    bool ReadSection(FGothicVRPartReader& R,USkeletalMeshComponent Source,UProceduralMeshComponent Loose,
            UProceduralMeshComponent Stump,int Lod,FName Bone,int& SectionCount,int& CapCount)
    {
        if (R.Offset+(R.Packed ? 9 : 18)>R.Text.Len()) return false;
        int Slot=R.Word(); int Cap=R.ByteValue(); int NumTri=R.Count(); int NumVert=R.Word();
        if (Slot>=Source.GetNumMaterials() || Cap>1 || NumTri<=0 || NumTri>300000 ||
            NumVert<3 || R.Failed || (R.PackedRange & ~255)!=0) return false;
        int Size=(R.HasTangents ? 20 : 16)*NumVert+6*NumTri;
        int End=R.Offset+Size*(R.Packed ? 1 : 2);
        if (End>R.Text.Len()) return false;
        if (!Source.IsMaterialSectionShown(Slot,Lod)) {R.Offset=End; return true;}
        TArray<FVector> P; TArray<FVector> N; TArray<FVector2D> UV;
        TArray<int> Indices; TArray<FVector2D> EmptyUV; TArray<FLinearColor> Colors; TArray<FProcMeshTangent> T;
        P.Reserve(NumVert); N.Reserve(NumVert); UV.Reserve(NumVert);
        Indices.Reserve(NumTri*3); if (R.HasTangents) T.Reserve(NumVert);
        for (int I=0;I<NumVert;++I)
        {
            double X=R.SignedWord()*R.PositionUnit; double Y=R.SignedWord()*R.PositionUnit; double Z=R.SignedWord()*R.PositionUnit;
            P.Add(FVector(X,Y,Z));
            X=R.SignedWord()/127.0; Y=R.SignedWord()/127.0; Z=R.SignedWord()/127.0;
            N.Add(FVector(X,Y,Z));
            double U=R.SignedWord()*R.UVUnit; double V=R.SignedWord()*R.UVUnit; UV.Add(FVector2D(U,V));
        }
        if (R.HasTangents)
        {
            for (int I=0;I<NumVert;++I)
            {
                double X=R.SignedByte()/127.0; double Y=R.SignedByte()/127.0; double Z=R.SignedByte()/127.0;
                FProcMeshTangent Tangent;
                Tangent.TangentX=FVector(X,Y,Z).GetSafeNormal(); Tangent.bFlipTangentY=R.SignedByte()<0;
                T.Add(Tangent);
            }
        }
        for (int I=0;I<NumTri*3;++I)
        {
            int Index=R.Word(); if (Index>=NumVert) return false; Indices.Add(Index);
        }
        if (R.Failed || (R.PackedRange & ~255)!=0 || R.Offset!=End) return false;
        auto Material=Source.GetMaterial(Slot);
        if (!IsValid(Material)) return false;
        bool Flesh=Cap==1 && !Source.GetSkinnedAsset().GetName().ToString().ToLower().Contains("golem");
        if (Flesh) GothicVRCutSurface::MapUV(Source,Bone,P,Indices,UV);
        Loose.CreateMeshSection_LinearColor(SectionCount,P,Indices,N,UV,EmptyUV,EmptyUV,EmptyUV,Colors,T,false,false);
        if (Loose.GetNumSections()!=SectionCount+1) return false;
        if (Cap==1)
        {
            // Elemental bodies expose stone or ice at the joint. The stock
            // surface preserves that material and its lighting on both rims.
            if (Flesh) {
                Material=GothicVRCutSurface::Material(Source,Loose,SectionCount,Bone);
                if (!IsValid(Material)) Material=CapMaterial(Loose,SectionCount);
            }
            if (!IsValid(Material)) return false;
            for (int I=0;I<Indices.Num();I+=3)
            {
                int Temp=Indices[I]; Indices[I]=Indices[I+1]; Indices[I+1]=Temp;
            }
            for (int I=0;I<N.Num();++I) N[I]=-N[I];
            Stump.CreateMeshSection_LinearColor(CapCount,P,Indices,N,UV,EmptyUV,EmptyUV,EmptyUV,Colors,T,false,false);
            if (Stump.GetNumSections()!=CapCount+1) return false;
            Stump.SetMaterial(CapCount,Material); ++CapCount;
        }
        Loose.SetMaterial(SectionCount,Material); ++SectionCount;
        return true;
    }

    bool Supports(AGothicCharacter T)
    {
        return IsValid(T) && IsValid(T.Mesh) && IsValid(T.Mesh.GetSkinnedAsset()) &&
            !T.HasGameplayTag(GameplayTag::AIAgent_Creature_Skeleton) &&
            !T.GetClass().GetPathName().ToLower().Contains("/skeleton/") &&
            !T.Mesh.GetSkinnedAsset().GetPathName().ToLower().Contains("/skeleton/");
    }

    FString AssetPath(USkeletalMeshComponent Source,FName Bone)
    {
        FString Name=Source.GetSkinnedAsset().GetName().ToString();
        if (!Name.ToLower().StartsWith("sk_") || Name.Contains("/") || Name.Contains("..")) return "";
        if ((Name=="SK_Goblin_01" || Name=="SK_Goblin_02" || Name=="SK_Goblin_03") &&
            Source.GetSkinnedAsset().GetPathName().Contains("/Goblin/Prebaked/Green/")) Name="Green_"+Name;
        return FPaths::ProjectContentDir()+"GothicVRPreparedParts/"+Name+"__"+Bone.ToString()+".gpart";
    }

    bool HasPreparedJoint(AGothicCharacter T,FName Bone)
    {
        if (!Supports(T) || Bone==NAME_None || T.Mesh.GetBoneIndex(Bone)<=0 || T.Mesh.IsBoneHiddenByName(Bone)) return false;
        TArray<USkeletalMeshComponent> Models;
        T.GetComponentsByClass(USkeletalMeshComponent,Models);
        bool Found=false;
        for (auto M : Models) {
            if (!IsValid(M) || !M.IsVisible() || M.bHiddenInGame || !IsValid(M.GetSkinnedAsset()) ||
                M.GetBoneIndex(Bone)<=0 || M.IsBoneHiddenByName(Bone)) continue;
            FString Path=AssetPath(M,Bone);
            if (Path.IsEmpty() || !FPaths::FileExists(Path)) return false;
            Found=true;
        }
        return Found;
    }

    bool Build(AGothicCharacter Target,FName Bone,AActor PartActor,TArray<USkeletalMeshComponent>&out Donors)
    {
        Donors.Reset();
        if (!IsValid(Target) || !IsValid(PartActor) || Target.GetWorld()!=PartActor.GetWorld() ||
            !IsValid(PartActor.RootComponent) || !Supports(Target) || !Target.IsDead()) return false;
        TArray<USkeletalMeshComponent> Meshes;
        Target.GetComponentsByClass(USkeletalMeshComponent::StaticClass(),Meshes);
        int VisibleOuterSections=0;
        int VisibleCaps=0;
        for (auto Source : Meshes)
        {
            if (!IsValid(Source) || !Source.IsVisible() || Source.bHiddenInGame || Source.GetBoneIndex(Bone)<=0 ||
                Source.IsBoneHiddenByName(Bone) || !IsValid(Source.GetSkinnedAsset())) continue;
            FString Path=AssetPath(Source,Bone);
            if (Path.IsEmpty()) return false;
            FGothicVRPartReader R;
            if (!FFileHelper::LoadFileToString(R.Text,Path) || R.Text.Len()<14) return false;
            R.Packed=R.Text.StartsWith("GU02") || R.Text.StartsWith("GU03") || R.Text.StartsWith("GU01");
            bool Large=R.Text.StartsWith("GU03") || R.Text.StartsWith("47503033");
            R.HasTangents=Large || R.Text.StartsWith("GU02") || R.Text.StartsWith("47503032");
            if (Large) { R.PositionUnit=0.1; R.UVUnit=1.0/256.0; }
            if (!R.HasTangents && !R.Text.StartsWith("GU01") && !R.Text.StartsWith("47503031")) return false;
            R.Offset=R.Packed ? 4 : 8; int Sections=R.Word(); int Lod=R.ByteValue();
            if (Sections<1 || Sections>512 || Lod>=Source.GetNumLODs()) return false;
            auto Loose=UProceduralMeshComponent::Create(PartActor);
            auto Stump=UProceduralMeshComponent::Create(PartActor);
            if (!IsValid(Loose) || !IsValid(Stump)) return false;
            Loose.SetCollisionEnabled(ECollisionEnabled::NoCollision); Stump.SetCollisionEnabled(ECollisionEnabled::NoCollision);
            Loose.AttachToComponent(PartActor.RootComponent,NAME_None,EAttachmentRule::KeepWorld);
            Stump.AttachToComponent(Source,Source.GetParentBone(Bone),EAttachmentRule::KeepWorld);
            auto Joint=Source.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
            Loose.SetWorldTransform(Joint); Stump.SetWorldTransform(Joint);
            int Added=0; int Caps=0;
            for (int I=0;I<Sections;++I)
                if (!ReadSection(R,Source,Loose,Stump,Lod,Bone,Added,Caps)) return false;
            if (R.Failed || (R.PackedRange & ~255)!=0 || R.Offset!=R.Text.Len()) return false;
            if (Added>0) Donors.Add(Source);
            VisibleOuterSections+=Added-Caps;
            VisibleCaps+=Caps;
        }
        return Donors.Num()>0 && VisibleOuterSections>0 && VisibleCaps>0;
    }
}
