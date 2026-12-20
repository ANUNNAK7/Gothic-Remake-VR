// The X profile is in centimetres, independent of avatar scale. Adjacent
// elliptical rings share vertices except across material and UV boundaries.
struct FVRToolProfile
{
    FVRPaletteMesh Mesh;
    int Steps=32;
    bool Fibres=false;
    bool Foam=false;
    void Ring(double X,double Y,double Z,double Tilt,bool Start=false)
    {
        int Base=Mesh.P.Num();
        for(int I=0;I<=Steps;I++){
            double U=double(I)/Steps;
            double A=6.28318530718*U;
            double C=Math::Cos(A),S=Math::Sin(A);
            double R=1;
            double PositionX=X;
            FVector Normal=FVector(0,C*Z,S*Y).GetSafeNormal();
            FVector Tangent(0,-S,C);
            FVector2D UV((X+8)/16,U*.34+.32);
            if(Fibres){
                // Ridges and a softly uneven edge break up the individual locks.
                double P=31*A+.18*X+1.3*Math::Sin(9*A);
                R+=.012*Math::Cos(P)+.013*Math::Sin(13*A+.21*X);
                double Fine=119*A+.12*X+1.6*Math::Cos(41*A);
                Normal+=Tangent*(.21*Math::Sin(P)+.18*Math::Cos(Fine)+.12*Math::Sin(77*A+.11*X));
                // Vary the length of wet fibres without shifting the contact tip.
                if(X>10.9 && X<11.0){
                    PositionX+=.085*Math::Sin(4*A)+.064*Math::Sin(P)+.045*Math::Sin(Fine);
                }
            }else if(Foam){
                UV=FVector2D((X+8)/16,U+.003*Math::Sin(5*X));
                double Grain=Math::Sin(17*A+6*X+1.3*Math::Sin(7*A-1.6*X));
                R+=.004*Grain;
                Normal+=Tangent*(.087*Grain);
            }
            Normal=(Normal+FVector(Tilt,0,0)).GetSafeNormal();
            Mesh.Vertex(FVector(PositionX,Y*C*R,Z*S*R),Normal,UV);
            if(I>0 && !Start){
                int J=Base+I;
                Mesh.Join(J-Steps-2,J-1,J-Steps-1,J);
            }
        }
    }

    void Band(double X,double Y,double Z,double Span)
    {
        Ring(X-Span,Y-.045,Z-.045,-2,true);
        Ring(X-Span*.56,Y+.027,Z+.027,-.7);
        Ring(X+Span*.56,Y+.027,Z+.027,.7);
        Ring(X+Span,Y-.045,Z-.045,2);
    }
}

namespace GothicVRPaintTools
{
    UMaterialInstanceDynamic BuildBrush(UGothicVREaselArt Art,UProceduralMeshComponent Model)
    {
        auto Painter=UGothicVRPalettePainter::Get();
        if(!IsValid(Painter) || !IsValid(Art.Basic))return nullptr;
        // A turned hardwood grip and flared shoulder, then a rolled ferrule.
        FVRToolProfile Wood;
        Wood.Ring(-7.8,.001,.001,-60,true);
        Wood.Ring(-7.74,.19,.19,-1.15);
        Wood.Ring(-7.58,.26,.26,-.15);
        Wood.Ring(-5,.345,.345,-.035);
        Wood.Ring(.8,.465,.465,-.025);
        Wood.Ring(4.7,.524,.524,0);
        Wood.Ring(5.98,.49,.49,.025);
        Wood.Ring(6.39,.51,.51,-.14);
        Wood.Ring(6.97,.65,.56,-.32);
        Wood.Ring(7.14,.68,.59,0);
        Wood.Mesh.Submit(Model,0);
        if(!IsValid(Painter.Finish(Model,0,Painter.OiledWood,Painter.WoodFinish)))
            Painter.Tint(Model,Art.Basic,0,Art.Pigment(0x875226));

        FVRToolProfile Metal;
        Metal.Ring(6.90,.57,.53,-4,true);
        Metal.Ring(6.96,.68,.62,-.54);
        Metal.Ring(7.19,.73,.68,-.25);
        Metal.Ring(7.74,1.10,.86,-.57);
        Metal.Ring(8.13,1.36,.98,-.31);
        Metal.Ring(8.73,1.48,1.05,-.08);
        Metal.Ring(8.95,1.50,1.07,0);
        Metal.Ring(8.99,1.38,.95,6);
        Metal.Mesh.Submit(Model,1);
        Painter.Tint(Model,Art.Basic,1,Art.Pigment(0xb4783a));
        FVRToolProfile Trim;
        Trim.Band(-7.11,.305,.305,.075);
        Trim.Band(-6.84,.311,.311,.049);
        Trim.Band(7.08,.712,.665,.075);
        Trim.Band(8.49,1.465,1.048,.052);
        Trim.Band(8.815,1.52,1.084,.091);
        Trim.Mesh.Submit(Model,2);
        Painter.Tint(Model,Art.Basic,2,Art.Pigment(0xe4b65f));

        // The entire tuft swells after the metal mouth, then curves inward.
        // Both parts share the same fibre phase at their interface.
        FVRToolProfile Hair;
        Hair.Steps=320;Hair.Fibres=true;
        Hair.Ring(8.81,1.395,.98,-.06,true);
        Hair.Ring(9.32,1.55,1.09,-.35);
        Hair.Ring(9.98,1.736,1.28,-.16);
        Hair.Ring(10.49,1.785,1.35,-.025);
        Hair.Ring(10.94,1.75,1.34,.14);
        Hair.Mesh.Submit(Model,3);
        Painter.Tint(Model,Art.Basic,3,Art.Pigment(0x9e5e30));
        FVRToolProfile Wet;
        Wet.Steps=320;Wet.Fibres=true;
        Wet.Ring(10.94,1.75,1.34,.14,true);
        Wet.Ring(11.34,1.61,1.235,.57);
        Wet.Ring(11.67,1.28,.97,1.3);
        Wet.Ring(11.87,.82,.59,2.4);
        Wet.Ring(11.97,.39,.27,5);
        Wet.Ring(12,.001,.001,80);
        Wet.Mesh.Submit(Model,4);
        return Painter.Tint(Model,Art.Basic,4,Art.Pigment(Art.WetRGB));
    }

