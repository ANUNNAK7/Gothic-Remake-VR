// Only the top sheet moves. The binding stays in the left hand and a fixed
// paper surface shows underneath the shrinking half of the spread.
struct FVRBookLeaf
{
    TArray<FVector> Rest,Normals,Bent,BentNormals;
    TArray<FVector2D> UV;
    int LastStep=0;
    void Capture(UProceduralMeshComponent Mesh,const TArray<FVector>&in Points,const TArray<FVector>&in Directions,const TArray<FVector2D>&in Texcoords,const TArray<int>&in Indices)
    {
        Rest=Points;Normals=Directions;UV=Texcoords;UV.SetNum(Rest.Num());
        Bent=Rest;BentNormals=Normals;LastStep=0;
        TArray<FVector> Under=Rest;
        TArray<FVector2D> Margins=UV,Empty;
        for(int I=0;I<Under.Num();I++){
            Under[I].Z-=.04;
            // Each half shows the unprinted page island in the stock book atlas.
            double FromSpine=Math::Abs(UV[I].X-.5)*2;
            Margins[I]=FVector2D((266+237*FromSpine)/1024,(640+370*UV[I].Y)/1024);
        }
        TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
        Mesh.CreateMeshSection_LinearColor(2,Under,Indices,Normals,Margins,Empty,Empty,Empty,Colors,Tangents,false,false);
        Mesh.SetMeshSectionVisible(2,false);
    }
    void Bend(UProceduralMeshComponent Mesh,float Amount)
    {
        int Step=Math::RoundToInt(Math::Clamp(Amount,-1.0f,1.0f)*48.0f);
        if(Step==LastStep || Rest.Num()==0)return;
        LastStep=Step;
        double Pull=Math::Abs(float(Step)/48.0f);
        double Side=Step<0 ? -1.0 : 1.0;
        for(int I=0;I<Rest.Num();I++){
            auto P=Rest[I];auto N=Normals[I];
            double F=Math::Clamp((P.X+.15)*Side/13.35,0.0,1.0);
            if(Step!=0 && F>0){
                double Ease=F*F*(3-2*F),Rate=6*F*(1-F);
                double Wave=Math::Sin(PI*F);
                P.X-=Side*8*Pull*Ease;
                P.Z+=Pull*(4.8*Wave*Wave+.8*Ease);
                double DX=1-8*Pull*Rate/13.35;
                double DZ=Side*Pull*(4.8*PI*Math::Sin(2*PI*F)+.8*Rate)/13.35;
                N=FVector(N.X-DZ*N.Z,0,N.Z*DX).GetSafeNormal();
            }
            Bent[I]=P;BentNormals[I]=N;
        }
        TArray<FVector2D> Empty;TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
        Mesh.UpdateMeshSection_LinearColor(0,Bent,BentNormals,UV,Empty,Empty,Empty,Colors,Tangents,false);
        Mesh.SetMeshSectionVisible(2,Step!=0);
    }
}

