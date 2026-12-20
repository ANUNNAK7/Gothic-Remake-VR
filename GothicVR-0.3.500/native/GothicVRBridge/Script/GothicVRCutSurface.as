// One lit atlas per game world. Both sides of the joint use the same UVs.
class UGothicVRCutLibrary : UScriptWorldSubsystem
{
    UPROPERTY() UMaterialInterface FloorBlood;
    UPROPERTY() TArray<UDecalComponent> FloorMarks;
    UPROPERTY() UTexture2D Albedo;
    UPROPERTY() TArray<UTexture2D> Pigments;
    UPROPERTY() UTexture2D Packed;
    UPROPERTY() UTexture2D Detail;
    UPROPERTY() UMaterialInterface Parent;
    UFUNCTION(BlueprintOverride) void OnWorldBeginPlay()
    {
        if (GetWorld().Name==n"MenuMap") return;
        FString Dir=FPaths::ProjectContentDir()+"GothicVRPreparedParts/";
        Albedo=Rendering::ImportFileAsTexture2D(Dir+"JointColor.png");
        Pigments.Add(Albedo);
        for (int I=1;I<=6;++I)
            Pigments.Add(Rendering::ImportFileAsTexture2D(Dir+f"JointPigment{I}.png"));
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
        if (Model.Contains("/bloodfly/")) return 14;
        if (Model.Contains("/mcrawler") || Model.Contains("/minecrawler") || Model.Contains("/meatbug/") ||
            Model.Contains("/thesleeper/")) return 3;
        if (Joint=="head") {
            if (Model.Contains("/swampshark/")) return 15;
            auto Character=Cast<AGothicCharacter>(Source.GetOwner());
            if (IsValid(Character) && Character.IsHuman()) return 2;
            if (Source.GetBoneIndex(n"f_legup_l")>=0 || Model.Contains("/scavenger/") ||
                Model.Contains("/snapper/") || Model.Contains("/razor/") || Model.Contains("/biter/") ||
                Model.Contains("/pidgeon/") || Model.Contains("/xardas_raven/")) return 9;
            return 8;
        }
        if (Joint.StartsWith("neck")) {
            if (Model.Contains("/swampshark/")) return 15;
            if (Source.GetBoneIndex(n"f_legup_l")>=0) return 13;
            return 2;
        }
        if (Joint.StartsWith("tail")) return 7;
        if (Joint.StartsWith("shoulderwing") || Joint.StartsWith("shoulder_")) return 0;
        if (Joint.StartsWith("elbowwing") || Joint.StartsWith("elbow_")) return 1;
        if (Joint.Contains("wing") || Joint.StartsWith("wrist")) return 11;
        if (Joint.Contains("foot")) return 12;
        if (Joint.StartsWith("hand")) return 6;
        if (Joint.StartsWith("thigh") || Joint.StartsWith("b_legup")) return 4;
        if (Joint.StartsWith("calf") || Joint.StartsWith("b_legdown")) return 5;
        if (Joint.StartsWith("lowerarm") || Joint.StartsWith("f_legdown")) return 1;
        return 0;
    }

    double Turn(FVector A,FVector B,FVector C,FVector Axis)
    {return (B-A).CrossProduct(C-A).DotProduct(Axis);}

