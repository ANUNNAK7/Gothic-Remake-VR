// One lit atlas per game world. Both sides of the joint use the same UVs.
class UGothicVRCutLibrary : UScriptWorldSubsystem
{
    UPROPERTY() UTexture2D Albedo;
    UPROPERTY() UTexture2D Packed;
    UPROPERTY() UTexture2D Detail;
    UPROPERTY() UMaterialInterface Parent;
    UFUNCTION(BlueprintOverride) void OnWorldBeginPlay()
    {
        if (GetWorld().Name==n"MenuMap") return;
        FString Dir=FPaths::ProjectContentDir()+"GothicVRPreparedParts/";
        Albedo=Rendering::ImportFileAsTexture2D(Dir+"JointColor.png");
        Packed=Rendering::ImportFileAsTexture2D(Dir+"JointORM.png");
        Detail=Cast<UTexture2D>(LoadObject(nullptr,"/Engine/EngineMaterials/DefaultNormal.DefaultNormal"));
        Parent=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Props/Materials/M_PropsMat.M_PropsMat"));
    }
}

namespace GothicVRCutSurface
{
    int Region(USkeletalMeshComponent Source,FName Bone)
    {
        FString Model=Source.GetSkinnedAsset().GetPathName().ToLower();
        FString Joint=Bone.ToString().ToLower();
        if (Model.Contains("/mcrawler") || Model.Contains("/bloodfly/") || Model.Contains("/meatbug/") ||
            Model.Contains("/thesleeper/")) return 3;
        if (Joint.Contains("wing") || Joint.StartsWith("tail") || Joint.StartsWith("neck") || Joint=="head") return 2;
        if (Joint.StartsWith("lowerarm") || Joint.StartsWith("calf") || Joint.Contains("legdown")) return 1;
        return 0;
    }

    void MapUV(USkeletalMeshComponent Source,FName Bone,const TArray<FVector>&in P,
               const TArray<int>&in Indices,TArray<FVector2D>& UV)
    {
        // The baker writes an individual fan for each closed outline. Work in
        // joint space so that rotating the character cannot move the pattern.
        FVector Axis;
        for (int I=0;I<Indices.Num();I+=3) {
            FVector A=P[Indices[I+1]]-P[Indices[I]];
            FVector B=P[Indices[I+2]]-P[Indices[I]];
            auto Cross=A.CrossProduct(B);
            if (Cross.DotProduct(Axis)<0) Cross=-Cross;
            Axis+=Cross;
        }
        Axis=Axis.GetSafeNormal();
        FVector Guide=Math::Abs(Axis.Z)<0.85 ? FVector(0,0,1) : FVector(0,1,0);
        FVector U=Guide.CrossProduct(Axis).GetSafeNormal();
        FVector V=Axis.CrossProduct(U);
        int Tile=Region(Source,Bone);
        double CenterU=(Tile==1 || Tile==3) ? 0.75 : 0.25;
        double CenterV=Tile>=2 ? 0.75 : 0.25;
        FVector2D Center=FVector2D(CenterU,CenterV);
        for (int I=0;I<Indices.Num();I+=3) {
            int C=Indices[I]; UV[C]=Center;
            for (int J=1;J<=2;++J) {
                int K=Indices[I+J];
                FVector D=P[K]-P[C];
                double X=D.DotProduct(U),Y=D.DotProduct(V);
                double Radius=Math::Max(0.00001,Math::Sqrt(X*X+Y*Y));
                UV[K]=FVector2D(Center.X+0.247*X/Radius,Center.Y+0.247*Y/Radius);
            }
        }
    }

    UMaterialInterface Material(USkeletalMeshComponent Source,UProceduralMeshComponent Loose,int Slot,FName Bone)
    {
        auto Lib=UGothicVRCutLibrary::Get();
        if (!IsValid(Lib) || !IsValid(Lib.Albedo) || !IsValid(Lib.Packed) || !IsValid(Lib.Parent)) return nullptr;
        auto M=Loose.CreateDynamicMaterialInstance(Slot,Lib.Parent);
        if (!IsValid(M)) return nullptr;
        M.SetTextureParameterValue(n"Diffuse",Lib.Albedo);
        M.SetTextureParameterValue(n"ORM",Lib.Packed);
        M.SetTextureParameterValue(n"Normal",Lib.Detail);
        return M;
    }
}