// Section 3 uses the actual leather, gilded front and spine islands in
// T_Inventory_Book_D. The 26.7 x 18 printed area is never remapped here.
namespace GothicVRBookBinding
{
    void Build(UProceduralMeshComponent Mesh,double PaperBase)
    {
        TArray<FVector> V,N;
        TArray<FVector2D> UV,Empty;TArray<int> Tri;
        TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
        // A closed bevelled cross section from fore edge to fore edge.
        TArray<FVector2D> Profile;
        Profile.Add(FVector2D(-13.82,-.24));Profile.Add(FVector2D(-13.73,-.15));
        Profile.Add(FVector2D(-.85,-.15));Profile.Add(FVector2D(-.15,-.25));
        Profile.Add(FVector2D(.55,-.15));Profile.Add(FVector2D(13.43,-.15));Profile.Add(FVector2D(13.52,-.24));
        Profile.Add(FVector2D(13.52,-.43));Profile.Add(FVector2D(13.43,-.52));
        Profile.Add(FVector2D(.65,-.52));Profile.Add(FVector2D(.37,-.57));Profile.Add(FVector2D(-.15,-.63));
        Profile.Add(FVector2D(-.67,-.57));Profile.Add(FVector2D(-.95,-.52));Profile.Add(FVector2D(-13.73,-.52));
        Profile.Add(FVector2D(-13.82,-.43));
        for(int I=0;I<Profile.Num();I++)Profile[I].Y+=PaperBase+.14;
        for(int J=0;J<Profile.Num();J++){
            FVector2D A=Profile[J],B=Profile[(J+1)%Profile.Num()];
            auto Normal=FVector(A.Y-B.Y,0,B.X-A.X).GetSafeNormal();
            int I=V.Num();
            V.Add(FVector(A.X,-9.27,A.Y));V.Add(FVector(A.X,9.27,A.Y));
            V.Add(FVector(B.X,-9.27,B.Y));V.Add(FVector(B.X,9.27,B.Y));
            for(int K=0;K<4;K++){
                N.Add(Normal);double Across=(K<2 ? A.X : B.X);
                double Along=K%2==0 ? 0.0 : 1.0;
                double U=.627+.363*Along;
                double T=.475+.21*Math::Clamp(Math::Abs(Across+.15)/13.65,0.0,1.0);
                if(J==8)T=.771+.217*Math::Clamp((Across-.65)/12.78,0.0,1.0);
                if(J>=9 && J<=12)T=.705+.049*Math::Clamp((Across+.95)/1.6,0.0,1.0);
                UV.Add(FVector2D(U,T));
            }
            Tri.Add(I);Tri.Add(I+1);Tri.Add(I+2);Tri.Add(I+2);Tri.Add(I+1);Tri.Add(I+3);
            // Close head and tail with strips between each ridge and the
            // centre plane. Keep their UVs on dark leather.
            for(int End=0;End<2;End++){
                int Q=V.Num();double Y=End==0 ? -9.27 : 9.27;
                V.Add(FVector(A.X,Y,A.Y));V.Add(FVector(B.X,Y,B.Y));
                V.Add(FVector(A.X,Y,PaperBase-.20));V.Add(FVector(B.X,Y,PaperBase-.20));
                for(int K=0;K<4;K++){N.Add(FVector(0,End==0 ? -1 : 1,0));UV.Add(FVector2D(.66+.3*((K%2==0 ? A.X : B.X)+13.82)/27.34,.505+.01*K));}
                bool Flip=(End==0)==(A.X<B.X);
                Tri.Add(Q);Tri.Add(Q+(Flip ? 2 : 1));Tri.Add(Q+(Flip ? 1 : 2));
                Tri.Add(Q+2);Tri.Add(Q+(Flip ? 3 : 1));Tri.Add(Q+(Flip ? 1 : 3));
            }
        }
        Mesh.CreateMeshSection_LinearColor(3,V,Tri,N,UV,Empty,Empty,Empty,Colors,Tangents,false,false);
    }
}