    // Replace a folded fan only when its directed boundary closes in this
    // material. An ear may not cross any of the original rim vertices.
    bool TriangulateRim(const TArray<FVector>&in P,const TArray<int>&in Faces,FVector Axis,TArray<int>&out Result)
    {
        int Count=Faces.Num();
        if (Count<4 || Count>128 || Axis.SizeSquared()<0.9) return false;
        TArray<int> Polygon;TArray<int> Used;
        int Current=Faces[0];double Area=0;
        for (int I=0;I<Count;++I) {
            if (Used.Contains(Current)) return false;
            Used.Add(Current);Polygon.Add(Current+1);
            FVector A=P[Current+1];FVector B=P[Current+2];
            Area+=(A-P[Current]).CrossProduct(B-P[Current]).DotProduct(Axis);
            int Next=-1;
            for (int J=0;J<Count;++J){
                if(P[Faces[J]+1]==B){if(Next>=0)return false;Next=Faces[J];}
            }
            if(Next<0)return false;
            Current=Next;
        }
        if(Current!=Faces[0] || Math::Abs(Area)<0.02)return false;
        FVector Plane=Area<0 ? -Axis : Axis;
        bool Folded=false;
        for(int I=0;I<Count;++I){
            int F=Faces[I];
            if(Turn(P[F],P[F+1],P[F+2],Plane)<-0.01){Folded=true;break;}
        }
        if(!Folded)return false;
        while(Polygon.Num()>3){
            int N=Polygon.Num();int Ear=-1;
            for(int I=0;I<N;++I){
                int A=Polygon[(I+N-1)%N];int B=Polygon[I];int C=Polygon[(I+1)%N];
                if(Turn(P[A],P[B],P[C],Plane)<=0.00001)continue;
                bool Clear=true;
                for(int K=0;K<N;++K){
                    int V=Polygon[K];if(V==A || V==B || V==C)continue;
                    if(Turn(P[A],P[B],P[V],Plane)>=0 && Turn(P[B],P[C],P[V],Plane)>=0 &&
                       Turn(P[C],P[A],P[V],Plane)>=0){Clear=false;break;}
                }
                if(Clear){Result.Add(A);Result.Add(B);Result.Add(C);Ear=I;break;}
            }
            if(Ear<0){Result.Empty();return false;}
            Polygon.RemoveAt(Ear);
        }
        Result.Add(Polygon[0]);Result.Add(Polygon[1]);Result.Add(Polygon[2]);return true;
    }

    void FitHumanRims(const TArray<FVector>&in P,TArray<int>& Indices)
    {
        if(Indices.Num()!=P.Num())return;
        for(int I=0;I<Indices.Num();++I){if(Indices[I]!=I)return;}
        TArray<FVector> Centres;TArray<int> Fitted;
        for (int I=0;I<Indices.Num();I+=3){
            int Base=Indices[I];FVector Centre=P[Base];
            if(Centres.Contains(Centre))continue;
            Centres.Add(Centre);TArray<int> Faces;FVector Axis;
            for(int J=I;J<Indices.Num();J+=3){
                int F=Indices[J];if(P[F]!=Centre)continue;
                Faces.Add(F);
                Axis+=(P[F+1]-Centre).CrossProduct(P[F+2]-Centre);
            }
            auto Unit=Axis.GetSafeNormal();bool Folded=false;
            for(int J=0;J<Faces.Num();++J){
                int Face=Faces[J];
                if(Turn(P[Face],P[Face+1],P[Face+2],Unit)<-0.01){Folded=true;break;}
            }
            TArray<int> Patch;
            if(Folded && TriangulateRim(P,Faces,Unit,Patch)){
                for(int J=0;J<Patch.Num();++J)Fitted.Add(Patch[J]);
            } else {
                for(int J=0;J<Faces.Num();++J){
                    int Face=Faces[J];Fitted.Add(Face);Fitted.Add(Face+1);Fitted.Add(Face+2);
                }
            }
        }
        Indices.Reset();
        for(int I=0;I<Fitted.Num();++I)Indices.Add(Fitted[I]);
    }