    // Both ends are hemispheres. Shift their centre by the radius along the
    // board normal to get the point actually touching the canvas at any tilt.
    double PadRadius(){return 2.45;}
    double PadCentre(){return 8-PadRadius();}
    FVector SpongeContact(USceneComponent Sponge,FVector Outward,bool Erase)
    {
        double Centre=Erase ? -PadCentre() : PadCentre();
        return Sponge.WorldLocation+Sponge.ForwardVector*Centre-Outward*PadRadius();
    }
    void FoamTexture(UGothicVREaselArt Art,UVREaselTextures Library)
    {
        auto Tile=Rendering::CreateRenderTarget2D(384,384,ETextureRenderTargetFormat(3),FLinearColor::White);
        if(!IsValid(Tile) || !IsValid(Art.White))return;
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(Tile,C,Size,Ctx);
        if(IsValid(C)){
            for(int I=0;I<2;I++){
                FLinearColor Base=Art.Pigment(I==0 ? 0x45c4dc : 0xf6ad30);
                C.DrawTexture(Art.White,FVector2D(192*I,0),FVector2D(192,384),FVector2D(),FVector2D(1,1),Base,EBlendMode(0));
            }
            // Stagger the pores across a single unwrapped surface. Generate
            // once per world, never per hand pose or per drawing session.
            for(int K=0;K<1536;K++){
                double X=4.0+double(K%48)*7.94+5.0*Math::Sin(K*31.791+K*.11*Math::Cos(K));
                double Y=3.0+double(K)*.246+7.0*Math::Cos(K*81.305);
                double W=1.24+.88*(1.0+Math::Sin(77.31*K));
                FLinearColor Shade=K%4==0 ? FLinearColor(1,.96,.8,.12) : FLinearColor(.025,.013,.008,.31);
                C.DrawTexture(Art.White,FVector2D(X,Y),FVector2D(W,W*.81),FVector2D(),FVector2D(1,1),Shade,EBlendMode(2),float(K*47),FVector2D(.5,.5));
            }
            Library.Foam=Tile;
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);
    }
    bool BuildSponge(UGothicVREaselArt Art,UProceduralMeshComponent Model)
    {
        auto Painter=UGothicVRPalettePainter::Get();
        auto Library=UVREaselTextures::Get();
        if(!IsValid(Painter) || !IsValid(Library))return false;
        if(!IsValid(Library.Foam))FoamTexture(Art,Library);
        if(!IsValid(Library.Matte))Library.Matte=Painter.Roughness(.95f);
        for(int Side=-1;Side<=1;Side+=2){
            FVRToolProfile Pad;Pad.Foam=true;Pad.Steps=48;
            for(int I=-8;I<=8;I++){
                double A=Math::Max(0.0,double(I*Side)*.19634954);
                double Radius=PadRadius()*Math::Cos(A);
                double X=PadCentre()*(Side+Math::Min(0.0,double(I*Side)/8.0)*Side)+Side*PadRadius()*Math::Sin(A);
                double Tilt=Side*Math::Sin(A)/Math::Max(.001,Math::Cos(A));
                Pad.Ring(X,Radius,Radius,Tilt,I==-8);
            }
            int Index=Side<0 ? 0 : 1;
            Pad.Mesh.Submit(Model,Index);
            if(!IsValid(Painter.Finish(Model,Index,Library.Foam,Library.Matte))){
                auto Flat=Painter.Tint(Model,Art.Basic,Index,Art.Pigment(Side<0 ? 0x45c4dc : 0xf6ad30));
                if(!IsValid(Flat))return false;
            }
        }
        return true;
    }
}

