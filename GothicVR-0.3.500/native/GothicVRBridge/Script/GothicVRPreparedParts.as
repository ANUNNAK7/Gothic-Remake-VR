// Build106 .gpart files contain independently baked, closed pieces. No source
// skeletal component is modified until the caller commits its complete cut.
struct FGothicVRPartReader
{
    FString Text;
    int Offset=0;
    bool Failed=false;
    bool HasTangents=false;
    bool Packed=false;
    bool Quick=false;
    TArray<int> Escapes;
    int Field()
    {
        int V=Text[Offset]&65535;++Offset;
        if(V>=0xe000){
            int Key=V-0xe000;
            if(Key>=Escapes.Num()){Failed=true;return 0;}
            return Escapes[Key];
        }
        if(V<256 || V>=0xd800){Failed=true;return 0;}
        return V-20480;
    }
    bool StartQuick()
    {
        int Entries=Text[4]-256;
        Offset=5;
        if(Entries<0 || Entries>7000 || Offset+2*Entries+2>Text.Len())return false;
        for(int I=0;I<Entries;++I){
            int L=Text[Offset]-256;int H=Text[Offset+1]-256;Offset+=2;
            if(L<0 || L>511 || H<0 || H>2047)return false;
            int Z=L+(H<<9);
            Escapes.Add((Z&1)==0 ? (Z>>1) : -1-(Z>>1));
        }
        return true;
    }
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
    { if(Quick)return Field();
        if (Packed) {
            int B=Text[Offset]-256; ++Offset; PackedRange|=B;
            return B&255;
        }
        int P=Offset; Offset+=2;
        return (Digit(Text[P])<<4) | Digit(Text[P+1]);
    }
    int Word()
    { if(Quick)return Field();
        if (Packed) {
            int L=Text[Offset]-256; int H=Text[Offset+1]-256;
            Offset+=2; PackedRange|=(L|H); return (L&255) | ((H&255)<<8);
        }
        int P=Offset; Offset+=4;
        return (Digit(Text[P])<<4) | Digit(Text[P+1]) | (Digit(Text[P+2])<<12) | (Digit(Text[P+3])<<8);
    }
    int SignedByte() { if(Quick)return Field(); int N=ByteValue(); return N>=128 ? N-256 : N; }
    int SignedWord() { if(Quick)return Field(); int N=Word(); return N>=32768 ? N-65536 : N; }
    int Count() { if(Quick)return Field(); int Lo=Word(); int Hi=Word(); if (Hi>=32768) Failed=true; return Lo+Hi*65536; }
}

