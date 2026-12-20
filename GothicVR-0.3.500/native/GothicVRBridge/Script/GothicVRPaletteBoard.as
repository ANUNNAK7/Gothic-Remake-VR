// Oiled palette. All rigid parts share one scene proxy, built only when art opens.
// Local X points away from the wrist. The working face is 4.25 mm above the seat.
struct FVRPaletteMesh
{
    TArray<FVector> P,N;
    TArray<FVector2D> UV;
    TArray<int> Tri;
    void Vertex(FVector Point,FVector Direction,FVector2D Tex)
    {
        P.Add(Point); N.Add(Direction); UV.Add(Tex);
    }
    void Face(int A,int B,int C){Tri.Add(A);Tri.Add(B);Tri.Add(C);}
    void Join(int A,int B,int C,int D){Face(A,B,C);Face(B,D,C);}
    void Cap(int A,int B,int C){Face(A,B,C);Face(480+A,480+C,480+B);}
    // Chisel-cut maker's mark. Long and short lozenges share a centre.
    void Rose(double X,double Y,double Scale,double Height)
    {
        int Base=P.Num();
        Vertex(FVector(X,Y,Height),FVector::UpVector,FVector2D());
        for(int I=0;I<16;I++){
            double A=I*.392699081699;
            double R=Scale*(I%4==0 ? 1.0 : I%2==0 ? .66 : .275);
            Vertex(FVector(X+R*Math::Cos(A),Y+R*Math::Sin(A)*1.35,Height-.009),
                FVector(Math::Cos(A)*.28,Math::Sin(A)*.28,1).GetSafeNormal(),FVector2D());
            Face(Base,Base+1+((I+1)%16),Base+1+I);
        }
    }
    void Submit(UProceduralMeshComponent Panel,int Section)
    {
        TArray<FVector2D> Empty;
        TArray<FLinearColor> Colors;
        TArray<FProcMeshTangent> Tangents;
        Panel.CreateMeshSection_LinearColor(Section,P,Tri,N,UV,Empty,Empty,Empty,Colors,Tangents,false,false);
    }
    // Outer rim goes anticlockwise, the inner edge clockwise. Six rings share
    // tangent normals at both shoulders and leave a continuous wall in the hole.
    void Rim(const TArray<FVector2D>& Path,int Ring)
    {
        int Count=Path.Num(),Start=P.Num();
        for(int I=0;I<Count;I++){
            auto Delta=Path[(I+1)%Count]-Path[(I+Count-1)%Count];
            FVector Out=FVector(Delta.Y,-Delta.X,0).GetSafeNormal();
            double Inset=0,Z=.195,NZ=0;
            if(Ring==0 || Ring==5){Inset=.23;Z=.425;NZ=1;}
            if(Ring==1 || Ring==4){Inset=.0674;Z=.3576;NZ=.70710678;}
            if(Ring>=3){Z=-Z;NZ=-NZ;}
            FVector V=FVector(Path[I].X,Path[I].Y,Z)-Out*Inset;
            FVector Dir=Out*Math::Sqrt(1-NZ*NZ)+FVector(0,0,NZ);
            Vertex(V,Dir,FVector2D((V.X+5.8)/31.6,(V.Y+12.6)/25.2));
            if(Ring>0){
                int A=Start+I,B=Start+((I+1)%Count);
                Join(A-96,B-96,A,B);
            }
        }
    }