namespace GothicVRStockCover
{
    UStaticMesh Find(FString Item)
    {
        if(!Item.StartsWith("ItWr_Book_") || Item=="ItWr_Book_Troll")return nullptr;
        FString Name="SM_"+Item;
        if(Item=="ItWr_Book_Bloodfly_01")Name="SM_ItWr_Book_Bloodfly";
        if(Item=="ItWr_Book_FireLizards")Name="SM_ItWr_Book_FireLizzards";
        if(Item=="ItWr_Book_Hunt" || Item=="ItWr_Book_Magicore" || Item=="ItWr_Book_Slave")Name+="_01";
        return Cast<UStaticMesh>(LoadObject(nullptr,"/Game/Assets/Items/Writing/"+Name+"."+Name));
    }
    // LOD0 centre of the lower cover, measured above its lowest metal fittings.
    // Values are in book-carrier cm, after fitting the long side to 18.6 cm.
    double SupportInset(UStaticMesh Model)
    {
        if(!IsValid(Model))return 0;
        FName Binding=Model.Name;
        if(Binding==n"SM_ItWr_Book_Golem_01" || Binding==n"SM_ItWr_Book_Golem_02")return 0.015625;
        if(Binding==n"SM_ItWr_Book_Astronomy" || Binding==n"SM_ItWr_Book_Chromanin_01" || Binding==n"SM_ItWr_Book_Chromanin_02")return 0.078125;
        if(Binding==n"SM_ItWr_Book_Chromanin_03" || Binding==n"SM_ItWr_Book_Chromanin_04" || Binding==n"SM_ItWr_Book_Chromanin_05")return 0.078125;
        if(Binding==n"SM_ItWr_Book_Chromanin_06")return 0.078125;
        if(Binding==n"SM_ItWr_Book_Demon" || Binding==n"SM_ItWr_Book_Focus" || Binding==n"SM_ItWr_Book_Zombie")return 0.1875;
        if(Binding==n"SM_ItWr_Book_Recipes_02")return 0.328125;
        if(Binding==n"SM_ItWr_Book_Recipes_01")return 0.421875;
        if(Binding==n"SM_ItWr_Book_Battle_Varant_01" || Binding==n"SM_ItWr_Book_Battle_Varant_02" || Binding==n"SM_ItWr_Book_Gods_01")return 0.546875;
        if(Binding==n"SM_ItWr_Book_Gods_02" || Binding==n"SM_ItWr_Book_Gods_03" || Binding==n"SM_ItWr_Book_Lyric")return 0.546875;
        if(Binding==n"SM_ItWr_Book_Circle_00" || Binding==n"SM_ItWr_Book_Circle_01" || Binding==n"SM_ItWr_Book_Circle_02")return 0.609375;
        if(Binding==n"SM_ItWr_Book_Circle_03" || Binding==n"SM_ItWr_Book_Circle_04" || Binding==n"SM_ItWr_Book_Circle_05")return 0.609375;
        if(Binding==n"SM_ItWr_Book_Circle_06" || Binding==n"SM_ItWr_Book_FireMages")return 0.609375;
        if(Binding==n"SM_ItWr_Book_Arcanum")return 0.65625;
        if(Binding==n"SM_ItWr_Book_Godsgift" || Binding==n"SM_ItWr_Book_Powerfulart" || Binding==n"SM_ItWr_Book_Secrets")return 0.703125;
        if(Binding==n"SM_ItWr_Book_True_Power")return 0.703125;
        if(Binding==n"SM_ItWr_Book_Artfighting" || Binding==n"SM_ItWr_Book_Bestiary_01" || Binding==n"SM_ItWr_Book_Bestiary_02")return 0.75;
        if(Binding==n"SM_ItWr_Book_Bestiary_03" || Binding==n"SM_ItWr_Book_Bestiary_04" || Binding==n"SM_ItWr_Book_Bestiary_05")return 0.75;
        if(Binding==n"SM_ItWr_Book_Bloodfly" || Binding==n"SM_ItWr_Book_Hunt_01" || Binding==n"SM_ItWr_Book_Magicore_01")return 0.75;
        if(Binding==n"SM_ItWr_Book_Slave_01")return 0.75;
        if(Binding==n"SM_ItWr_Book_FireLizzards")return 0.765625;
        return 0;
    }

    bool Fit(UStaticMesh Model,UStaticMeshComponent Cover,bool Reverse,double Bottom,bool Shut=false)
    {
        if(!IsValid(Model) || !IsValid(Cover))return false;
        auto Box=Model.GetBoundingBox();
        FVector Span=Box.GetExtent()*2;
        TArray<double> Size;Size.Add(Span.X);Size.Add(Span.Y);Size.Add(Span.Z);
        int Thin=0,Long=0;
        for(int I=1;I<3;I++){if(Size[I]<Size[Thin])Thin=I;if(Size[I]>Size[Long])Long=I;}
        if(Thin==Long || Size[Thin]<0.01 || Size[Thin]>Size[Long]*.43)return false;
        int Wide=3-Thin-Long;
        double Facing=Reverse ? -1.0 : 1.0;
        TArray<FVector> Axis;Axis.SetNum(3);
        Axis[Thin]=FVector(0,0,Facing);Axis[Long]=FVector(0,1,0);
        Axis[Wide]=Axis[(Wide+1)%3].CrossProduct(Axis[(Wide+2)%3]);
        TArray<double> Scale;Scale.SetNum(3);
        Scale[Thin]=.31/Size[Thin];Scale[Long]=18.6/Size[Long];Scale[Wide]=13.15/Size[Wide];
        if(Shut){Scale[Thin]=Scale[Long];Scale[Wide]=Scale[Long];}
        FTransform Pose(FRotator::MakeFromXZ(Axis[0],Axis[2]),FVector::ZeroVector,FVector(Scale[0],Scale[1],Scale[2]));
        FVector Centre(Reverse ? 6.99 : -7.29,0,Bottom-.355);
        if(Shut)Centre=FVector(-.15,0,Bottom-.49+Size[Thin]*Scale[Thin]*.5-SupportInset(Model));
        Pose.Location=Centre-Pose.TransformVector(Box.GetCenter());
        Cover.SetStaticMesh(Model);Cover.SetForcedLodModel(1);Cover.SetRelativeTransform(Pose);
        if(Shut && !Reverse)Cover.PrestreamTextures(4.0f,false,0);
        return true;
    }
}