namespace GothicVRPreparedParts
{
    // Build106 material maps begin
    int OuterSlot(USkeletalMeshComponent Source,int Lod,int Slot)
    {
        FName Model=Source.GetSkinnedAsset().GetName();
        if ((Model==n"SK_Goblin_01" || Model==n"SK_Goblin_02" || Model==n"SK_Goblin_03") &&
            Source.GetSkinnedAsset().GetPathName().Contains("/Goblin/Prebaked/Green/")) return Slot;
        if (Lod==3 && (Model==n"SK_DemonKalom")) {
            if (Slot==4) return 6;
            if (Slot==5) return 7;
            if (Slot==6) return 8;
            if (Slot==7) return 13;
        }
        if (Lod==4 && (Model==n"SK_Fire_Golem" ||
                Model==n"SK_Swampshark" ||
                Model==n"SK_Zombie")) {
            if (Slot==0) return 1;
        }
        if (Lod==4 && (Model==n"SK_Biter" ||
                Model==n"SK_Bloodfly" ||
                Model==n"SK_Bloodhound" ||
                Model==n"SK_DemonLord_01" ||
                Model==n"SK_DemonLord_02" ||
                Model==n"SK_DemonLord_03" ||
                Model==n"SK_DemonLord_04" ||
                Model==n"SK_FireDemon" ||
                Model==n"SK_LesserDemon" ||
                Model==n"SK_MCrawler" ||
                Model==n"SK_MCrawler_Queen" ||
                Model==n"SK_MCrawler_Temple" ||
                Model==n"SK_MCrawler_Warrior" ||
                Model==n"SK_Scavenger_Young" ||
                Model==n"SK_XardasRaven" ||
                Model==n"SK_meatbug")) {
            if (Slot==0) return 2;
        }
        if (Lod==4 && (Model==n"SK_Stone_golem" ||
                Model==n"SK_Swampshark_Prime")) {
            if (Slot==0) return 2;
            if (Slot==1) return 3;
        }
        if (Lod==4 && (Model==n"SK_Goblin_01" ||
                Model==n"SK_Goblin_02" ||
                Model==n"SK_Goblin_03" ||
                Model==n"SK_Lizard" ||
                Model==n"SK_OrcDog" ||
                Model==n"SK_Scavenger_Adult" ||
                Model==n"SK_Scavenger_Med" ||
                Model==n"SK_wolf" ||
                Model==n"SK_wolf_02" ||
                Model==n"SK_wolf_03" ||
                Model==n"SK_wolf_04")) {
            if (Slot==0) return 3;
        }
        if (Lod==4 && (Model==n"SK_Shadow_Beast" ||
                Model==n"SK_Shadow_Beast_Frost" ||
                Model==n"SK_Shadow_Beast_Prime")) {
            if (Slot==0) return 3;
            if (Slot==1) return 2;
        }
        if (Lod==4 && (Model==n"SK_Lurker")) {
            if (Slot==0) return 3;
            if (Slot==1) return 4;
        }
        if (Lod==4 && (Model==n"SK_JuvenileTroll")) {
            if (Slot==0) return 4;
            if (Slot==1) return 5;
            if (Slot==2) return 6;
        }
        if (Lod==4 && (Model==n"SK_DemonKalom_Death")) {
            if (Slot==0) return 4;
            if (Slot==1) return 7;
            if (Slot==2) return 5;
            if (Slot==3) return 6;
        }
        if (Lod==4 && (Model==n"SK_Lizard_Fire" ||
                Model==n"SK_Lizard_Fire_Prime")) {
            if (Slot==0) return 5;
            if (Slot==1) return 4;
        }
        if (Lod==4 && (Model==n"SK_AdultTroll" ||
                Model==n"SK_Harpy" ||
                Model==n"SK_Harpy_Dream")) {
            if (Slot==0) return 5;
            if (Slot==1) return 6;
            if (Slot==2) return 4;
        }
        if (Lod==4 && (Model==n"SK_Sleeper")) {
            if (Slot==0) return 5;
            if (Slot==1) return 7;
            if (Slot==2) return 6;
        }
        if (Lod==4 && (Model==n"SK_AdultTroll_Prime_01")) {
            if (Slot==0) return 7;
            if (Slot==1) return 8;
            if (Slot==2) return 4;
            if (Slot==3) return 9;
            if (Slot==4) return 10;
        }
        if (Lod==4 && (Model==n"SK_Biter_Armored")) {
            if (Slot==11) return 9;
            if (Slot==12) return 10;
        }
        return Slot;
    }
    // Build106 material maps end
    UMaterialInterface CapMaterial(USkeletalMeshComponent Source,UProceduralMeshComponent Mesh,int Section)
    {
        auto Matte=Cast<UMaterialInterface>(LoadObject(nullptr,"/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        if (!IsValid(Matte)) return nullptr;
        auto Tint=Mesh.CreateDynamicMaterialInstance(Section,Matte);
        if (!IsValid(Tint)) return nullptr;
        FLinearColor Color;
        if (!GothicVRBloodPalette::Sample(Cast<AGothicCharacter>(Source.GetOwner()),Color) ||
            GothicVRBloodPalette::Swatch(Color)==0) Color=FLinearColor(0.13f,0.038f,0.034f,1);
        Tint.SetVectorParameterValue(n"Color",Color);
        Tint.SetScalarParameterValue(n"Roughness",0.9f);
        return Tint;
    }

    // Human builds store three consecutive vertices per cap triangle:
    // the centre shared across material seams, then the two real rim points.
    bool MainRing(const FGothicVRPartReader&in Original,int Sections,USkeletalMeshComponent Source,int Lod,FVector&out Centre,FVector&out Axis)
    {
        FGothicVRPartReader R=Original;
        TArray<FVector> Centres;TArray<FVector> Axes;TArray<double> Areas;
        int Stride=R.Quick ? 12 : (R.HasTangents ? 20 : 16);
        int Unit=R.Packed ? 1 : 2;
        for (int S=0;S<Sections;++S) {
            if (R.Offset+(R.Quick ? 4 : 9*Unit)>R.Text.Len()) return false;
            int Slot=R.Word();int Cap=R.ByteValue();int Tri=R.Count();int Vert=R.Word();
            if (R.Failed || Tri<=0 || Tri>300000 || Vert<3) return false;
            int End=R.Offset+(Stride*Vert+(R.Quick ? 3 : 6)*Tri)*Unit;
            if (End>R.Text.Len()) return false;
            if (Cap==1 && Vert==3*Tri && Source.IsMaterialSectionShown(Slot,Lod)) {
                for (int J=0;J<Tri;++J) {
                    FVector C;FVector A;FVector B;
                    for (int K=0;K<3;++K) {
                        double X=R.SignedWord()*R.PositionUnit;
                        double Y=R.SignedWord()*R.PositionUnit;
                        double Z=R.SignedWord()*R.PositionUnit;
                        FVector Point=FVector(X,Y,Z);
                        if(K==0) C=Point;else if(K==1) A=Point;else B=Point;
                        // Tangents are a separate stream after all vertices.
                        R.Offset+=R.Quick ? 5 : 10*Unit;
                    }
                    int Index=-1;
                    for(int M=0;M<Centres.Num();++M){if(Centres[M]==C){Index=M;break;}}
                    if (Index<0) {Index=Centres.Num();Centres.Add(C);Areas.Add(0.0);Axes.Add(FVector::ZeroVector);}
                    auto Normal=(A-C).CrossProduct(B-C);
                    Areas[Index]+=Normal.Size();
                    if (Normal.DotProduct(Axes[Index])<0) Normal=-Normal;
                    Axes[Index]+=Normal;
                }
            }
            R.Offset=End;
        }
        double Best=0;
        for (int I=0;I<Centres.Num();++I) {
            double Score=Areas[I]/(1.0+Centres[I].SizeSquared()*0.02);
            if (Score>Best) {Best=Score;Centre=Centres[I];Axis=Axes[I].GetSafeNormal();}
        }
        return Best>0 && Axis.SizeSquared()>0.9;
    }

    bool ReadSection(FGothicVRPartReader& R,USkeletalMeshComponent Source,UProceduralMeshComponent Loose,
            UProceduralMeshComponent Stump,int Lod,FName Bone,int& SectionCount,int& CapCount,bool Human,
            bool MainDonor,FVector RingCentre,FVector RingAxis,const FVRJawSource&in Jaw,int SourceSection,int CutRegion)
    {
        if (R.Offset+(R.Quick ? 4 : (R.Packed ? 9 : 18))>R.Text.Len()) return false;
        int Slot=R.Word(); int Cap=R.ByteValue(); int NumTri=R.Count(); int NumVert=R.Word();
        if (!Human) Slot=OuterSlot(Source,Lod,Slot);
        if (Slot<0 || Slot>=Source.GetNumMaterials() || Cap<0 || Cap>1 || NumTri<=0 || NumTri>300000 ||
            NumVert<3 || R.Failed || (R.PackedRange & ~255)!=0) return false;
        int Size=R.Quick ? 12*NumVert+3*NumTri : (R.HasTangents ? 20 : 16)*NumVert+6*NumTri;
        int End=R.Offset+Size*(R.Packed ? 1 : 2);
        if (End>R.Text.Len()) return false;
        if (!Source.IsMaterialSectionShown(Slot,Lod)) {R.Offset=End; return true;}
        TArray<FVector> P; TArray<FVector> N; TArray<FVector2D> UV;
        TArray<int> Indices; TArray<FVector2D> EmptyUV; TArray<FLinearColor> Colors; TArray<FProcMeshTangent> T;
        P.Reserve(NumVert); N.Reserve(NumVert); UV.Reserve(NumVert);
        Indices.Reserve(NumTri*3); if (R.HasTangents) T.Reserve(NumVert);
        if(R.Quick && R.Escapes.IsEmpty()) {
            // Fixed-width fields with a verified section length. FString indexing
            // in Build106 sign-extends values above 0x7fff on Windows.
            int At=R.Offset;
            for(int I=0;I<NumVert;++I) {
                double X=((R.Text[At]&65535)-20480)*R.PositionUnit;
                double Y=((R.Text[At+1]&65535)-20480)*R.PositionUnit;
                double Z=((R.Text[At+2]&65535)-20480)*R.PositionUnit;
                P.Add(FVector(X,Y,Z));
                int NX=(R.Text[At+3]&65535)-20480;
                int NY=(R.Text[At+4]&65535)-20480;
                int NZ=(R.Text[At+5]&65535)-20480;
                if(Math::Abs(NX)>127 || Math::Abs(NY)>127 || Math::Abs(NZ)>127)return false;
                N.Add(FVector(NX,NY,NZ)/127.0);
                UV.Add(FVector2D(((R.Text[At+6]&65535)-20480)*R.UVUnit,((R.Text[At+7]&65535)-20480)*R.UVUnit));
                At+=8;
            }
            for(int I=0;I<NumVert;++I) {
                FProcMeshTangent Tangent;
                int X=(R.Text[At]&65535)-20480;
                int Y=(R.Text[At+1]&65535)-20480;
                int Z=(R.Text[At+2]&65535)-20480;
                Tangent.TangentX=FVector(X,Y,Z).GetSafeNormal();
                Tangent.bFlipTangentY=((R.Text[At+3]&65535)-20480)<0;
                T.Add(Tangent);At+=4;
            }
            for(int I=0;I<NumTri*3;++I) {
                int Index=(R.Text[At]&65535)-20480;++At;
                if(Index<0 || Index>=NumVert)return false;
                Indices.Add(Index);
            }
            R.Offset=At;
        } else {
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
            int Index=R.Word(); if (Index<0 || Index>=NumVert) return false; Indices.Add(Index);
        }
        }
        if (R.Failed || (R.PackedRange & ~255)!=0 || R.Offset!=End) return false;
        auto Material=Source.GetMaterial(Slot);
        if (!IsValid(Material)) return false;
        bool Flesh=Cap==1 && !Source.GetSkinnedAsset().GetName().ToString().ToLower().Contains("golem");

        if (Flesh && Human) {
            GothicVRCutSurface::HumanUV(Source,Bone,P,Indices,UV,MainDonor,RingCentre,RingAxis,CutRegion);
            GothicVRCutSurface::FitHumanRims(P,Indices);
        }
        else if (Flesh) GothicVRCutSurface::MapUV(Source,Bone,P,Indices,UV,CutRegion);
        Loose.CreateMeshSection_LinearColor(SectionCount,P,Indices,N,UV,EmptyUV,EmptyUV,EmptyUV,Colors,T,false,false);
        if (Loose.GetNumSections()!=SectionCount+1) return false;
        if (Cap==1)
        {
            // Elemental bodies expose stone or ice at the joint. The stock
            // surface preserves that material and its lighting on both rims.
            if (Flesh) {
                Material=GothicVRCutSurface::Material(Source,Loose,SectionCount,Bone);
                if (!IsValid(Material)) Material=CapMaterial(Source,Loose,SectionCount);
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
        Loose.SetMaterial(SectionCount,Material);
        if (Cap==0 && SourceSection<Jaw.Offsets.Num() && Jaw.Counts[SourceSection]==NumVert) {
            auto Part=Cast<AGothicVRSeveredPart>(Loose.GetOwner());
            if (IsValid(Part)) Part.AddJawSurface(Loose,SectionCount,Jaw,SourceSection,P,N,UV,T);
        }
        ++SectionCount;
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

    int CollarIndex(FName Bone)
    {
        FString Name=Bone.ToString().ToLower();
        int Side=Name.EndsWith("_r") ? 6 : 0;
        if (Name=="upperarm_l" || Name=="upperarm_r") return Side;
        if (Name=="lowerarm_l" || Name=="lowerarm_r") return Side+1;
        if (Name=="hand_l" || Name=="hand_r") return Side+2;
        if (Name=="thigh_l" || Name=="thigh_r") return Side+3;
        if (Name=="calf_l" || Name=="calf_r") return Side+4;
        if (Name=="foot_l" || Name=="foot_r") return Side+5;
        return -1;
    }

    bool RetainedSkin(USkeletalMeshComponent Source,FName Bone,AActor Owner,int Which)
    {
        FGothicVRPartReader Reader;
        FString File=FPaths::ProjectContentDir()+"GothicVRPreparedParts/Collars/"+
            Source.GetSkinnedAsset().GetName().ToString()+".gcollar";
        if (!FFileHelper::LoadFileToString(Reader.Text,File) || Reader.Text.Len()<54 || !Reader.Text.StartsWith("GC01")) return false;
        Reader.Packed=true; Reader.Offset=4+4*Which;
        int Begin=Reader.Count()+4;
        int End=Which<11 ? Reader.Count()+4 : Reader.Text.Len();
        if (Begin<52 || End>Reader.Text.Len() || Begin+2>End || Reader.Failed) return false;
        Reader.Offset=Begin;int Sections=Reader.Word();
        if (Sections==0) return Reader.Offset==End && Reader.PackedRange<=255;
        if (Sections>512) return false;
        auto Collar=UProceduralMeshComponent::Create(Owner);
        if (!IsValid(Collar)) return false;
        FName ParentBone=Source.GetParentBone(Bone);
        auto Parent=Source.GetSocketTransform(ParentBone,ERelativeTransformSpace::RTS_World);
        auto Joint=Source.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        Collar.SetCollisionEnabled(ECollisionEnabled::NoCollision);
        auto Piece=Cast<AGothicVRSeveredPart>(Owner);
        if (!IsValid(Piece)) return false;
        Piece.RetainedSections.Add(Collar);
        Collar.AttachToComponent(Source,ParentBone,EAttachmentRule::KeepWorld);
        if (Collar.GetAttachParent()!=Source) return false;
        Collar.SetWorldTransform(Parent);
        for (int S=0;S<Sections;++S) {
            if (Reader.Offset+8>End) return false;
            int Slot=Reader.Word();int Vertices=Reader.Word();int Faces=Reader.Count();
            if (Slot>=Source.GetNumMaterials() || Vertices<3 || Faces<1 || Faces>120000) return false;
            int Next=Reader.Offset+24*Vertices+6*Faces;
            if (Next>End) return false;
            if (!Source.IsMaterialSectionShown(Slot,4)) {Reader.Offset=Next;continue;}
            auto Mat=Source.GetMaterial(Slot);if (!IsValid(Mat)) return false;
            TArray<FVector> P;TArray<FVector> N;TArray<FVector2D> UV;
            TArray<FProcMeshTangent> T;TArray<int> Indices;
            TArray<FVector2D> EmptyUV;TArray<FLinearColor> Colors;
            for (int K=0;K<Vertices;++K) {
                double X=Reader.SignedWord()*0.01;double Y=Reader.SignedWord()*0.01;double Z=Reader.SignedWord()*0.01;
                auto Seam=Parent.InverseTransformPosition(Joint.TransformPosition(FVector(X,Y,Z)));
                X=Reader.SignedWord()*0.01;Y=Reader.SignedWord()*0.01;Z=Reader.SignedWord()*0.01;
                FVector Proximal=FVector(X,Y,Z);
                double U=Reader.SignedWord()/2048.0;double V=Reader.SignedWord()/2048.0;UV.Add(FVector2D(U,V));
                X=Reader.SignedByte()/127.0;Y=Reader.SignedByte()/127.0;Z=Reader.SignedByte()/127.0;
                N.Add(Parent.InverseTransformVectorNoScale(Joint.TransformVectorNoScale(FVector(X,Y,Z))).GetSafeNormal());
                X=Reader.SignedByte()/127.0;Y=Reader.SignedByte()/127.0;Z=Reader.SignedByte()/127.0;
                FProcMeshTangent Tan;
                Tan.TangentX=Parent.InverseTransformVectorNoScale(Joint.TransformVectorNoScale(FVector(X,Y,Z))).GetSafeNormal();
                Tan.bFlipTangentY=Reader.SignedByte()<0;T.Add(Tan);
                double Blend=Reader.ByteValue()/255.0;
                P.Add(Proximal+(Seam-Proximal)*Blend);
            }
            for (int I=0;I<Faces*3;++I) {
                int Vertex=Reader.Word();if (Vertex>=Vertices)return false;Indices.Add(Vertex);
            }
            if (Reader.Offset!=Next || Reader.Failed || Reader.PackedRange>255) return false;
            int Section=Collar.GetNumSections();
            Collar.CreateMeshSection_LinearColor(Section,P,Indices,N,UV,EmptyUV,EmptyUV,EmptyUV,Colors,T,false,false);
            if (Collar.GetNumSections()!=Section+1) return false;
            Collar.SetMaterial(Section,Mat);
        }
        return Reader.Offset==End;
    }

    // The distant human LOD bakes eyes and lips onto one closed surface.
    // These optional builds restore that character's own closer material slots.
    // Keep the pivot, axis and lever already read from the matching .gjaw.
    bool LoadFaceDetail(USkeletalMeshComponent Source,FGothicVRPartReader& R,FVRJawSource& Jaw,int& Sections,int& Lod)
    {
        if (Lod!=4 || Jaw.StockMorph || Jaw.Offsets.Num()!=Sections) return false;
        FString Path=FPaths::ProjectContentDir()+"GothicVRPreparedParts/Faces/"+Source.GetSkinnedAsset().GetName().ToString()+".gface";
        FString Payload;
        if (!FFileHelper::LoadFileToString(Payload,Path) || Payload.Len()<20 || !Payload.StartsWith("GF01")) return false;
        int Size=Payload[4]-256;
        if (Size<4 || Size>32000 || Size+12>Payload.Len()) return false;
        FGothicVRPartReader Weights;
        Weights.Text=Payload.Mid(5,Size);
        Weights.Packed=true;
        if (Weights.Word()!=Sections) return false;
        int Count=Weights.Word();
        FGothicVRPartReader Higher;
        Higher.Text=Payload.Mid(5+Size);
        Higher.Packed=true;Higher.Quick=true;Higher.HasTangents=true;
        if (!Higher.Text.StartsWith("GV02") || !Higher.StartQuick() || Higher.Word()!=Count || Count<3 || Count>512) return false;
        int Level=Higher.ByteValue();
        if (Level<2 || Level>=Lod || Higher.Failed) return false;
        TArray<int> Starts,Lengths;
        for (int I=0;I<Count;++I) {
            if (Weights.Offset+2>Size) return false;
            int N=Weights.Word();
            Starts.Add(Weights.Offset);Lengths.Add(N);Weights.Offset+=N;
            if (Weights.Offset>Size) return false;
        }
        if (Weights.Offset!=Size || (Weights.PackedRange & ~255)!=0) return false;
        Jaw.Reader=Weights;Jaw.Offsets=Starts;Jaw.Counts=Lengths;
        R=Higher;Sections=Count;Lod=Level;
        return true;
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
            R.Quick=R.Text.StartsWith("GV02") || R.Text.StartsWith("GV03");
            R.Packed=R.Quick || R.Text.StartsWith("GU02") || R.Text.StartsWith("GU03") || R.Text.StartsWith("GU01");
            bool Large=R.Text.StartsWith("GV03") || R.Text.StartsWith("GU03") || R.Text.StartsWith("47503033");
            R.HasTangents=R.Quick || Large || R.Text.StartsWith("GU02") || R.Text.StartsWith("47503032");
            if (Large) { R.PositionUnit=0.1; R.UVUnit=1.0/256.0; }
            if (!R.HasTangents && !R.Text.StartsWith("GU01") && !R.Text.StartsWith("47503031")) return false;
            R.Offset=R.Packed ? 4 : 8; if(R.Quick && !R.StartQuick())return false; int Sections=R.Word(); int Lod=R.ByteValue();
            if (Sections<1 || Sections>512 || Lod<0 || Lod>=Source.GetNumLODs()) return false;
            auto Loose=UProceduralMeshComponent::Create(PartActor);
            auto Stump=UProceduralMeshComponent::Create(PartActor);
            if (!IsValid(Loose) || !IsValid(Stump)) return false;
            Loose.SetCollisionEnabled(ECollisionEnabled::NoCollision); Stump.SetCollisionEnabled(ECollisionEnabled::NoCollision);
            Loose.AttachToComponent(PartActor.RootComponent,NAME_None,EAttachmentRule::KeepWorld);
            Stump.AttachToComponent(Source,Source.GetParentBone(Bone),EAttachmentRule::KeepWorld);
            auto Joint=Source.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
            Loose.SetWorldTransform(Joint); Stump.SetWorldTransform(Joint);
            int Added=0; int Caps=0;
            int CutRegion=GothicVRCutSurface::Region(Source,Bone);
            bool Human=Target.IsHuman();
            FVRJawSource Jaw;
            if (Bone==n"head" || Bone==n"neck_01" || Bone==n"neck") Jaw.Load(Path,Sections);
            if (Human && Source==Target.Mesh && Bone==n"head" && Lod==4)
                LoadFaceDetail(Source,R,Jaw,Sections,Lod);
            FVector RingCentre;FVector RingAxis;
            bool MainDonor=Human && Source==Target.Mesh && MainRing(R,Sections,Source,Lod,RingCentre,RingAxis);
            for (int I=0;I<Sections;++I)
                if (!ReadSection(R,Source,Loose,Stump,Lod,Bone,Added,Caps,Human,MainDonor,RingCentre,RingAxis,Jaw,I,CutRegion)) return false;
            if (R.Failed || (R.PackedRange & ~255)!=0 || R.Offset!=R.Text.Len()) return false;
            if (Added>0) {
                if (Added<=Caps || Caps==0) return false;
                int Which=CollarIndex(Bone);
                if (Target.IsHuman() && Which>=0 && !RetainedSkin(Source,Bone,PartActor,Which)) return false;
                Donors.Add(Source);
            }
            VisibleOuterSections+=Added-Caps;
            VisibleCaps+=Caps;
        }
        return Donors.Num()>0 && VisibleOuterSections>0 && VisibleCaps>0;
    }
}
