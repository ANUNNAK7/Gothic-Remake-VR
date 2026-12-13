// Import art textures once per world; sessions may open and close independently.
class UVREaselTextures : UScriptWorldSubsystem
{
    UPROPERTY() UTextureRenderTarget2D Foam;
    UPROPERTY() UTextureRenderTarget2D Matte;
    UPROPERTY() UTexture2D Linen;
    UPROPERTY() UTexture2D Bristles;
    UPROPERTY() UTexture2D OilPigment;
    bool Attempted=false;

    void LoadTextures()
    {
        if (Attempted) return;
        Attempted=true;
        FString Dir=FPaths::ProjectContentDir()+"GothicVRPainting/";
        Linen=Rendering::ImportFileAsTexture2D(Dir+"Linen.png");
        Bristles=Rendering::ImportFileAsTexture2D(Dir+"OilBristles.png");
        OilPigment=Rendering::ImportFileAsTexture2D(Dir+"OilPigment.png");
    }
}

// Per-session rendering resources. All transforms are relative to the caller's
// tracked components. None of these display components participate in physics.
class UGothicVREaselArt : USceneComponent
{
    UPROPERTY() USceneComponent Board;
    UPROPERTY() USceneComponent Palette;
    UPROPERTY() USceneComponent Brush;
    UPROPERTY() UTextureRenderTarget2D Sheet;
    UPROPERTY() UTextureRenderTarget2D White;
    UPROPERTY() UTexture2D Bristles;
    UPROPERTY() UTexture2D OilPigment;
    UPROPERTY() UTextureRenderTarget2D HintSheet;
    UPROPERTY() UProceduralMeshComponent HintFace;
    UPROPERTY() UMaterialInterface Basic;
    UPROPERTY() UStaticMesh Sphere;
    UPROPERTY() TArray<USceneComponent> Visuals;
    UPROPERTY() UMaterialInstanceDynamic Nib;
    UPROPERTY() USceneComponent Handle;
    UPROPERTY() USceneComponent Ferrule;
    UPROPERTY() USceneComponent Tuft;
    UPROPERTY() UProceduralMeshComponent WideBrush;
    UPROPERTY() UProceduralMeshComponent Sponge;
    UPROPERTY() UMaterialInstanceDynamic WideTip;
    int WetRGB=0x34291e;
    UPROPERTY() bool Erasing=false;
    UPROPERTY() UTextureRenderTarget2D PickupTile;
    int Tool=0;
    UPROPERTY() UMaterialInstanceDynamic Mix;
    UPROPERTY() TArray<UMaterialInstanceDynamic> SampleWells;
    int PaletteGeneration=-1;
    UPROPERTY() USkinnedMeshComponent BrushHand;
    UPROPERTY() USkinnedMeshComponent PaletteHand;
    TArray<FVector2D> SwatchCentres;
    TArray<int> SwatchRGB;
    UPROPERTY() UProceduralMeshComponent ArtistBoard;
    float DepthSign=1;
    float Width=48;
    float Height=36;
    bool BridgeSketch=false;

    FLinearColor Pigment(int RGB)
    {
        FColor Color;Color.R=uint8((RGB>>16)&255);Color.G=uint8((RGB>>8)&255);
        Color.B=uint8(RGB&255);Color.A=255;
        return FLinearColor(Color);
    }

    UMaterialInstanceDynamic Shape(USceneComponent Parent,UStaticMesh Asset,FVector Position,FVector Size,int RGB)
    {
        auto Part=UStaticMeshComponent::Create(GetOwner());
        Visuals.Add(Part);
        Part.SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Part.SetGenerateOverlapEvents(false);
        Part.SetStaticMesh(Asset);Part.AttachToComponent(Parent,NAME_None,EAttachmentRule::KeepRelative);
        Part.SetRelativeLocation(Position);Part.SetRelativeScale3D(Size/100.0);
        auto Mat=Part.CreateDynamicMaterialInstance(0,Basic);
        if(IsValid(Mat)) Mat.SetVectorParameterValue(n"Color",Pigment(RGB));
        return Mat;
    }