    void HumanUV(USkeletalMeshComponent Source,FName Bone,const TArray<FVector>&in P,
                const TArray<int>&in Indices,TArray<FVector2D>& UV,bool MainDonor,FVector Centre,FVector Axis,int RegionIndex)
    {
        int Tile=RegionIndex;
        FVector Guide=Math::Abs(Axis.Z)<0.85 ? FVector(0,0,1) : FVector(0,1,0);
        FVector U=Guide.CrossProduct(Axis).GetSafeNormal();
        FVector V=Axis.CrossProduct(U);
        FVector BodyGuide;
        if(Tile==1 || Tile==6){
            bool Left=Bone.ToString().ToLower().EndsWith("_l");
            FName Thumb=Left ? n"thumb_01_l" : n"thumb_01_r";
            FName Little=Left ? n"pinky_01_l" : n"pinky_01_r";
            if(Source.GetBoneIndex(Thumb)>=0 && Source.GetBoneIndex(Little)>=0)
                BodyGuide=Source.GetSocketLocation(Thumb)-Source.GetSocketLocation(Little);
        }else if(Tile==5 || Tile==2 || Tile==4 || Tile==12){
            BodyGuide=Tile==2 ? Source.GetOwner().GetActorForwardVector() : Source.GetOwner().GetActorRightVector();
            if(Tile!=2 && Bone.ToString().ToLower().EndsWith("_l"))BodyGuide=-BodyGuide;
        }
        auto Frame=Source.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        FVector Local=Frame.InverseTransformVectorNoScale(BodyGuide);
        FVector Flat=Local-Axis*Local.DotProduct(Axis);
        if(Flat.Size()>0.05){
            if(Tile==2){V=Flat.GetSafeNormal();U=V.CrossProduct(Axis);}
            else{U=Flat.GetSafeNormal();V=Axis.CrossProduct(U);}
        }
        // Joint-local centimetres keep the bone the same size under a bulky
        // coat. Geometry and UVs are identical on the two exposed surfaces.
        double Radius=6.0;
        if (Tile==2) Radius=5.0;
        if (Tile==4 || Tile==5) Radius=8.0;
        if (Tile==6) Tile=1;
        for (int I=0;I<Indices.Num();I+=3) {
            FVector Fan=P[Indices[I]];
            bool Primary=MainDonor && Fan.Distance(Centre)<0.02;
            int Cell=Primary ? Tile : 10;
            double CX=(double(Cell%4)+0.5)*0.25;
            double CY=0.125;
            if (Cell>=12) CY=0.875;else if (Cell>=8) CY=0.625;else if (Cell>=4) CY=0.375;
            for (int K=0;K<3;++K) {
                int J=Indices[I+K];FVector D=P[J]-Centre;
                double X=Math::Clamp(D.DotProduct(U)/Radius,-1.0,1.0);
                double Y=Math::Clamp(D.DotProduct(V)/Radius,-1.0,1.0);
                UV[J]=FVector2D(CX+0.122*X,CY+0.122*Y);
            }
        }
    }