// One mipped, matte edge material per world. The diffuse carries gently
// staggered signatures rather than cut-out geometry or high-contrast stripes.
class UGothicVRBookEdges : UScriptWorldSubsystem
{
    UPROPERTY() UMaterialInstanceDynamic EdgeMaterial;
    bool Apply(UProceduralMeshComponent Surface)
    {
        if(!IsValid(EdgeMaterial)){
            auto Atlas=Cast<UTexture2D>(LoadObject(nullptr,"/Game/Cinematics/Inventory_Diary/Textures/T_Inventory_Book_D.T_Inventory_Book_D"));
            auto Parent=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Props/Materials/M_PropsMat.M_PropsMat"));
            auto Flat=Cast<UTexture2D>(LoadObject(nullptr,"/Engine/EngineMaterials/DefaultNormal.DefaultNormal"));
            if(!IsValid(Atlas)||!IsValid(Parent)||!IsValid(Flat))return false;
            FLinearColor Base(.71f,.60f,.43f,1);
            auto Edge=Rendering::CreateRenderTarget2D(512,256,ETextureRenderTargetFormat(3),Base,true,false);
            FLinearColor Rough(1,.95f,0,1);
            auto ORM=Rendering::CreateRenderTarget2D(4,4,ETextureRenderTargetFormat(3),Rough);
            if(!IsValid(Edge)||!IsValid(ORM))return false;
            Rendering::ClearRenderTarget2D(ORM,Rough);
            UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
            Rendering::BeginDrawCanvasToRenderTarget(Edge,C,Size,Ctx);
            if(IsValid(C)){
                C.DrawTexture(Atlas,FVector2D(),Size,FVector2D(.285,.65),FVector2D(.17,.29),FLinearColor(.85f,.82f,.78f,1),EBlendMode(0));
                for(int Row=1;Row<32;Row++){
                    double Y=8.0*Row+1.45*Math::Sin(Row*2.13);
                    double Fade=.11+.09*(1+Math::Sin(Row*.81));
                    for(int Segment=0;Segment<8;Segment++){
                        double X=64.0*Segment;
                        double H0=Y+1.5*Math::Sin(Row+X*.011),H1=Y+1.5*Math::Sin(Row+(X+64)*.011);
                        C.DrawLine(FVector2D(X,H0),FVector2D(X+64,H1),1.8f,FLinearColor(.31f,.22f,.14f,float(Fade)));
                        if(Row%3==1)C.DrawLine(FVector2D(X,H0+2.3),FVector2D(X+64,H1+2.3),1.15f,FLinearColor(.90f,.81f,.64f,.20f));
                    }
                }
            }
            Rendering::EndDrawCanvasToRenderTarget(Ctx);
            if(!IsValid(C))return false;
            EdgeMaterial=Surface.CreateDynamicMaterialInstance(1,Parent);
            if(!IsValid(EdgeMaterial))return false;
            EdgeMaterial.SetTextureParameterValue(n"Diffuse",Edge);
            EdgeMaterial.SetTextureParameterValue(n"ORM",ORM);
            EdgeMaterial.SetTextureParameterValue(n"Normal",Flat);
        }
        Surface.SetMaterial(1,EdgeMaterial);return true;
    }
}