    // Narrow wire inlay just inside the bevel, with a rounded light-catching top.
    void Inlay(const TArray<FVector2D>& Path)
    {
        int Count=Path.Num(),Start=P.Num();
        for(int J=0;J<3;J++){
            for(int I=0;I<Count;I++){
                auto Delta=Path[(I+1)%Count]-Path[(I+Count-1)%Count];
                FVector Out=FVector(Delta.Y,-Delta.X,0).GetSafeNormal();
                FVector V=FVector(Path[I].X,Path[I].Y,J==1 ? .466 : .416)-Out*(.34+.055*J);
                Vertex(V,(FVector::UpVector+Out*(1-J)).GetSafeNormal(),FVector2D());
                int A=Start+J*Count+I,B=Start+J*Count+((I+1)%Count);
                if(J>0)Join(A,B,A-Count,B-Count);
            }
        }
    }
    // Lathed brass and dark horn inlays. Only the exposed half is needed.
    void Bead(double X,double Y,double RX,double RY,double Z,double Width,double Rise,double Turn=0)
    {
        int Start=P.Num();
        double C=Math::Cos(Turn),S=Math::Sin(Turn);
        for(int J=0;J<4;J++){
            double A=3.14159265*J/3.0;
            double Rad=Width*Math::Cos(A);
            for(int K=0;K<32;K++){
                double T=.19634954084936*K,U=Math::Cos(T),V=Math::Sin(T);
                double DX=(RX+Rad)*U,DY=(RY+Rad)*V;
                FVector Tangent=FVector(C*U/ RX-S*V/RY,S*U/RX+C*V/RY,0).GetSafeNormal();
                FVector Dir=Tangent*Math::Cos(A)+FVector(0,0,Math::Sin(A));
                Vertex(FVector(X+C*DX-S*DY,Y+S*DX+C*DY,Z+Rise*Math::Sin(A)),Dir,FVector2D());
                int B=Start+J*32+K,D=Start+J*32+((K+1)%32);
                if(J>0)Join(B,D,B-32,D-32);
            }
        }
    }
    // Raised strokes of the two inlaid pictograms. Each segment has a bevel.
    void Mark(double CY,double X1,double Y1,double X2,double Y2,double W)
    {
        FVector A(6.7+X1,CY+Y1,.836),B(6.7+X2,CY+Y2,.836);
        FVector Along=(B-A).GetSafeNormal(),Across(-Along.Y,Along.X,0);
        int J=P.Num();
        for(int K=0;K<4;K++){
            double Side=K<2 ? -1 : 1;
            double R=(K==0 || K==3) ? W : W*.66;
            double Z=(K==0 || K==3) ? -.11 : .024;
            FVector Offset=Across*(R*Side)+FVector(0,0,Z);
            FVector Normal=(Across*(K==0 || K==3 ? Side : 0)+FVector(0,0,1)).GetSafeNormal();
            Vertex(A+Offset,Normal,FVector2D());Vertex(B+Offset,Normal,FVector2D());
            if(K>0){int I=J+K*2;Join(I-2,I,I-1,I+1);}
        }
    }
    void Dome(double X,double Y,double RX,double RY,double Z,double Rise)
    {
        int Start=P.Num();
        Vertex(FVector(X,Y,Z+Rise),FVector::UpVector,FVector2D());
        for(int J=1;J<=5;J++){
            double Angle=J*.31415926536,R=Math::Sin(Angle);
            for(int K=0;K<32;K++){
                double T=.19634954084936*K,U=R*Math::Cos(T),V=R*Math::Sin(T);
                Vertex(FVector(X+RX*U,Y+RY*V,Z+Rise*Math::Cos(Angle)),
                    FVector(U/RX,V/RY,Math::Cos(Angle)/Rise).GetSafeNormal(),FVector2D());
                int A=Start+1+(J-1)*32+K,B=Start+1+(J-1)*32+((K+1)%32);
                if(J==1)Face(Start,B,A);
                else Join(A-32,B-32,A,B);
            }
        }
    }
}

namespace GothicVRPaletteBoard
{
    // A curled impasto crest rolls to one side. The same function is evaluated
    // at the brush tip, including the thin film at the edge of each colour.
    double Span(double A,double Slant)
    {
        return .887+.074*Math::Sin(3*A+Slant)+.038*Math::Cos(5*A-Slant);
    }
    double Relief(double U,double V,double R)
    {
        double Ridge=U+.43*V*V-.32*V+.14*U*V;
        double Crest=.084*Math::Cos(10*Ridge)+.038*Math::Cos(21*Ridge-1.6*V);
        double Lip=.128*V+.055*Math::Sin(5*V+1.5*U)+.018*Math::Sin(14*V-2.7*U);
        return .425+(1-R)*(.458+Crest+Lip)+.064*Math::Sqrt(1-R)*R;
    }
    double OilTop(double X,double Y,double Slant)
    {
        double R=X*X+Y*Y;
        if(R>=1)return .425;
        if(R>0.0000001){
            double Edge=Span(Math::Atan2(Y,X),Slant);
            R=R/(Edge*Edge);
            if(R>=1)return .425;
        }
        double Angle=Slant*1.83;
        double S=Math::Sin(Angle),C=Math::Cos(Angle);
        return Relief(X*C+Y*S,Y*C-X*S,R);
    }
}