    UProceduralMeshComponent Face(UTextureRenderTarget2D Image,float W,float H,bool ReaderFacesPositiveX=false)
    {
        auto Surface=UProceduralMeshComponent::Create(GetOwner());
        Visuals.Add(Surface);Surface.SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Surface.SetGenerateOverlapEvents(false);Surface.AttachToComponent(Board,NAME_None,EAttachmentRule::KeepRelative);
        TArray<FVector> V,N;TArray<int> I;TArray<FVector2D> UV,Empty;TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
        V.Add(FVector(0,-W/2,H/2));V.Add(FVector(0,W/2,H/2));
        V.Add(FVector(0,W/2,-H/2));V.Add(FVector(0,-W/2,-H/2));
        UV.Add(FVector2D(0,0));UV.Add(FVector2D(1,0));UV.Add(FVector2D(1,1));UV.Add(FVector2D(0,1));
        // On the bridge stand the artist looks toward local -X. Store the
        // brush's horizontal position in the same sense as the inventory image.
        if(BridgeSketch && !ReaderFacesPositiveX){
            UV[0]=FVector2D(1,0);UV[1]=FVector2D(0,0);UV[2]=FVector2D(0,1);UV[3]=FVector2D(1,1);
        }
        I.Add(0);I.Add(1);I.Add(2);I.Add(0);I.Add(2);I.Add(3);
        // The prompt's local +Y points to the reader's right. Reverse culling
        // for its side of the sheet while retaining that left-to-right UV order.
        if(ReaderFacesPositiveX){I[1]=2;I[2]=1;I[4]=3;I[5]=2;}
        for(int J=0;J<4;J++) N.Add(FVector(ReaderFacesPositiveX ? -1 : 1,0,0));
        if(!ReaderFacesPositiveX){
            // The two stand models expose opposite faces. Keep the same UV
            // at each world vertex, with outward shading normals on both.
            for(int J=0;J<4;J++){FVector P=V[J];FVector2D T=UV[J];V.Add(P);UV.Add(T);N.Add(FVector(-1,0,0));}
            I.Add(4);I.Add(6);I.Add(5);I.Add(4);I.Add(7);I.Add(6);
        }
        Surface.CreateMeshSection_LinearColor(0,V,I,N,UV,Empty,Empty,Empty,Colors,Tangents,false,false);
        if(!ReaderFacesPositiveX){
            auto Paper=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Props/Materials/M_PropsMat.M_PropsMat"));
            auto Flat=Cast<UTexture2D>(LoadObject(nullptr,"/Engine/EngineMaterials/DefaultNormal.DefaultNormal"));
            FLinearColor Matte(1,0.94f,0,1);
            auto ORM=Rendering::CreateRenderTarget2D(4,4,ETextureRenderTargetFormat(3),Matte);
            if(IsValid(Paper)&&IsValid(Flat)&&IsValid(ORM)){
                Rendering::ClearRenderTarget2D(ORM,Matte);
                auto Lit=Surface.CreateDynamicMaterialInstance(0,Paper);
                if(IsValid(Lit)){
                    Lit.SetTextureParameterValue(n"Normal",Flat);Lit.SetTextureParameterValue(n"ORM",ORM);
                    Lit.SetTextureParameterValue(n"Diffuse",Image);Surface.SetCastShadow(true);
                    return Surface;
                }
            }
        }
        auto Parent=Cast<UMaterialInterface>(LoadObject(nullptr,"/Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough"));
        auto Mat=Surface.CreateDynamicMaterialInstance(0,Parent);
        if(!IsValid(Mat))return nullptr;
        Mat.SetTextureParameterValue(n"SlateUI",Image);
        return Surface;
    }