    void MapUV(USkeletalMeshComponent Source,FName Bone,const TArray<FVector>&in P,
               const TArray<int>&in Indices,TArray<FVector2D>& UV,int RegionIndex)
    {
        int Tile=RegionIndex;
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
        // A neck cut faces toward the muzzle; for the forearm the thumb side
        // orients the paired bones. Use the actual posed donor as a reference.
        auto Frame=Source.GetSocketTransform(Bone,ERelativeTransformSpace::RTS_World);
        FVector WorldGuide;
        bool Throat=Tile==2 || Tile==8 || Tile==9 || Tile==13 || Tile==15;
        if (Throat) {
            WorldGuide=Source.GetOwner().GetActorForwardVector();
            if (Source.GetBoneIndex(n"jaw")>=0 && Source.GetBoneIndex(n"head")>=0)
                WorldGuide=Source.GetSocketLocation(n"jaw")-Source.GetSocketLocation(n"head");
        } else if (Tile==1 || Tile==6) {
            bool Left=Bone.ToString().ToLower().EndsWith("_l");
            FName Thumb=Left ? n"thumb_01_l" : n"thumb_01_r";
            FName Little=Left ? n"pinky_01_l" : n"pinky_01_r";
            if (Source.GetBoneIndex(Thumb)>=0 && Source.GetBoneIndex(Little)>=0)
                WorldGuide=Source.GetSocketLocation(Thumb)-Source.GetSocketLocation(Little);
        } else if (Tile==5 || Tile==12) {
            WorldGuide=Source.GetOwner().GetActorRightVector();
            if (Bone.ToString().ToLower().EndsWith("_l")) WorldGuide=-WorldGuide;
        }
        auto Direction=Frame.InverseTransformVectorNoScale(WorldGuide);
        FVector Projected=Direction-Axis*Direction.DotProduct(Axis);
        if (Projected.Size()>0.05) {
            if (Throat) {V=Projected.GetSafeNormal();U=V.CrossProduct(Axis);}
            else {U=Projected.GetSafeNormal();V=Axis.CrossProduct(U);}
        }
        // Project the whole section once about the joint. Each disconnected
        // fan formerly received its own copy of an entire bone and neck lumen.
        double SectionRadius=0.0;
        double Nearest=100000;
        for (int I=0;I<P.Num();++I) {
            FVector Point=P[I];
            double X=Point.DotProduct(U);
            double Y=Point.DotProduct(V);
            double Distance=Math::Sqrt(X*X+Y*Y);
            if (Distance>SectionRadius) SectionRadius=Distance; if (Distance<Nearest) Nearest=Distance;
        }
        if (SectionRadius<=0.01) return;
        // A section wholly off the joint repeatedly drew bones on cuffs/hair.
        // Verify containment in the actual triangles, regardless of winding.
        bool CrossesJoint=false;
        for (int I=0;I<Indices.Num();I+=3) {
            FVector A=P[Indices[I]];FVector B=P[Indices[I+1]];FVector C=P[Indices[I+2]];
            double AB=A.CrossProduct(B).DotProduct(Axis);
            double BC=B.CrossProduct(C).DotProduct(Axis);
            double CA=C.CrossProduct(A).DotProduct(Axis);
            if ((AB>=0 && BC>=0 && CA>=0) || (AB<=0 && BC<=0 && CA<=0)) {CrossesJoint=true;break;}
        }
        if (!CrossesJoint && Nearest>0.42*SectionRadius && Tile!=3 && Tile!=14) Tile=10;
        double CenterU=(double(Tile%4)+0.5)*0.25;
        double CenterV=0.125;
        if (Tile>=12) CenterV=0.875;
        else if (Tile>=8) CenterV=0.625;
        else if (Tile>=4) CenterV=0.375;
        for (int I=0;I<P.Num();++I) {
            FVector Point=P[I];
            UV[I]=FVector2D(CenterU+0.123*Point.DotProduct(U)/SectionRadius,CenterV+0.123*Point.DotProduct(V)/SectionRadius);
        }
    }

    UMaterialInterface Material(USkeletalMeshComponent Source,UProceduralMeshComponent Loose,int Slot,FName Bone)
    {
        auto Lib=UGothicVRCutLibrary::Get();
        if (!IsValid(Lib) || !IsValid(Lib.Albedo) || !IsValid(Lib.Packed) || !IsValid(Lib.Parent)) return nullptr;
        FLinearColor Color;
        int Index=0;
        if (GothicVRBloodPalette::Sample(Cast<AGothicCharacter>(Source.GetOwner()),Color))
            Index=GothicVRBloodPalette::Swatch(Color);
        if (Index>=Lib.Pigments.Num() || !IsValid(Lib.Pigments[Index])) return nullptr;
        auto M=Loose.CreateDynamicMaterialInstance(Slot,Lib.Parent);
        if (!IsValid(M)) return nullptr;
        M.SetTextureParameterValue(n"Diffuse",Lib.Pigments[Index]);
        M.SetTextureParameterValue(n"ORM",Lib.Packed);
        M.SetTextureParameterValue(n"Normal",Lib.Detail);
        return M;
    }
}