class UGothicVRPalettePainter : UScriptWorldSubsystem
{
    UPROPERTY() UTexture2D OiledWood;
    UPROPERTY() UTexture2D Flat;
    UPROPERTY() UMaterialInterface Props;
    UPROPERTY() UTextureRenderTarget2D WoodFinish;
    UPROPERTY() UTextureRenderTarget2D WetFinish;
    UPROPERTY() UTextureRenderTarget2D OilAtlas;
    TArray<int> CachedColors;

    UMaterialInstanceDynamic Finish(UProceduralMeshComponent Panel,int Index,UTexture Tex,UTextureRenderTarget2D ORM)
    {
        if(!IsValid(Props)||!IsValid(Flat)||!IsValid(Tex)||!IsValid(ORM))return nullptr;
        auto Mat=Panel.CreateDynamicMaterialInstance(Index,Props);
        if(IsValid(Mat)){
            Mat.SetTextureParameterValue(n"Diffuse",Tex);Mat.SetTextureParameterValue(n"Normal",Flat);Mat.SetTextureParameterValue(n"ORM",ORM);
        }
        return Mat;
    }
    UTextureRenderTarget2D Roughness(float32 Value)
    {
        FLinearColor Channels(1,Value,0,1);
        auto RT=Rendering::CreateRenderTarget2D(4,4,ETextureRenderTargetFormat(3),Channels);
        if(IsValid(RT))Rendering::ClearRenderTarget2D(RT,Channels);
        return RT;
    }
    UMaterialInstanceDynamic Tint(UProceduralMeshComponent Panel,UMaterialInterface Basic,int Index,FLinearColor Color)
    {
        auto Mat=Panel.CreateDynamicMaterialInstance(Index,Basic);
        if(IsValid(Mat))Mat.SetVectorParameterValue(n"Color",Color);
        return Mat;
    }
    bool Build(UProceduralMeshComponent Panel,UMaterialInterface Fallback,UMaterialInterface Basic)
    {
        TArray<FVector2D> Outline,Aperture;
        Outline.Add(FVector2D(25.20000,-0.40000));
        Outline.Add(FVector2D(25.26875,1.26094));
        Outline.Add(FVector2D(25.13750,2.65000));
        Outline.Add(FVector2D(24.86250,3.88906));
        Outline.Add(FVector2D(24.50000,5.10000));
        Outline.Add(FVector2D(24.07344,6.32656));
        Outline.Add(FVector2D(23.55000,7.50000));
        Outline.Add(FVector2D(22.90156,8.57344));
        Outline.Add(FVector2D(22.10000,9.50000));
        Outline.Add(FVector2D(21.14531,10.26602));
        Outline.Add(FVector2D(20.05000,10.89687));
        Outline.Add(FVector2D(18.80469,11.40430));
        Outline.Add(FVector2D(17.40000,11.80000));
        Outline.Add(FVector2D(15.75000,12.07773));
        Outline.Add(FVector2D(13.88750,12.23438));
        Outline.Add(FVector2D(11.98125,12.28633));
        Outline.Add(FVector2D(10.20000,12.25000));
        Outline.Add(FVector2D(8.54609,12.13164));
        Outline.Add(FVector2D(6.94375,11.92188));
        Outline.Add(FVector2D(5.44453,11.61367));
        Outline.Add(FVector2D(4.10000,11.20000));
        Outline.Add(FVector2D(2.90703,10.67500));
        Outline.Add(FVector2D(1.84375,10.04375));
        Outline.Add(FVector2D(0.93359,9.31563));
        Outline.Add(FVector2D(0.20000,8.50000));
        Outline.Add(FVector2D(-0.34141,7.56914));
        Outline.Add(FVector2D(-0.70625,6.52813));
        Outline.Add(FVector2D(-0.91797,5.43555));
        Outline.Add(FVector2D(-1.00000,4.35000));
        Outline.Add(FVector2D(-0.79453,3.21445));
        Outline.Add(FVector2D(-0.62000,2.02500));
        Outline.Add(FVector2D(-0.20000,0.95000));
        Outline.Add(FVector2D(0.00000,0.00000));
        Outline.Add(FVector2D(-0.20000,-1.05000));
        Outline.Add(FVector2D(-0.32000,-2.16000));
        Outline.Add(FVector2D(-0.20000,-3.56000));
        Outline.Add(FVector2D(0.02000,-4.75000));
        Outline.Add(FVector2D(0.10000,-5.70000));
        Outline.Add(FVector2D(-0.05000,-6.50000));
        Outline.Add(FVector2D(-0.62000,-7.03000));
        Outline.Add(FVector2D(-1.70000,-7.18000));
        Outline.Add(FVector2D(-2.87000,-7.42000));
        Outline.Add(FVector2D(-3.85000,-8.09000));
        Outline.Add(FVector2D(-4.33000,-9.24000));
        Outline.Add(FVector2D(-4.08000,-10.48000));
        Outline.Add(FVector2D(-3.03000,-11.55000));
        Outline.Add(FVector2D(-1.30000,-12.05000));
        Outline.Add(FVector2D(1.20000,-11.98000));
        Outline.Add(FVector2D(4.00000,-11.55000));
        Outline.Add(FVector2D(5.47187,-11.77422));
        Outline.Add(FVector2D(6.88750,-11.93750));
        Outline.Add(FVector2D(8.35938,-12.04453));
        Outline.Add(FVector2D(10.00000,-12.10000));
        Outline.Add(FVector2D(11.95234,-12.12930));
        Outline.Add(FVector2D(14.11875,-12.12187));
        Outline.Add(FVector2D(16.25078,-12.02852));
        Outline.Add(FVector2D(18.10000,-11.80000));
        Outline.Add(FVector2D(19.61328,-11.54766));
        Outline.Add(FVector2D(20.91875,-11.25625));
        Outline.Add(FVector2D(22.03984,-10.68672));
        Outline.Add(FVector2D(23.00000,-9.60000));
        Outline.Add(FVector2D(23.80781,-7.70547));
        Outline.Add(FVector2D(24.45000,-5.20625));
        Outline.Add(FVector2D(24.91719,-2.60391));
        Aperture.Add(FVector2D(-2.98964,-9.17165));
        Aperture.Add(FVector2D(-2.89146,-8.93801));
        Aperture.Add(FVector2D(-2.73982,-8.72982));
        Aperture.Add(FVector2D(-2.54053,-8.55506));
        Aperture.Add(FVector2D(-2.30125,-8.42047));
        Aperture.Add(FVector2D(-2.03118,-8.33120));
        Aperture.Add(FVector2D(-1.74070,-8.29069));
        Aperture.Add(FVector2D(-1.44096,-8.30049));
        Aperture.Add(FVector2D(-1.14350,-8.36024));
        Aperture.Add(FVector2D(-0.85974,-8.46763));
        Aperture.Add(FVector2D(-0.60058,-8.61853));
        Aperture.Add(FVector2D(-0.37598,-8.80716));
        Aperture.Add(FVector2D(-0.19459,-9.02625));
        Aperture.Add(FVector2D(-0.06335,-9.26739));
        Aperture.Add(FVector2D(0.01267,-9.52131));
        Aperture.Add(FVector2D(0.03056,-9.77826));
        Aperture.Add(FVector2D(-0.01036,-10.02835));
        Aperture.Add(FVector2D(-0.10854,-10.26199));
        Aperture.Add(FVector2D(-0.26018,-10.47018));
        Aperture.Add(FVector2D(-0.45947,-10.64494));
        Aperture.Add(FVector2D(-0.69875,-10.77953));
        Aperture.Add(FVector2D(-0.96882,-10.86880));
        Aperture.Add(FVector2D(-1.25930,-10.90931));
        Aperture.Add(FVector2D(-1.55904,-10.89951));
        Aperture.Add(FVector2D(-1.85650,-10.83976));
        Aperture.Add(FVector2D(-2.14026,-10.73237));
        Aperture.Add(FVector2D(-2.39942,-10.58147));
        Aperture.Add(FVector2D(-2.62402,-10.39284));
        Aperture.Add(FVector2D(-2.80541,-10.17375));
        Aperture.Add(FVector2D(-2.93665,-9.93261));
        Aperture.Add(FVector2D(-3.01267,-9.67869));
        Aperture.Add(FVector2D(-3.03056,-9.42174));
        FVRPaletteMesh Wood;
        for(int J=0;J<6;J++){Wood.Rim(Outline,J);Wood.Rim(Aperture,J);}
        // Non-convex cap triangulation is baked offline for both faces.
        Wood.Cap(42,64,43);Wood.Cap(64,44,43);Wood.Cap(41,64,42);Wood.Cap(44,46,45);
        Wood.Cap(95,44,64);Wood.Cap(94,44,95);Wood.Cap(93,44,94);Wood.Cap(92,44,93);
        Wood.Cap(91,44,92);Wood.Cap(58,60,59);Wood.Cap(58,61,60);Wood.Cap(57,61,58);
        Wood.Cap(57,62,61);Wood.Cap(56,62,57);Wood.Cap(56,63,62);Wood.Cap(55,63,56);
        Wood.Cap(54,63,55);Wood.Cap(90,44,91);Wood.Cap(90,46,44);Wood.Cap(54,0,63);
        Wood.Cap(53,0,54);Wood.Cap(27,29,28);Wood.Cap(52,0,53);Wood.Cap(52,1,0);
        Wood.Cap(29,31,30);Wood.Cap(26,29,27);Wood.Cap(26,31,29);Wood.Cap(25,31,26);
        Wood.Cap(24,31,25);Wood.Cap(23,31,24);Wood.Cap(22,31,23);Wood.Cap(21,31,22);
        Wood.Cap(20,31,21);Wood.Cap(19,31,20);Wood.Cap(18,31,19);Wood.Cap(17,31,18);
        Wood.Cap(16,31,17);Wood.Cap(15,31,16);Wood.Cap(14,31,15);Wood.Cap(13,31,14);
        Wood.Cap(89,46,90);Wood.Cap(88,46,89);Wood.Cap(87,46,88);Wood.Cap(86,46,87);
        Wood.Cap(85,46,86);Wood.Cap(85,47,46);Wood.Cap(85,48,47);Wood.Cap(12,31,13);
        Wood.Cap(52,2,1);Wood.Cap(51,2,52);Wood.Cap(33,35,34);Wood.Cap(51,3,2);
        Wood.Cap(11,31,12);Wood.Cap(51,4,3);Wood.Cap(51,5,4);Wood.Cap(50,5,51);
        Wood.Cap(7,9,8);Wood.Cap(6,9,7);Wood.Cap(6,10,9);Wood.Cap(6,11,10);
        Wood.Cap(6,31,11);Wood.Cap(5,31,6);Wood.Cap(50,31,5);Wood.Cap(49,31,50);
        Wood.Cap(48,31,49);Wood.Cap(33,36,35);Wood.Cap(32,36,33);Wood.Cap(41,65,64);
        Wood.Cap(41,66,65);Wood.Cap(41,67,66);Wood.Cap(41,68,67);Wood.Cap(40,68,41);
        Wood.Cap(40,69,68);Wood.Cap(40,70,69);Wood.Cap(40,71,70);Wood.Cap(39,71,40);
        Wood.Cap(39,72,71);Wood.Cap(39,73,72);Wood.Cap(39,74,73);Wood.Cap(38,74,39);
        Wood.Cap(38,75,74);Wood.Cap(38,76,75);Wood.Cap(38,77,76);Wood.Cap(37,77,38);
        Wood.Cap(84,48,85);Wood.Cap(83,48,84);Wood.Cap(82,48,83);Wood.Cap(81,48,82);
        Wood.Cap(80,48,81);Wood.Cap(79,48,80);Wood.Cap(78,48,79);Wood.Cap(77,48,78);
        Wood.Cap(37,48,77);Wood.Cap(36,48,37);Wood.Cap(32,48,36);Wood.Cap(32,31,48);
        Wood.Submit(Panel,0);
        Panel.SetMaterial(0,Fallback);
        if(!IsValid(OiledWood))OiledWood=Rendering::ImportFileAsTexture2D(FPaths::ProjectContentDir()+"GothicVRPainting/PaletteWood.png");
        if(!IsValid(Props))Props=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Props/Materials/M_PropsMat.M_PropsMat"));
        if(!IsValid(Flat))Flat=Cast<UTexture2D>(LoadObject(nullptr,"/Engine/EngineMaterials/DefaultNormal.DefaultNormal"));
        if(!IsValid(WoodFinish))WoodFinish=Roughness(.54f);
        Finish(Panel,0,OiledWood,WoodFinish);

        FVRPaletteMesh Bronze,Horn,Ivory;
        Bronze.Inlay(Outline);
        Horn.Rose(23.27,0,1.05,.447);
        Bronze.Rose(23.27,0,.82,.473);
        for(int I=-1;I<=1;I+=2){
            Horn.Rose(23.20,2.4*I,.36,.447);
            Bronze.Rose(23.20,2.4*I,.25,.473);
            Horn.Rose(6.7,10.05*I,.56,.447);
            Bronze.Rose(6.7,10.05*I,.41,.473);
        }
        Bronze.Bead(-1.50,-9.60,1.91,1.65,.418,.058,.054,-.28);
        Horn.Bead(-1.50,-9.60,2.03,1.77,.415,.041,.044,-.28);
        for(int I=0;I<5;I++){
            double Y=-7.6+I*3.8;
            Horn.Bead(2.5,Y,1.185,1.185,.414,.178,.23);
            Bronze.Bead(2.5,Y,1.248,1.248,.57,.058,.091);
        }
        for(int I=-1;I<=1;I+=2){
            Horn.Dome(6.7,I*7,1.45,1.45,.42,.41);
            Bronze.Bead(6.7,I*7,1.335,1.335,.512,.103,.155);
            Bronze.Bead(6.7,I*7,1.135,1.135,.621,.041,.068);
        }
        // Save: an arrow into a tray. Clear: lidded vessel with two staves.
        Ivory.Mark(-7,.76,0,-.17,0,.117);
        Ivory.Mark(-7,.24,-.46,-.20,.04,.113);
        Ivory.Mark(-7,.24,.46,-.20,-.04,.113);
        Ivory.Mark(-7,-.54,-.58,-.54,.58,.119);
        Ivory.Mark(-7,-.60,-.57,-.25,-.57,.097);
        Ivory.Mark(-7,-.60,.57,-.25,.57,.097);
        Ivory.Mark(7,.71,-.25,.71,.25,.10);
        Ivory.Mark(7,.49,-.64,.49,.64,.105);
        Ivory.Mark(7,.26,-.46,-.60,-.35,.116);
        Ivory.Mark(7,.26,.46,-.60,.35,.116);
        Ivory.Mark(7,.24,0,-.54,0,.074);
        Ivory.Mark(7,-.56,-.41,-.56,.41,.095);
        Bronze.Submit(Panel,1);Horn.Submit(Panel,2);Ivory.Submit(Panel,3);
        if(!IsValid(Tint(Panel,Basic,1,FLinearColor(.57f,.297f,.069f,1))))return false;
        if(!IsValid(Tint(Panel,Basic,2,FLinearColor(.037f,.017f,.012f,1))))return false;
        return IsValid(Tint(Panel,Basic,3,FLinearColor(.97f,.78f,.51f,1)));
    }
    UMaterialInstanceDynamic Well(UProceduralMeshComponent Panel,UMaterialInterface Basic,int Index,FLinearColor Color)
    {
        FVRPaletteMesh Surface;
        if(Index<5)Surface.Dome(2.5,-7.6+Index*3.8,1.12,1.12,.52,.20);
        else Surface.Dome(6.7,0,2.1,4.25,.425,.32);
        Surface.Submit(Panel,Index+4);
        return Tint(Panel,Basic,Index+4,Color);
    }
    // A tiny linear colour strip, sampled well inside each tile, batches all
    // pigments into one wet material. The strip is reused on the next opening.
    bool Paints(UGothicVREaselArt Art,UProceduralMeshComponent Panel,const TArray<int>& Values)
    {
        if(!IsValid(Art.White)||Values.Num()!=18)return false;
        bool Rebuild=!IsValid(OilAtlas) || CachedColors.Num()!=18;
        if(!Rebuild)for(int I=0;I<18;I++)if(Values[I]!=CachedColors[I])Rebuild=true;
        if(Rebuild){
            auto Target=Rendering::CreateRenderTarget2D(144,8,ETextureRenderTargetFormat(3),FLinearColor::Black);
            if(IsValid(Target)){
                UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
                Rendering::BeginDrawCanvasToRenderTarget(Target,C,Size,Ctx);
                if(IsValid(C)){
                    for(int I=0;I<18;I++){
                        C.DrawTexture(Art.White,FVector2D(I*8,0),FVector2D(8,8),FVector2D(),FVector2D(1,1),
                            Art.Pigment(Values[I]),EBlendMode(0),0.0f,FVector2D(.5,.5));
                    }
                    OilAtlas=Target;CachedColors=Values;Rebuild=false;
                }
                Rendering::EndDrawCanvasToRenderTarget(Ctx);
            }
        }
        if(!IsValid(WetFinish))WetFinish=Roughness(.305f);
        bool Batch=!Rebuild && IsValid(WetFinish) && IsValid(Flat) && IsValid(Props);
        FVRPaletteMesh Dabs;
        for(int I=0;I<18;I++){
            auto Pos=Art.SwatchCentres[I];
            double Phase=Pos.Y*.65+(Pos.X-15.0)*.7;
            double TwistC=Math::Cos(Phase*1.83),TwistS=Math::Sin(Phase*1.83);
            int Start=Dabs.P.Num(),FirstIndex=Dabs.Tri.Num();
            FVector2D Tile((I+.5)/18.0,.5);
            Dabs.Vertex(FVector(Pos.X,Pos.Y,1.005),FVector::UpVector,Tile);
            for(int K=0;K<24;K++){
                double A=.261799387799149*K;
                double Span=GothicVRPaletteBoard::Span(A,Phase);
                double U=Math::Cos(A)*Span,V=Math::Sin(A)*Span;
                for(int J=1;J<=8;J++){
                    double X=U*J/8.0,Y=V*J/8.0;
                    double Z=GothicVRPaletteBoard::Relief(X*TwistC+Y*TwistS,Y*TwistC-X*TwistS,J*J/64.0);
                    Dabs.Vertex(FVector(Pos.X+1.275*X,Pos.Y+1.40*Y,J==8 ? .419 : Z),FVector::ZeroVector,Tile);
                    int B=Start+1+K*8+(J-1),D=Start+1+((K+1)%24)*8+(J-1);
                    if(J==1)Dabs.Face(Start,D,B);
                    else Dabs.Join(B-1,D-1,B,D);
                }
            }
            // Area-weighted geometric normals avoid four extra waves per vertex.
            for(int T=FirstIndex;T<Dabs.Tri.Num();T+=3){
                int A=Dabs.Tri[T],B=Dabs.Tri[T+1],C=Dabs.Tri[T+2];
                FVector Dir=(Dabs.P[C]-Dabs.P[A]).CrossProduct(Dabs.P[B]-Dabs.P[A]);
                Dabs.N[A]+=Dir;Dabs.N[B]+=Dir;Dabs.N[C]+=Dir;
            }
            for(int J=Start;J<Dabs.P.Num();J++)Dabs.N[J]=Dabs.N[J].GetSafeNormal();
            if(!Batch){
                Dabs.Submit(Panel,10+I);
                if(!IsValid(Tint(Panel,Art.Basic,10+I,Art.Pigment(Values[I]))))return false;
                Dabs=FVRPaletteMesh();
            }
        }
        if(!Batch)return true;
        Dabs.Submit(Panel,10);
        return IsValid(Finish(Panel,10,OilAtlas,WetFinish));
    }
}