    // Both tool frames follow the visible hands, including wrist roll.
    // Brush local X ends at the tip; the bristle sphere is centred 1.6 cm behind it.
    USceneComponent ToolFrame(USceneComponent Parent,FName Socket)
    {
        auto Frame=USceneComponent::Create(GetOwner());
        Visuals.Add(Frame);Frame.AttachToComponent(Parent,Socket,EAttachmentRule::KeepRelative);
        Frame.SetAbsolute(false,false,true);
        Frame.SetWorldScale3D(FVector::OneVector);
        return Frame;
    }
    double PadHeight(FName Bone,FVector Seat,FVector Along,FVector Top,double Radius)
    {
        FVector Delta=PaletteHand.GetSocketLocation(Bone)-Seat;
        if(Delta.DotProduct(Along)+Radius < -1.32)return 0;
        return Delta.DotProduct(Top)+Radius;
    }
    void AlignHands()
    {
        if(IsValid(BrushHand) && Tool==3){
            auto Hand=Cast<UPoseableMeshComponent>(BrushHand);
            if(IsValid(Hand) && IsValid(Hand.Owner)){
                auto Grip=UVRArtGripCache::GetOrCreate(Hand.Owner);
                if(IsValid(Grip))Grip.Align(Hand,Brush);
            }
        }else if(IsValid(BrushHand)){
            FVector Pinch=(BrushHand.GetSocketLocation(n"index_03_r")+BrushHand.GetSocketLocation(n"thumb_03_r"))*0.5;
            FVector D=(Pinch-BrushHand.GetSocketLocation(n"thumb_01_r")).GetSafeNormal();
            FVector Index=BrushHand.GetSocketLocation(n"index_01_r");
            FVector Side=BrushHand.GetSocketLocation(n"pinky_01_r")-Index;
            FVector Normal=(Index-BrushHand.GetSocketLocation(n"hand_r")).CrossProduct(Side);
            Normal=(Normal-D*Normal.DotProduct(D)).GetSafeNormal();
            if(D.SizeSquared()>0.9 && Normal.SizeSquared()>0.9){
                FVector Lateral=Normal.CrossProduct(D);
                if(Lateral.DotProduct(Side)<0)Lateral=-Lateral;
                FVector Direction=((D*0.78801075-Normal*0.61566148)*0.99756405+Lateral*0.06975647).GetSafeNormal();
                FVector Tip=Pinch+(D*0.80901699-Normal*0.58778525)*6;
                Brush.SetWorldLocationAndRotation(Tip-Direction*12,FRotator::MakeFromXZ(Direction,Normal));
            }
        }
        if(IsValid(PaletteHand)){
            FVector Wrist=PaletteHand.GetSocketLocation(n"hand_l");
            FVector Index=PaletteHand.GetSocketLocation(n"index_01_l");
            FVector Small=PaletteHand.GetSocketLocation(n"pinky_01_l");
            FVector Knuckles=(Index+Small)*0.5;
            FVector Along=(Knuckles-Wrist).GetSafeNormal();
            FVector Top=(Index-Wrist).CrossProduct(Small-Wrist).GetSafeNormal();
            if(Along.SizeSquared()<0.9 || Top.SizeSquared()<0.9)return;
            // Place the near rim on the distal palm. The working face extends
            // beyond the fingertips. Do not shift the whole board toward the wrist.
            FVector Seat=Wrist+(Knuckles-Wrist)*0.80;
            double PalmSpan=Index.Distance(Small);
            double Pad=Math::Clamp(PalmSpan*.16,.65,1.25);
            double Skin=Pad;
            Skin=Math::Max(Skin,PadHeight(n"thumb_02_l",Seat,Along,Top,Pad*.83));
            Skin=Math::Max(Skin,PadHeight(n"thumb_03_l",Seat,Along,Top,Pad*.78));
            Skin=Math::Max(Skin,PadHeight(n"index_02_l",Seat,Along,Top,Pad*.72));
            Skin=Math::Max(Skin,PadHeight(n"index_03_l",Seat,Along,Top,Pad*.66));
            Skin=Math::Max(Skin,PadHeight(n"middle_02_l",Seat,Along,Top,Pad*.74));
            Skin=Math::Max(Skin,PadHeight(n"middle_03_l",Seat,Along,Top,Pad*.66));
            Skin=Math::Max(Skin,PadHeight(n"ring_02_l",Seat,Along,Top,Pad*.70));
            Skin=Math::Max(Skin,PadHeight(n"ring_03_l",Seat,Along,Top,Pad*.62));
            Skin=Math::Max(Skin,PadHeight(n"pinky_02_l",Seat,Along,Top,Pad*.62));
            Skin=Math::Max(Skin,PadHeight(n"pinky_03_l",Seat,Along,Top,Pad*.55));
            // The sphere envelope sits above the skinned fingertip surface:
            // 2.59 mm on a 7.18 cm palm in the Build106 depth-pair capture.
            // Scale its correction with the avatar; leave a submillimetre seam.
            FVector Origin=Seat+Top*(Skin-PalmSpan*.034+.425);
            Palette.SetWorldLocationAndRotation(Origin,FRotator::MakeFromXZ(Along,Top));
        }
    }
    bool MakePalette()
    {
        auto Wood=Cast<UStaticMesh>(LoadObject(nullptr,"/Game/Assets/Environment/General/Decoration/SM_CuttingBoard_04.SM_CuttingBoard_04"));
        if(!IsValid(Wood))return false;
        auto Panel=UProceduralMeshComponent::Create(GetOwner());Visuals.Add(Panel);
        Panel.SetCollisionEnabled(ECollisionEnabled::NoCollision);Panel.SetGenerateOverlapEvents(false);
        Panel.AttachToComponent(Palette,NAME_None,EAttachmentRule::KeepRelative);
        auto Painter=UGothicVRPalettePainter::Get();
        if(!IsValid(Painter) || !Painter.Build(Panel,Wood.GetMaterial(0),Basic))return false;
        ArtistBoard=Panel;
        Mix=Painter.Well(Panel,Basic,5,Pigment(0xdfc79e));
        auto Store=UVRPaintingStorage::Get();
        if(IsValid(Store))PaletteGeneration=Store.GetPaintingGeneration();
        for(int Index=0;Index<5;Index++){
            int Color=IsValid(Store) ? Store.ReadPaletteSample(PaletteGeneration,Index) : -1;
            auto Well=Painter.Well(Panel,Basic,Index,Pigment(Color<0 ? 0x756048 : Color));
            if(!IsValid(Well))return false;
            SampleWells.Add(Well);
        }
        return true;
    }
    UFUNCTION(BlueprintCallable) int ReadSample(int Slot) const
    {
        auto Store=UVRPaintingStorage::Get();
        return IsValid(Store) ? Store.ReadPaletteSample(PaletteGeneration,Slot-1) : -1;
    }
    UFUNCTION(BlueprintCallable) bool SaveSample(int RGB)
    {
        auto Store=UVRPaintingStorage::Get();
        if(!IsValid(Store) || SampleWells.Num()!=5)return false;
        int Slot=Store.SavePaletteSample(PaletteGeneration,RGB);
        if(!SampleWells.IsValidIndex(Slot))return false;
        SampleWells[Slot].SetVectorParameterValue(n"Color",Pigment(RGB));
        return true;
    }
    UFUNCTION(BlueprintCallable)
    UGothicVREaselArt OpenArt(AActor Pawn,USceneComponent CanvasAnchor,USceneComponent Left,USceneComponent Right,bool Viewing,bool Stationary=false,bool Inventory=false)
    {
        if(!IsValid(Pawn))return nullptr;
        if(!Inventory && (!IsValid(CanvasAnchor)||CanvasAnchor.World!=Pawn.World))return nullptr;
        if(!Viewing && !Stationary && !Inventory && (!IsValid(Left)||!IsValid(Right)||Left.World!=Pawn.World||Right.World!=Pawn.World))return nullptr;
        AActor DisplayOwner=Pawn;
        if(!Inventory)DisplayOwner=CanvasAnchor.GetOwner();
        auto Art=UGothicVREaselArt::Create(DisplayOwner);
        if(!IsValid(Art))return nullptr;
        return Art.BuildArt(CanvasAnchor,Left,Right,Viewing,Stationary,Inventory);
    }
    // Rendering functions take their implicit world from the executing object.
    // Allocate the sheets on the component attached to this station or player.
    UGothicVREaselArt BuildArt(USceneComponent CanvasAnchor,USceneComponent Left,USceneComponent Right,bool Viewing,bool Stationary,bool Inventory)
    {
        auto Art=this;
        Art.BridgeSketch=!Viewing && !Inventory && IsValid(Cast<AVRBridgeSketchStand>(GetOwner()));
        if(!Inventory)Art.AttachToComponent(CanvasAnchor,NAME_None,EAttachmentRule::KeepRelative);
        Art.Board=Art;Art.Brush=Right;Art.Palette=Left;
        if(Viewing){Art.Width=24;Art.Height=18;Art.SetRelativeLocation(FVector(12,0,8));Art.SetRelativeRotation(FRotator(55,180,0));}
        FLinearColor Paper(0.91f,0.85f,0.71f,1);
        Art.Sheet=Rendering::CreateRenderTarget2D(1024,768,ETextureRenderTargetFormat(3),Paper);
        Art.White=Cast<UTextureRenderTarget2D>(Rendering::CreateRenderTarget2D(4,4,ETextureRenderTargetFormat(3),FLinearColor::White));
        if(!IsValid(Art.Sheet)||!IsValid(Art.White)){Art.CloseArt();return nullptr;}
        Rendering::ClearRenderTarget2D(Art.Sheet,Paper);Rendering::ClearRenderTarget2D(Art.White,FLinearColor::White);
        Art.PreparePaintTextures();
        if(Inventory)return Art;
        if(!IsValid(Art.Face(Art.Sheet,Art.Width,Art.Height))){Art.CloseArt();return nullptr;}
        if(Viewing || Stationary)return Art;
        Art.Basic=Cast<UMaterialInterface>(LoadObject(nullptr,"/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        Art.Sphere=Cast<UStaticMesh>(LoadObject(nullptr,"/Engine/BasicShapes/Sphere.Sphere"));
        if(!IsValid(Art.Sphere)||!IsValid(Art.Basic)){Art.CloseArt();return nullptr;}
        Art.BrushHand=Cast<USkinnedMeshComponent>(Right);Art.PaletteHand=Cast<USkinnedMeshComponent>(Left);
        if(IsValid(Art.BrushHand) && IsValid(Art.PaletteHand)){
            Art.Brush=Art.ToolFrame(Right,n"hand_r");Art.Palette=Art.ToolFrame(Left,n"hand_l");
            Art.AlignHands();
        }else{Art.BrushHand=nullptr;Art.PaletteHand=nullptr;}
        // Keep the opening side for the entire stroke, including penetration.
        auto Camera=Gameplay::GetPlayerCameraManager(0);
        FVector Eye=IsValid(Camera) ? Camera.CameraLocation : Right.WorldLocation;
        Art.DepthSign=(Eye-Art.Board.WorldLocation).DotProduct(Art.Board.ForwardVector)<0 ? -1 : 1;
        Art.Shape(Art.Brush,Art.Sphere,FVector(1,0,0),FVector(16,1,1),0x83582f);
        Art.Handle=Art.Visuals.Last();
        Art.Shape(Art.Brush,Art.Sphere,FVector(8.2,0,0),FVector(3,1.1,1.1),0xb0a18a);
        Art.Ferrule=Art.Visuals.Last();
        Art.Nib=Art.Shape(Art.Brush,Art.Sphere,FVector(10.4,0,0),FVector(3.2,1,1),0x34291e);
        Art.Tuft=Art.Visuals.Last();
        if(!Art.MakePalette()){Art.CloseArt();return nullptr;}
        if(!IsValid(Art.Mix)||!IsValid(Art.Nib)){Art.CloseArt();return nullptr;}
        return Art;
    }

    // Both models belong to the easel. Build each on its first selection only.
    UProceduralMeshComponent NewArtModel()
    {
        auto Model=UProceduralMeshComponent::Create(GetOwner());
        if(!IsValid(Model))return nullptr;
        Visuals.Add(Model);
        Model.SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Model.SetGenerateOverlapEvents(false);
        Model.AttachToComponent(Brush,NAME_None,EAttachmentRule::KeepRelative);
        Model.SetCastShadow(true);
        return Model;
    }

    UFUNCTION(BlueprintCallable)
    bool SelectArtTool(int Choice)
    {
        if(Choice<0 || Choice>3 || !IsValid(Brush) || !IsValid(Handle) || !IsValid(Ferrule) || !IsValid(Tuft))return false;
        if(Choice==1 && !IsValid(WideBrush)){
            WideBrush=NewArtModel();
            if(!IsValid(WideBrush))return false;
            WideTip=GothicVRPaintTools::BuildBrush(this,WideBrush);
            if(!IsValid(WideTip))return false;
        }
        if(Choice==3 && !IsValid(Sponge)){
            Sponge=NewArtModel();
            if(!IsValid(Sponge) || !GothicVRPaintTools::BuildSponge(this,Sponge))return false;
        }
        if(IsValid(WideBrush))WideBrush.SetVisibility(Choice==1);
        if(IsValid(Sponge))Sponge.SetVisibility(Choice==3);
        bool Round=Choice==0 || Choice==2;
        Handle.SetVisibility(Round);Ferrule.SetVisibility(Round);Tuft.SetVisibility(Round);
        if(Round){
            double R=Choice==2 ? .26 : 1.0;
            Tuft.SetRelativeScale3D(FVector(3.2,R,R)/100.0);
            double Collar=Choice==2 ? .65 : 1.1;
            Ferrule.SetRelativeScale3D(FVector(3,Collar,Collar)/100.0);
        }
        Tool=Choice;Erasing=false;
        return true;
    }

    // Art.open supplies the complete set synchronously, before the first contact.
    UFUNCTION(BlueprintCallable)
    bool AddSwatch(float U,float V,int RGB)
    {
        if(!IsValid(ArtistBoard) || SwatchCentres.Num()>=18)return false;
        SwatchCentres.Add(FVector2D(12+(0.5-V)*19,(U-0.5)*20));
        SwatchRGB.Add(RGB);
        if(SwatchCentres.Num()<18)return true;
        auto Painter=UGothicVRPalettePainter::Get();
        return IsValid(Painter) && Painter.Paints(this,ArtistBoard,SwatchRGB);
    }
    UFUNCTION(BlueprintCallable)
    void SetPigments(int BrushRGB,int MixRGB)
    {
        WetRGB=BrushRGB;
        if(IsValid(WideTip))WideTip.SetVectorParameterValue(n"Color",Pigment(BrushRGB));
        if(IsValid(Nib))Nib.SetVectorParameterValue(n"Color",Pigment(BrushRGB));
        if(IsValid(Mix))Mix.SetVectorParameterValue(n"Color",Pigment(MixRGB));
    }
    UFUNCTION(BlueprintCallable)
    FVector ArtContact(bool OnPalette)
    {
        if(!IsValid(Brush)||!IsValid(Board)||!IsValid(Palette))return FVector(0,0,99999);
        if(OnPalette)AlignHands();
        FVector Tip=Brush.WorldTransform.TransformPosition(FVector(12,0,0));
        if(Tool==3){
            if(OnPalette || !IsValid(Sponge))return FVector(0,0,99999);
            FVector Outward=Board.ForwardVector*DepthSign;
            double Facing=Sponge.ForwardVector.DotProduct(Outward);
            if(Math::Abs(Facing)<.20)return FVector(0,0,99999);
            Erasing=Facing>0;
            Tip=GothicVRPaintTools::SpongeContact(Sponge,Outward,Erasing);
        }
        if(OnPalette){
            FVector P=Palette.WorldTransform.InverseTransformPosition(Tip);
            double PaintTop=0.425;
            for(auto C:SwatchCentres){
                double X=(P.X-C.X)/1.275,Y=(P.Y-C.Y)/1.4;
                double R=X*X+Y*Y;
                if(R<=1){PaintTop=GothicVRPaletteBoard::OilTop(X,Y,C.Y*0.65+(C.X-15.0)*0.7);break;}
            }
            double XMix=(P.X-6.7)/2.1,YMix=P.Y/4.25;
            double RMix=XMix*XMix+YMix*YMix;
            if(RMix<=1)PaintTop=.425+.32*Math::Sqrt(1.0-RMix);
            double ButtonY=Math::Abs(P.Y)-7.0;
            double RClear=((P.X-6.7)*(P.X-6.7)+ButtonY*ButtonY)/(1.45*1.45);
            if(RClear<=1)PaintTop=.42+.41*Math::Sqrt(1.0-RClear);
            for(int Slot=0;Slot<5;Slot++){
                double Y=P.Y-(-7.6+3.8*Slot);
                double R=((P.X-2.5)*(P.X-2.5)+Y*Y)/(1.2*1.2);
                if(R<=1){PaintTop=.52+.20*Math::Sqrt(Math::Max(0.0,1.0-R*1.44/1.2544));break;}
            }
            return FVector(0.5+P.Y/20,0.5-(P.X-12)/19,P.Z-PaintTop);
        }
        FVector P=Board.WorldTransform.InverseTransformPosition(Tip);
        double U=0.5+P.Y/Width;
        return FVector(BridgeSketch ? 1.0-U : U,0.5-P.Z/Height,DepthSign*(Tip-Board.WorldLocation).DotProduct(Board.ForwardVector));
    }

    void PreparePaintTextures()
    {
        auto Library=UVREaselTextures::Get();
        if (!IsValid(Library)) return;
        Library.LoadTextures();
        Bristles=Library.Bristles;
        OilPigment=Library.OilPigment;
        if (!IsValid(Library.Linen)) return;
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
        if (IsValid(C)) C.DrawTexture(Library.Linen,FVector2D(),Size,FVector2D(),FVector2D(1,1),FLinearColor::White,EBlendMode(0),0.0f,FVector2D(.5,.5));
        Rendering::EndDrawCanvasToRenderTarget(Ctx);
    }

    void OilStamp(UCanvas C,FVector2D A,FVector2D B,float MarkWidth,int RGB,int Band,int Load)
    {
        FVector2D D=B-A;
        float Len=float(D.Size())+MarkWidth*.76f;
        FVector2D PixelSize(Len,MarkWidth);
        FVector2D Corner=(A+B)/2-PixelSize/2;
        float RotationDegrees=float(Math::RadiansToDegrees(Math::Atan2(D.Y,D.X)));
        FLinearColor Color=Pigment(RGB);
        UTexture Texture=Bristles;
        FVector2D UV(0,float(Band)/16.0f), UVSize(1,1.0f/16.0f);
        if(Load>=0)
        {
            float Fill=float(Load)/255.0f;
            Color.A=.12f+.88f*Fill;
            if(IsValid(OilPigment))
            {
                // Eight impressions interpolate the loss of pigment along the bristles.
                int Column=Math::Min(7,Load>>5);
                Texture=OilPigment;
                UV.X=float(Column)/8.0f;
                UVSize.X=1.0f/8.0f;
            }
        }
        if(!IsValid(Texture)) {Texture=White;UV=FVector2D();UVSize=FVector2D(1,1);}
        if(IsValid(Texture))
            C.DrawTexture(Texture,Corner,PixelSize,UV,UVSize,Color,EBlendMode(2),RotationDegrees,FVector2D(.5,.5));
    }

    float OilWidth(int Pressure,int Marker)
    {
        if(Marker==119)return 29.0f+2.6f*float(Pressure);
        if(Marker==120)return 1.5f+.22f*float(Pressure);
        return 2.4f+1.56f*float(Pressure);
    }

    void OilStroke(UCanvas C,FVector2D A,FVector2D B,int W0,int W1,int RGB,int Load=-1,int Marker=0)
    {
        FVector2D Travel=B-A;
        float Thick=OilWidth(Math::Max(W0,W1),Marker);
        float Thin=OilWidth(Math::Min(W0,W1),Marker);
        int Band=15;
        if(Travel.Size()>=1 && W0!=W1)
            Band=Math::Clamp(int(16.0f*Thin/Thick+0.5f)-1,0,14);
        if(Load>=0) Thick*=.82f+.39f*float(Load)/255.0f;
        if(W0>W1)OilStamp(C,B,A,Thick,RGB,Band,Load);
        else OilStamp(C,A,B,Thick,RGB,Band,Load);
    }

    void BristleHighlight(UCanvas Canvas,FVector2D Start,FVector2D End,int W0,int W1,int RGB,int PigmentLoad)
    {
        // A narrow second deposit follows the central bristle bundle.
        OilStamp(Canvas,Start,End,1.5f,RGB,12,PigmentLoad);
    }

    // Sample the exact linen coordinates on erase. For a drag, composite a
    // small snapshot of the previous contact with a softer outer edge.
    void PadPrint(UCanvas C,FVector2D Centre,double Radius,bool Drag)
    {
        UTexture Source;
        if(Drag)Source=PickupTile;
        else{
            auto Library=UVREaselTextures::Get();
            if(IsValid(Library))Source=Library.Linen;
        }
        bool Plain=!IsValid(Source);
        if(Plain)Source=White;
        FLinearColor Ink=Plain ? FLinearColor(.91f,.85f,.71f,1) : FLinearColor::White;
        for(int I=-6;I<=6;I++){
            double T=double(I)/6.5;
            double Half=Radius*Math::Sqrt(1.0-T*T);
            FVector2D Span(Half*2,Radius/6.5);
            FVector2D Start=Centre+FVector2D(0,T*Radius)-Span/2;
            FVector2D UV(Start.X/1024,Start.Y/768),Extent(Span.X/1024,Span.Y/768);
            if(Drag){
                UV=FVector2D(.5,.5)+(Start-Centre)/64;
                Extent=Span/64;
                Ink.A=.69f-.36f*float(T*T);
            }
            C.DrawTexture(Source,Start,Span,UV,Extent,Ink,Drag ? EBlendMode(2) : EBlendMode(0),0.0f,FVector2D(.5,.5));
        }
    }

    // One 64x64 GPU tile per art session, allocated only on first drag.
    // Never sample the sheet while drawing to it or read pixels back to CPU.
    bool LiftPigment(FVector2D Centre)
    {
        if(!IsValid(PickupTile))
            PickupTile=Rendering::CreateRenderTarget2D(64,64,ETextureRenderTargetFormat(3),FLinearColor::White);
        if(!IsValid(PickupTile))return false;
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(PickupTile,C,Size,Ctx);
        bool OK=IsValid(C);
        if(OK){
            FVector2D UV((Centre.X-32)/1024,(Centre.Y-32)/768);
            C.DrawTexture(Sheet,FVector2D(),Size,UV,FVector2D(64.0/1024,64.0/768),FLinearColor::White,EBlendMode(0),0.0f,FVector2D(.5,.5));
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);
        return OK;
    }

    UFUNCTION(BlueprintCallable)
    bool PaintBatch(FString Data)
    {
        if(!IsValid(Sheet) || !IsValid(White) || ((Data.Len()%18)!=0) || (Data.Len()>(18*256)))return false;
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
        bool OK=IsValid(C);
        for(int J=0;OK && J<Data.Len();J+=18){
            int Marker=Data[J];
            bool Loaded=GothicVRPaintCode::IsLoadedOil(Marker);
            if (Loaded || (Marker>=71 && Marker<=86))
            {
                int W1=GothicVRPaintCode::Field(Data,J+1,1), Oil=GothicVRPaintCode::Field(Data,J+2,6);
                int Digits=Loaded ? 4 : 5;
                int Radix=Loaded ? 32 : 16;
                int Start=GothicVRPaintCode::Field(Data,J+8,Digits,Radix);
                int End=GothicVRPaintCode::Field(Data,J+8+Digits,Digits,Radix);
                int Load=Loaded ? GothicVRPaintCode::Field(Data,J+16,2) : -1;
                if (W1<0 || Oil<0 || Start<0 || End<0 || (Loaded && Load<0)) {OK=false;break;}
                bool Raised=GothicVRPaintCode::IsBristledOil(Marker);
                int W0=Raised ? (Marker==58 ? 15 : Marker-33) : Loaded ? Marker-103 : Marker-71;
                FVector2D A(Start>>10,(Start&1023)*767.0/1023.0),B(End>>10,(End&1023)*767.0/1023.0);
                if(Marker==121 || Marker==122){
                    bool Drag=Marker==121;
                    int Count=Math::Min(32,1+int((B-A).Size()/12.0));
                    FVector2D Step=(B-A)/double(Count);
                    for(int K=Drag ? 1 : 0;K<=Count;K++){
                        FVector2D Centre=A+Step*double(K);
                        if(Drag){
                            Rendering::EndDrawCanvasToRenderTarget(Ctx);
                            if(!LiftPigment(Centre-Step))return false;
                            Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
                            if(!IsValid(C)){OK=false;break;}
                        }
                        PadPrint(C,Centre,17.0+W1,Drag);
                    }
                    continue;
                }
                if(Marker==119 || Marker==120){W0=Load>>4;Load=(Load&15)*17;}
                OilStroke(C,A,B,W0,W1,Oil,Load,Marker);
                if(Raised || Marker==119 || Marker==120)BristleHighlight(C,A,B,W0,W1,Oil,Load);
                continue;
            }
            int RGB=GothicVRPaintCode::Field(Data,J,6),X=GothicVRPaintCode::Field(Data,J+6,3),Y=GothicVRPaintCode::Field(Data,J+9,3);
            int U=GothicVRPaintCode::Field(Data,J+12,3),V=GothicVRPaintCode::Field(Data,J+15,3);
            if(RGB<0||X<0||Y<0||U<0||V<0){OK=false;break;}
            FVector2D A(X*1023.0/4095.0,Y*767.0/4095.0), B(U*1023.0/4095.0,V*767.0/4095.0);
            FVector2D D=B-A;float Len=float(D.Size())+3;
            C.DrawTexture(White,(A+B)/2-FVector2D(Len/2,1.5),FVector2D(Len,3),FVector2D(),FVector2D(1,1),Pigment(RGB),EBlendMode(0),Math::RadiansToDegrees(Math::Atan2(D.Y,D.X)),FVector2D(.5,.5));
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);return OK;
    }
    UFUNCTION(BlueprintCallable)
    void SetArtHint(bool Visible,bool Editing,bool HandsBusy=false)
    {
        if(!Visible){if(IsValid(HintFace))HintFace.SetVisibility(false);return;}
        if(!IsValid(Board))return;
        FLinearColor Back(.006f,.004f,.003f,.86f);
        if(!IsValid(HintSheet))HintSheet=Rendering::CreateRenderTarget2D(768,64,ETextureRenderTargetFormat(3),Back);
        if(!IsValid(HintSheet))return;
        if(!IsValid(HintFace)){
            HintFace=Face(HintSheet,30,2.50f,true);
            if(!IsValid(HintFace))return;
            HintFace.SetCastShadow(false);
        }
        auto Font=Cast<UFont>(LoadObject(nullptr,"/Game/UI/Fonts/NotoSerif-Regular_Font.NotoSerif-Regular_Font"));
        if(!IsValid(Font))Font=Cast<UFont>(LoadObject(nullptr,"/Engine/EngineFonts/Roboto.Roboto"));
        if(!IsValid(Font))return;
        FText Caption=Editing?
            GothicVRPortablePipe::PortableText("easel.finish",
                "Right trigger – next tool  /  A – finish","Правый курок – сменить инструмент  /  A – закончить",
                "Rechter Trigger – Werkzeug wechseln  /  A – fertig","Prawy spust – zmień narzędzie  /  A – zakończ",
                "Gatillo derecho – cambiar herramienta  /  A – terminar"):
            GothicVRPortablePipe::PortableText("easel.focus","A: Paint  /  Hold A: Pack","A: Рисовать  /  Удерживать A: Забрать","A: Malen  /  A halten: Einpacken","A: Maluj  /  Przytrzymaj A: Zabierz","A: Pintar  /  Mantén A: Recoger");
        if(HandsBusy && !Editing)Caption=GothicVRPortablePipe::PortableText("easel.hands",
            "Free hands to paint  /  Hold A: Pack","Для рисования освободите руки  /  Удерживать A: Забрать",
            "Hände zum Malen frei machen  /  A halten: Einpacken","Uwolnij ręce, by malować  /  Przytrzymaj A: Zabierz",
            "Libera las manos para pintar  /  Mantén A: Recoger");
        Rendering::ClearRenderTarget2D(HintSheet,Back);
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(HintSheet,C,Size,Ctx);
        if(IsValid(C)){
            auto Words=Caption.ToString();
            auto SizeAtOne=C.ClippedTextSize(Font,Words,FVector2D(1,1));
            double Scale=Math::Min(2.0,Math::Min(714.0/Math::Max(1.0,SizeAtOne.X),43.0/Math::Max(1.0,SizeAtOne.Y)));
            auto Trim=Cast<UTexture2D>(LoadObject(nullptr,"/Game/UI/Textures/ManagementUI/Inventory/T_TooltipTitleLine.T_TooltipTitleLine"));
            if(IsValid(Trim))C.DrawTexture(Trim,FVector2D(26,52),FVector2D(716,11),FVector2D(),FVector2D(1,1),FLinearColor(.24f,.13f,.06f,1),EBlendMode(2),0,FVector2D());
            C.DrawText(Font,Words,FVector2D(384,29),FVector2D(Scale,Scale),FLinearColor(.38f,.32f,.24f,1),0,FLinearColor::Black,FVector2D(1,1),true,true,false,FLinearColor::Black);
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);HintFace.SetVisibility(true);
    }
    UFUNCTION(BlueprintCallable)
    void ParkArt()
    {
        Handle=nullptr;Ferrule=nullptr;Tuft=nullptr;WideBrush=nullptr;Sponge=nullptr;WideTip=nullptr;PickupTile=nullptr;
        SampleWells.Empty();PaletteGeneration=-1;
        ArtistBoard=nullptr;SwatchCentres.Empty();SwatchRGB.Empty();
        for(int I=Visuals.Num()-1;I>=1;I--){auto Part=Visuals[I];if(IsValid(Part))Part.DestroyComponent(Part);Visuals.RemoveAt(I);}
        BrushHand=nullptr;PaletteHand=nullptr;
        Brush=nullptr;Palette=nullptr;Mix=nullptr;Nib=nullptr;HintFace=nullptr;HintSheet=nullptr;
    }
    UFUNCTION(BlueprintCallable)
    void CloseArt()
    {
        Handle=nullptr;Ferrule=nullptr;Tuft=nullptr;WideBrush=nullptr;Sponge=nullptr;WideTip=nullptr;PickupTile=nullptr;
        SampleWells.Empty();PaletteGeneration=-1;
        ArtistBoard=nullptr;SwatchCentres.Empty();SwatchRGB.Empty();
        BrushHand=nullptr;PaletteHand=nullptr;
        for(auto Part : Visuals){if(IsValid(Part))Part.DestroyComponent(Part);}
        Visuals.Empty();Sheet=nullptr;White=nullptr;Bristles=nullptr;OilPigment=nullptr;Board=nullptr;Palette=nullptr;Brush=nullptr;
        DestroyComponent(this);
    }
}

// One world-space prompt for the player. It can be drawn before opening a
// canvas or loading a saved drawing. Paint the text only when the action changes.
struct FVREaselPrompt
{
    UPROPERTY() AVRPlacedEasel Target;
    UPROPERTY() USceneComponent Anchor;
    UPROPERTY() UGothicVREaselArt Label;
    bool Editing=false;
    bool HandsBusy=false;
    int Shown=-1;
    float Until=-1;
}
namespace GothicVREaselPrompt
{
    void Hide(FVREaselPrompt& State)
    {
        if(State.Shown>=0 && IsValid(State.Label))State.Label.SetArtHint(false,false);
        State.Shown=-1;State.Target=nullptr;State.Anchor=nullptr;
    }
    void Tick(AGothicVRRuntime VR,FVREaselPrompt& State)
    {
        if(!IsValid(State.Target) || !IsValid(State.Target.Drawing) || State.Until<VR.GetGameTimeSinceCreation() ||
           State.Target.World!=VR.World || !IsValid(VR.Hero.m_FollowCamera)) {
            if(State.Shown>=0 || State.Target!=nullptr)Hide(State);
            return;
        }
        auto Target=State.Target;
        if(!IsValid(State.Anchor) || State.Anchor.Owner!=Target)
            State.Anchor=GothicVRExtraStations::CanvasAnchor(Target);
        if(!IsValid(State.Anchor)){Hide(State);return;}
        auto Center=State.Anchor.WorldLocation;
        auto Eye=VR.Hero.m_FollowCamera.WorldLocation;
        if(Eye.Distance(Center)>370){Hide(State);return;}
        if(!IsValid(State.Label)){
            State.Label=UGothicVREaselArt::Create(VR);
            State.Label.Board=State.Label;
        }
        auto Label=State.Label;
        int Mode=State.Editing ? 1 : (State.HandsBusy ? 2 : 0);
        if(State.Shown!=Mode){
            Label.SetArtHint(true,State.Editing,State.HandsBusy);
            if(!IsValid(Label.HintFace))return;
            State.Shown=Mode;
        }
        // Move toward the observer, clear of the wooden frame on either side.
        auto Top=Center+FVector(0,0,25);
        auto Toward=(Eye-Top).GetSafeNormal();
        Label.SetWorldLocationAndRotation(Top+Toward*12,(-Toward).Rotation());
    }
}
