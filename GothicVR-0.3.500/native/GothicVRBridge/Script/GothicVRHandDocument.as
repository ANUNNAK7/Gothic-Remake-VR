// Physical inventory reader. Pages and ink belong to one inventory entry.
class UItWr_VRInkedSheet : UItWr_VRPainting
{
    default m_UniqueName=n"ItWr_VRInkedSheet";
}

struct FVRReadLine
{
    FString Text;
    UPROPERTY() UTexture2D Image;
    FVector2D UVStart;
    FVector2D UVSize=FVector2D(1,1);
    FVector2D PrintedSize;
    int Page=0;
    float Top=0;
    bool Heading=false;
}

// The legacy Canvas scales a bitmap drawn at the font's point size. Keep a world-owned
// copy at print resolution so opening another note can reuse the same cached glyphs.
class UGothicVRPaperFonts : UScriptWorldSubsystem
{
    UPROPERTY() UFont PrintFont;
    UPROPERTY() UFont FineFont;
    UFont ForFinePrint(UFont Source)
    {
        if(!IsValid(FineFont)){
            FineFont=Cast<UFont>(NewObject(this,UFont::StaticClass(),n"FinePaperPrint",true,Source));
            if(IsValid(FineFont))FineFont.LegacyFontSize=96;
        }
        return IsValid(FineFont) ? FineFont : Source;
    }
    UFont ForSheet(UFont Source)
    {
        if(!IsValid(PrintFont)){
            PrintFont=Cast<UFont>(NewObject(this,UFont::StaticClass(),n"PaperPrint",true,Source));
            if(IsValid(PrintFont))PrintFont.LegacyFontSize=60;
        }
        return IsValid(PrintFont) ? PrintFont : Source;
    }
}

class UGothicVRHandDocument : UObject
{
    UPROPERTY() AGothicCharacter Player;
    UPROPERTY() UInventorySlotData Entry;
    UPROPERTY() TSubclassOf<UItemDefinition> Type;
    UPROPERTY() UDocument Original;
    UPROPERTY() bool InventoryChart=false;
    UPROPERTY() UTextureRenderTarget2D Sheet;
    UPROPERTY() UProceduralMeshComponent PageSurface;
    FVRBookLeaf BookLeaf;
    UPROPERTY() UStaticMesh StockCoverMesh;
    UPROPERTY() bool Closed=false;
    UPROPERTY() double ClosedHalfWidth=6.5;
    UPROPERTY() double ClosedTop=2.0;
    UPROPERTY() double PaperBase=-.14;
    void SelectBinding(FString Item)
    {
        StockCoverMesh=GothicVRStockCover::Find(Item);
        if(!IsValid(StockCoverMesh))StockCoverMesh=GothicVRStockCover::Find("ItWr_Book_Arcanum");
        if(!IsValid(StockCoverMesh))return;
        auto Span=StockCoverMesh.GetBoundingBox().GetExtent()*2;
        double Low=Math::Min(Span.X,Math::Min(Span.Y,Span.Z));
        double High=Math::Max(Span.X,Math::Max(Span.Y,Span.Z));
        if(High<.01 || Low<.01 || Low>High*.43){StockCoverMesh=nullptr;return;}
        // A closed stack divides between the left and right page blocks.
        PaperBase=.80-Math::Clamp(9.0*Low/High,.44,2.8);
        ClosedHalfWidth=9.3*(Span.X+Span.Y+Span.Z-Low-High)/High;
        ClosedTop=PaperBase-.49+18.6*Low/High-GothicVRStockCover::SupportInset(StockCoverMesh);
        Closed=true;
    }
    // Attachment is to the posed wrist, not the controller root. The finger
    // knuckles define the palmar plane and the printed top points distally.
    UFUNCTION(BlueprintCallable) bool FitBookPalm(USceneComponent Carrier,USkinnedMeshComponent Hand,FName WristName,FName IndexName,FName PinkyName)
    {
        if(!Book || !IsValid(Carrier) || !IsValid(Hand) || !Hand.DoesSocketExist(WristName) ||
           !Hand.DoesSocketExist(IndexName) || !Hand.DoesSocketExist(PinkyName))return false;
        FVector Wrist=Hand.GetSocketLocation(WristName);
        FVector Index=Hand.GetSocketLocation(IndexName),Pinky=Hand.GetSocketLocation(PinkyName);
        FVector LongAxis=(Index+Pinky)*0.5-Wrist;
        FVector Across=(Index-Wrist).CrossProduct(Pinky-Wrist);
        if(LongAxis.SizeSquared()<1 || Across.SizeSquared()<1)return false;
        FVector Palmar=Across.GetSafeNormal(),South=-LongAxis.GetSafeNormal();
        FVector East=South.CrossProduct(Palmar).GetSafeNormal();
        auto Angle=FRotator::MakeFromXZ(East,Palmar);
        // Midway along the metacarpals, displaced toward the palmar pad.
        // The central skin sits 1.578 cm above the metacarpal plane on the stock hand.
        // Scale that depth with the actual breadth for other posed meshes.
        double Pad=Math::Clamp(Index.Distance(Pinky)*0.22,0.75,1.65);
        FVector Seat=Wrist+LongAxis*0.55+Palmar*Pad;
        FTransform Fit(Angle,FVector::ZeroVector,FVector(2,2,2));
        // Support the last 4.6 cm of the spine on the same pad, open or closed.
        Fit.Location=Seat-Fit.TransformPosition(FVector(-0.15,7.0,PaperBase-0.49));
        Carrier.AttachToComponent(Hand,WristName,EAttachmentRule::KeepWorld);
        if(Carrier.GetAttachParent()!=Hand || Carrier.GetAttachSocketName()!=WristName)return false;
        Carrier.SetWorldTransform(Fit);
        return true;
    }
    UFUNCTION(BlueprintCallable) bool FitStockCover(UStaticMeshComponent Component,bool Reverse)
    {
        return GothicVRStockCover::Fit(StockCoverMesh,Component,Reverse,PaperBase,Closed);
    }
    UFUNCTION(BlueprintCallable) void SetVRPageDrag(float Amount)
    {
        if(Book && IsValid(PageSurface))BookLeaf.Bend(PageSurface,Amount);
    }
    UPROPERTY() UGothicVREaselArt Painting;
    UPROPERTY() UFont Font;
    UPROPERTY() UFont RasterFont;
    bool WideImages=false;
    float Density=1;
    UPROPERTY() TArray<FVRReadLine> Lines;
    EInventoryTypes Container;
    int Id=-1;
    int Generation=-1;
    int Spread=0;
    UPROPERTY() int Pages=1;
    int PageWidth=1280;
    UFUNCTION(BlueprintCallable) FVector PaperUVAt(float X,float Y) const
    {
        float U=(X+13.5f)/26.7f, V=(Y+9)/18;
        if(U<0 || U>1 || V<0 || V>1)return FVector(-1,-1,-1000);
        return FVector(U,V,HeightAt(U));
    }
    float HeightAt(float U) const
    {
        if(!Book)return .80f;
        float D=Math::Abs(U-.5f)*2;
        return .80f+.52f*Math::Sin(D*PI);
    }
    UFUNCTION(BlueprintCallable) bool BuildPaperSurface(UProceduralMeshComponent Surface)
    {
        if(!IsValid(Surface))return false;
        TArray<FVector> V,N,B,BN;
        TArray<FVector2D> UV,BackUV,Empty;
        TArray<int> Idx,Back;
        TArray<FLinearColor> Colors;
        TArray<FProcMeshTangent> Tangents;
        for(int I=0;I<=20;I++){
            float U=float(I)/20;
            for(int J=0;J<2;J++){
                float Z=HeightAt(U);
                V.Add(FVector(-13.5+26.7*U,-9+18*J,Z));
                N.Add(FVector(-(HeightAt(U+.001f)-HeightAt(U-.001f))/.0534f,0,1).GetSafeNormal());
                UV.Add(FVector2D(U,J));BackUV.Add(FVector2D(U,J));
                B.Add(FVector(-13.5+26.7*U,-9+18*J,Book ? PaperBase : .778));BN.Add(FVector(0,0,-1));
            }
            if(I>0){int A=2*(I-1);Idx.Add(A);Idx.Add(A+1);Idx.Add(A+2);Idx.Add(A+2);Idx.Add(A+1);Idx.Add(A+3);}
        }
        Surface.CreateMeshSection_LinearColor(0,V,Idx,N,UV,Empty,Empty,Empty,Colors,Tangents,false,false);
        for(int K=0;K<Idx.Num();K+=3){Back.Add(Idx[K+1]);Back.Add(Idx[K]);Back.Add(Idx[K+2]);}
        if(Book){
            for(int I=0;I<20;I++){
                for(int J=0;J<2;J++){int A=2*I+J,C=A+2,Base=B.Num();
                    FVector BottomA=B[A],BottomC=B[C];
                    B.Add(BottomA);B.Add(BottomC);B.Add(V[A]);B.Add(V[C]);
                    double U0=0.05*double(I),U1=U0+0.05;
                    BackUV.Add(FVector2D(U0,0.98));BackUV.Add(FVector2D(U1,0.98));
                    BackUV.Add(FVector2D(U0,0.02));BackUV.Add(FVector2D(U1,0.02));
                    for(int K=0;K<4;K++)BN.Add(FVector(0,J==0 ? -1 : 1,0));
                    Back.Add(Base);Back.Add(Base+(J==0 ? 2 : 1));Back.Add(Base+(J==0 ? 1 : 2));
                    Back.Add(Base+2);Back.Add(Base+(J==0 ? 3 : 1));Back.Add(Base+(J==0 ? 1 : 3));
                }
            }
            for(int Edge=0;Edge<2;Edge++){int A=Edge*40,Base=B.Num();
                FVector BottomA=B[A],BottomB=B[A+1];
                B.Add(BottomA);B.Add(BottomB);B.Add(V[A]);B.Add(V[A+1]);
                BackUV.Add(FVector2D(0.04,0.98));BackUV.Add(FVector2D(0.96,0.98));
                BackUV.Add(FVector2D(0.04,0.02));BackUV.Add(FVector2D(0.96,0.02));
                for(int K=0;K<4;K++)BN.Add(FVector(Edge==0 ? -1 : 1,0,0));
                Back.Add(Base);Back.Add(Base+(Edge==0 ? 1 : 2));Back.Add(Base+(Edge==0 ? 2 : 1));
                Back.Add(Base+2);Back.Add(Base+(Edge==0 ? 1 : 3));Back.Add(Base+(Edge==0 ? 3 : 1));
            }
        }
        Surface.CreateMeshSection_LinearColor(1,B,Back,BN,BackUV,Empty,Empty,Empty,Colors,Tangents,false,false);
        if(Book){
            PageSurface=Surface;
            BookLeaf.Capture(Surface,V,N,UV,Idx);
            GothicVRBookBinding::Build(Surface,PaperBase);
        }
        return Surface.GetNumSections()==(Book ? 4 : 2);
    }

    UFUNCTION(BlueprintCallable) bool ApplyBookEdge(UProceduralMeshComponent Surface)
    {
        auto Library=UGothicVRBookEdges::Get();
        return Book && IsValid(Surface) && IsValid(Library) && Library.Apply(Surface);
    }

    // Older ink is stored in normalized coordinates of the original landscape pages.
    // Keep that typesetting for previously annotated copies when their save has no portrait marker.
    bool PortraitPaper=false;
    UFUNCTION(BlueprintCallable) FVector HeldSheetScale() const
    {
        if(IsValid(Painting) || InventoryChart || Book)return FVector(2,2,2);
        // Keep the same physical quill contact and pressure band along the normal.
        if(PortraitPaper)return FVector(23.4/26.7,32.76/18.0,2);
        return FVector(1.25,1.25,2);
    }

    float LineScale=1;
    float CursorY=64;
    UPROPERTY() bool Book=false;
    bool Blank=false;
    UPROPERTY() bool Ready=false;
    UPROPERTY() bool Failed=false;
    UPROPERTY() bool Visible=false;
    bool Notified=false;
    UPROPERTY() bool Closing=false;
    FString PaintData;
    UPROPERTY() int PaintOffset=0;
    FString FirstInk;
    int FirstColor=0;

    int Count() const
    {
        if(!IsValid(Player)) return 0;
        auto Bag=DataModule::GetContainerDataModule(Player);
        if(IsValid(Bag))
            for(const auto& Row:Bag.GetItemsInConst(Container))
                if(Row.m_Id==Id && Row.m_SlotData.m_ItemDefinition==Type) return Row.m_SlotData.m_ItemCount;
        return 0;
    }
    UFUNCTION(BlueprintCallable) FString InkKey() const
    {
        return f"doc.{int(Container)}.{Type.Get().Name}.{Id}.{Spread}";
    }

    void NextPage()
    {
        if(CursorY>64){Pages++;CursorY=64;}
    }
    void ImageBounds(FString Address,FVector2D&out Start,FVector2D&out Size) const
    {
        Start=FVector2D();Size=FVector2D(1,1);
        if(Address.EndsWith("/Writings/ItWr_PinUp")){Start=FVector2D(0.20214844,0.03356164);Size=FVector2D(0.62109375,0.68082192);return;}
        if(Address.EndsWith("/Writings/ItWr_Scroll_AbandonMineSketch")){Start=FVector2D(0.00000000,0.23082192);Size=FVector2D(1.00000000,0.53767123);return;}
        if(Address.EndsWith("/Writings/ItWr_Scroll_WeaponDesign")){Start=FVector2D(0.36132812,0.06438356);Size=FVector2D(0.60253906,0.64657534);return;}
        if(Address.EndsWith("/Writings/ItWr_StoneSketch")){Start=FVector2D(0.12988281,0.04178082);Size=FVector2D(0.74609375,0.74657534);return;}
        if(Address.EndsWith("/Writings/T_Book_Almanac")){Start=FVector2D(0.00000000,0.13698630);Size=FVector2D(1.00000000,0.79452055);return;}
        if(Address.EndsWith("/Writings/T_Book_Arcanum_2")){Start=FVector2D(0.14792300,0.05374351);Size=FVector2D(0.70010132,0.79725723);return;}
        if(Address.EndsWith("/Writings/T_Book_Chromanin_2")){Start=FVector2D(0.00000000,0.11780822);Size=FVector2D(1.00000000,0.76438356);return;}
        if(Address.EndsWith("/Writings/T_Book_Chromanin_3")){Start=FVector2D(0.13671875,0.00000000);Size=FVector2D(0.72656250,1.00000000);return;}
        if(Address.EndsWith("/Writings/T_Book_Chromanin_4")){Start=FVector2D(0.22167969,0.00684932);Size=FVector2D(0.55566406,0.98493151);return;}
        if(Address.EndsWith("/Writings/T_Book_Demonology_v1")){Start=FVector2D(0.00000000,0.17945205);Size=FVector2D(1.00000000,0.69041096);return;}
        if(Address.EndsWith("/Writings/T_Book_Gods_Given_Gift_2")){Start=FVector2D(0.26953125,0.00000000);Size=FVector2D(0.63574219,1.00000000);return;}
        if(Address.EndsWith("/Writings/T_Book_Hunter_Prey_V2")){Start=FVector2D(0.24511719,0.03013699);Size=FVector2D(0.55566406,0.93972603);return;}
        if(Address.EndsWith("/Writings/T_Book_Slave_1")){Start=FVector2D(0.00000000,0.06027397);Size=FVector2D(0.98046875,0.85616438);return;}
        if(Address.EndsWith("/Writings/T_Book_Troll")){Start=FVector2D(0.23828125,0.00000000);Size=FVector2D(0.49023438,0.64192140);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_00_0")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_00_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_01_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_02_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_03_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_04_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_05_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_Circle_Magic_06_Symbol")){Start=FVector2D(0.20117188,0.14589041);Size=FVector2D(0.59667969,0.70753425);return;}
        if(Address.EndsWith("/Writings/T_ItWr_Scroll_Milten")){Start=FVector2D(0.18359375,0.07671233);Size=FVector2D(0.66601562,0.63493151);return;}
        if(Address.EndsWith("/Writings/T_Love_Story_Fog_Tower")){Start=FVector2D(0.02148438,0.23835616);Size=FVector2D(0.97851562,0.64246575);return;}
        if(Address.EndsWith("/Writings/T_Love_Story_Woman_1")){Start=FVector2D(0.10839844,0.04931507);Size=FVector2D(0.67871094,0.61986301);return;}
        if(Address.EndsWith("/Writings/T_Note_Serial_Killer_1")){Start=FVector2D(0.00000000,0.14863014);Size=FVector2D(1.00000000,0.75479452);return;}
        if(Address.EndsWith("/Writings/T_Note_Serial_Killer_2")){Start=FVector2D(0.00000000,0.14863014);Size=FVector2D(0.99511719,0.70273973);return;}
        if(Address.EndsWith("/Writings/T_Note_Serial_Killer_3")){Start=FVector2D(0.00000000,0.14863014);Size=FVector2D(0.99511719,0.70273973);return;}
        if(Address.EndsWith("/Writings/T_Note_Serial_Killer_4")){Start=FVector2D(0.00000000,0.00000000);Size=FVector2D(0.99511719,0.85136986);return;}
        if(Address.EndsWith("/Writings/T_Note_Serial_Killer_5")){Start=FVector2D(0.00000000,0.14863014);Size=FVector2D(0.99511719,0.85136986);return;}
        if(Address.EndsWith("/Writings/T_Nyras_Note")){Start=FVector2D(0.19628906,0.09041096);Size=FVector2D(0.65039062,0.59041096);return;}
    }
    void Line(FString Text,bool Heading=false,UTexture2D Pic=nullptr,FString Address="")
    {
        float Step=PortraitPaper ? (IsValid(Pic) ? 390 : Heading ? 116 : 96)
                                 : (IsValid(Pic) ? 215 : Heading ? 43 : 34);
        FVRReadLine L;L.Text=Text;L.Top=CursorY;L.Heading=Heading;L.Page=Pages-1;L.Image=Pic;
        if(IsValid(Pic)){
            if(WideImages)ImageBounds(Address,L.UVStart,L.UVSize);
            double Ratio=(Pic.Blueprint_GetSizeX()*L.UVSize.X)/Math::Max(1.0,Pic.Blueprint_GetSizeY()*L.UVSize.Y);
            double MaxH=PortraitPaper ? (WideImages ? 1080.0 : 360.0) : 194.0;
            double W=Math::Min(double(PageWidth-106),MaxH*Ratio);
            L.PrintedSize=FVector2D(W,W/Ratio);
            if(WideImages)Step=float(L.PrintedSize.Y)+30;
        }
        if(CursorY+Step>(PortraitPaper ? 1880 : 812))NextPage();
        L.Top=CursorY;L.Page=Pages-1;
        Lines.Add(L);CursorY+=Step;
    }
    void Paragraph(UCanvas C,FString Text,bool Heading=false)
    {
        FString Clean=Text.Replace("<br/>","\n").Replace("<br>","\n").Replace("\r","");
        // The native document supplies rich text. Canvas draws plain glyphs.
        int Tag=Clean.Find("<");
        while(Tag>=0)
        {
            FString Tail=Clean.Mid(Tag+1);
            int CloseTag=Tail.Find(">");
            if(CloseTag<0)break;
            Clean=Clean.Left(Tag)+Tail.Mid(CloseTag+1);
            Tag=Clean.Find("<");
        }
        TArray<FString> Paragraphs;
        Clean.ParseIntoArray(Paragraphs,"\n",false);
        float Scale=LineScale*(Heading ? 1.18f : 1.0f);
        float MaxWidth=PageWidth-100;
        for(auto Part:Paragraphs)
        {
            TArray<FString> Words;Part.ParseIntoArray(Words," ",true);
            FString Row;
            for(auto Word:Words)
            {
                FString Trial=Row.IsEmpty() ? Word : Row+" "+Word;
                if(C.ClippedTextSize(Font,Trial,FVector2D(Scale,Scale)).X>MaxWidth)
                {
                    if(!Row.IsEmpty())Line(Row,Heading);
                    Row=Word;
                    while(Row.Len()>1 && C.ClippedTextSize(Font,Row,FVector2D(Scale,Scale)).X>MaxWidth)
                    {
                        int Lo=1,Hi=Row.Len()-1;
                        while(Lo<Hi)
                        {
                            int Mid=Lo+((Hi-Lo+1)>>1);
                            if(C.ClippedTextSize(Font,Row.Left(Mid),FVector2D(Scale,Scale)).X<=MaxWidth) Lo=Mid;
                            else Hi=Mid-1;
                        }
                        Line(Row.Left(Lo),Heading);Row=Row.Mid(Lo);
                    }
                }
                else Row=Trial;
            }
            if(!Row.IsEmpty())Line(Row,Heading);
            CursorY+=PortraitPaper ? 20 : 8;
        }
    }
    void Layout(UCanvas C,const TArray<UDocumentElement>&in Body)
    {
        // Leave the right-hand strip clear for the quill's colour chips.
        PageWidth=PortraitPaper ? 1300 : Book ? 640 : 1150;
        float GlyphHeight=PortraitPaper ? 74.0f : 26.0f;
        LineScale=GlyphHeight/Math::Max(1.0f,float(C.ClippedTextSize(Font,"Ag").Y));
        if(!Entry.m_Name.ToString().IsEmpty())Paragraph(C,Entry.m_Name.ToString(),true);
        for(auto E:Body)
        {
            if(!IsValid(E))continue;
            auto P=Cast<UDocumentElementParagraph>(E);
            auto H=Cast<UDocumentElementChapterHeading>(E);
            auto S=Cast<UDocumentElementSectionHeading>(E);
            auto Q=Cast<UDocumentElementQuote>(E);
            auto L=Cast<UDocumentElementList>(E);
            auto I=Cast<UDocumentElementImage>(E);
            if(IsValid(P))Paragraph(C,P.Text.ToString());
            else if(IsValid(H))Paragraph(C,H.Text.ToString(),true);
            else if(IsValid(S))Paragraph(C,S.Text.ToString(),true);
            else if(IsValid(Q)){Paragraph(C,Q.QuoteText.ToString());Paragraph(C,Q.QuoteSourceText.ToString());}
            else if(IsValid(L)){
                int Index=0;
                for(auto T:L.ListEntries){Index++;FString Prefix=IsValid(Cast<UDocumentElementEnumeratedList>(L)) ? f"{Index}. " : "• ";Paragraph(C,Prefix+T.ToString());}
            }
            else if(IsValid(I)){
                auto Path=I.Image.ToSoftObjectPath();
                auto Pic=Cast<UTexture2D>(Path.TryLoad());
                if(!IsValid(Pic))
                {
                    FString Address=Path.ToString();
                    FString Prefix="/Script/AlkimiaStoryFiles.Assets:images/";
                    if(Address.StartsWith(Prefix)){
                        FString ImageName=Address.Mid(Prefix.Len());
                        if(!ImageName.IsEmpty() && !ImageName.Contains("..") && !ImageName.Contains(":") && !ImageName.Contains("\\") && !ImageName.StartsWith("/"))
                            Pic=Rendering::ImportFileAsTexture2D(FPaths::ProjectDir()+"Story/Conversation/images/"+ImageName+".png");
                    }
                }
                if(IsValid(Pic))Line("",false,Pic,Path.ToString());
                Paragraph(C,I.CaptionText.ToString());
            }
            else if(IsValid(Cast<UDocumentElementPageBreak>(E))) NextPage();
        }
        if(Body.IsEmpty())Paragraph(C,Entry.m_Description.ToString());
        if(Pages>1 && CursorY==64)Pages--;
    }
    UFUNCTION(BlueprintCallable) bool CanVRPageTurn(int Direction) const
    {
        if(!Ready || Closing || Direction==0 || IsValid(Painting))return false;
        if(Book && Closed)return Direction>0;
        if(Book && Spread==0 && Direction<0 && IsValid(StockCoverMesh))return true;
        int Stride=Book ? 2 : 1;
        return Direction>0 ? Spread+Stride<Pages : Spread>=Stride;
    }
    UFUNCTION(BlueprintCallable) bool Turn(int Direction)
    {
        if(!CanVRPageTurn(Direction))return false;
        if(Book && Closed){Closed=false;return true;}
        if(Book && Spread==0 && Direction<0){Closed=true;return true;}
        int Stride=Book ? 2 : 1;
        if(Direction>0)Spread+=Stride;
        else Spread-=Stride;
        DrawPage();
        return true;
    }
    UPROPERTY() TArray<FPageContent> PrintedPages;
    UPROPERTY() TArray<UWidgetComponent> Leaves;
    UPROPERTY() TArray<UListView> PrintedLists;
    UPROPERTY() UTexture2D BookPaper;
    bool StockBook=false;
    bool FineBook=false;
    double PrintStarted=0;
    int LastPrintedSpread=-1;
    bool RetriedOpening=false;

    FString StyleKey() const
    {
        if(!Book)return f"doc.paper2.{int(Container)}.{Type.Get().Name}.{Id}";
        return f"doc.layout1.{int(Container)}.{Type.Get().Name}.{Id}";
    }
    bool HasOlderLayout(UGothicVRInkStorage Store) const
    {
        if(Store.Ink.Colors.Contains(StyleKey()))return false;
        FString Prefix=f"doc.{int(Container)}.{Type.Get().Name}.{Id}.";
        const auto& Sheets=Store.Ink.Sheets;
        const auto& Colors=Store.Ink.Colors;
        for(auto Pair:Sheets)
        {
            if(Pair.Key.StartsWith(Prefix))return true;
        }
        for(auto Pair:Colors)
        {
            if(Pair.Key.StartsWith(Prefix))return true;
        }
        return false;
    }
    UListView FindPrintedList(UWidget Node,int Depth)
    {
        if(!IsValid(Node) || Depth>20)return nullptr;
        auto Result=Cast<UListView>(Node);
        if(IsValid(Result))return Result;
        auto Panel=Cast<UPanelWidget>(Node);
        if(IsValid(Panel))
            for(int Index=0;Index<Panel.GetChildrenCount();Index++){
                Result=FindPrintedList(Panel.GetChildAt(Index),Depth+1);
                if(IsValid(Result))return Result;
            }
        return nullptr;
    }
    void ReleasePageRenderer()
    {
        for(auto Leaf:Leaves)
            if(IsValid(Leaf)){Leaf.SetWidget(nullptr);Leaf.DestroyComponent(Leaf);}
        Leaves.Empty();
        PrintedLists.Empty();
    }
    bool PrepareBook(AGothicVRRuntime VR,const TArray<UDocumentElement>&in Body)
    {
        auto LeafClass=Cast<UClass>(LoadObject(nullptr,"/Game/UI/ManagementUI/W_AnimatedBook_Page.W_AnimatedBook_Page_C"));
        if(!IsValid(LeafClass))return false;
        BookPaper=Cast<UTexture2D>(LoadObject(nullptr,"/Game/Cinematics/Inventory_Diary/Textures/T_Inventory_Book_D.T_Inventory_Book_D"));
        if(!IsValid(BookPaper))return false;
        for(int Side=0;Side<2;Side++){
            auto Widget=WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(LeafClass),Gameplay::GetPlayerController(0));
            if(!IsValid(Widget))return false;
            auto Leaf=UWidgetComponent::Create(VR);
            Leaves.Add(Leaf);
            Leaf.SetCollisionEnabled(ECollisionEnabled::NoCollision);
            Leaf.SetCastShadow(false);
            Leaf.SetRenderInMainPass(false);
            Leaf.SetRenderInDepthPass(false);
            Leaf.SetTickWhenOffscreen(true);
            Leaf.SetTickableWhenPaused(true);
            // Keep the stock page's logical viewport, then let Slate rasterize
            // the text and source brushes at the larger pixel density.
            Leaf.SetDrawSize(FVector2D(1536,2250));
            if(FineBook){
                auto Frame=WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(LeafClass),Gameplay::GetPlayerController(0));
                auto Panel=Cast<UPanelWidget>(Frame.GetRootWidget());
                if(!IsValid(Panel))return false;
                Panel.ClearChildren();
                auto Fit=Cast<UScaleBox>(NewObject(Frame,UScaleBox::StaticClass()));
                Fit.SetStretch(EStretch::UserSpecified);Fit.SetUserSpecifiedScale(1.5f);
                auto Size=Cast<USizeBox>(NewObject(Frame,USizeBox::StaticClass()));
                Size.SetWidthOverride(1024);Size.SetHeightOverride(1500);Size.SetContent(Widget);
                Fit.SetContent(Size);
                auto FrameSlot=Panel.AddChild(Fit);
                auto CanvasSlot=Cast<UCanvasPanelSlot>(FrameSlot);
                if(IsValid(CanvasSlot)){CanvasSlot.SetPosition(FVector2D());CanvasSlot.SetSize(FVector2D(1536,2250));}
                auto OverlaySlot=Cast<UOverlaySlot>(FrameSlot);
                if(IsValid(OverlaySlot)){OverlaySlot.SetHorizontalAlignment(EHorizontalAlignment::HAlign_Fill);OverlaySlot.SetVerticalAlignment(EVerticalAlignment::VAlign_Fill);}
                Leaf.SetWidget(Frame);
            }else{
                Widget.SetPadding(FMargin(0,0,512,750));
                Widget.GetRootWidget().SetRenderTransformPivot(FVector2D());
                Widget.GetRootWidget().SetRenderScale(FVector2D(1.5,1.5));
                Leaf.SetWidget(Widget);
            }
            auto List=FindPrintedList(Widget.GetRootWidget(),0);
            if(!IsValid(List))return false;
            PrintedLists.Add(List);
        }
        FPageContent Page;
        for(auto E:Body){
            if(IsValid(Cast<UDocumentElementPageBreak>(E))){
                PrintedPages.Add(Page);
                Page.m_OrderedElements.Empty();
            } else if(IsValid(E))Page.m_OrderedElements.Add(E);
        }
        PrintedPages.Add(Page);
        Pages=PrintedPages.Num();
        StockBook=true;
        return true;
    }
    void SetPrintedSpread()
    {
        BookPaper.SetForceMipLevelsToBeResident(4.0f);
        for(int Side=0;Side<2;Side++){
            int Index=Spread+Side;
            TArray<UObject> Elements;
            if(PrintedPages.IsValidIndex(Index)){
                auto Page=PrintedPages[Index];
                for(int Row=0;Row<Page.m_OrderedElements.Num();Row++)Elements.Add(Page.m_OrderedElements[Row]);
            }
            Leaves[Side].SetManuallyRedraw(false);
            PrintedLists[Side].SetListItems(Elements);
            Leaves[Side].RequestRenderUpdate();
        }
        PrintStarted=Gameplay::GetRealTimeSeconds();
        Ready=false;
    }
    void FinishPrintedSpread()
    {
        double Elapsed=Gameplay::GetRealTimeSeconds()-PrintStarted;
        if(Elapsed<0.15)return;
        // Streaming has no world-space footprint for a texture drawn only by Canvas.
        // Keep the first snapshot clear without waiting on the render thread.
        if(Spread==0 && Elapsed<0.5)return;
        if(Elapsed>2.5){
            if(LastPrintedSpread>=0){
                Spread=LastPrintedSpread;
                for(auto Leaf:Leaves){
                    Leaf.SetManuallyRedraw(true);
                }
                Ready=true;
                return;
            }
            auto Store=UGothicVRInkStorage::Get();
            if(IsValid(Store) && Store.Ink.Colors.Contains(StyleKey())){
                if(!RetriedOpening){
                    RetriedOpening=true;
                    SetPrintedSpread();
                } else {
                    ReleasePageRenderer();
                    Failed=true;
                }
                return;
            }
            StockBook=false;
            Spread=0;
            Pages=1;
            ReleasePageRenderer();
            Sheet=Rendering::CreateRenderTarget2D(1280,864,ETextureRenderTargetFormat(3),FLinearColor::White);
            if(!IsValid(Sheet)){Failed=true;return;}
            UCanvas Fallback;FVector2D Extent;FDrawToRenderTargetContext Context;
            Rendering::BeginDrawCanvasToRenderTarget(Sheet,Fallback,Extent,Context);
            if(IsValid(Fallback))Layout(Fallback,Original.BuildDocument(Player.CharacterState));
            Rendering::EndDrawCanvasToRenderTarget(Context);
            DrawPage();Ready=true;
            return;
        }
        for(int Side=0;Side<2;Side++){
            if(!IsValid(Leaves[Side].GetRenderTarget()))return;
            int Index=Spread+Side;
            if(PrintedPages.IsValidIndex(Index) && PrintedPages[Index].m_OrderedElements.Num()>0
                && PrintedLists[Side].GetDisplayedEntryWidgets().Num()==0)return;
        }
        UCanvas C; FVector2D Size; FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
        if(IsValid(C)){
            // The atlas has separate UV islands for the two pages. Exclude the
            // padded texels around each island, especially along the spine.
            for(int Side=0;Side<2;Side++){
                double Start=Side==0 ? 9.0 : 266.0;
                double Width=Side==0 ? 240.0 : 237.0;
                C.DrawTexture(BookPaper,FVector2D(1536*Side,0),FVector2D(1536,2250),FVector2D(Start/1024.0,640.0/1024.0),FVector2D(Width/1024.0,370.0/1024.0),FLinearColor::White,EBlendMode(0));
                if(PrintedPages.IsValidIndex(Spread+Side))
                    C.DrawTexture(Leaves[Side].GetRenderTarget(),FVector2D(1536*Side,0),FVector2D(1536,2250),FVector2D(),FVector2D(1,1),FLinearColor::White,EBlendMode(2));
            }
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);
        for(auto Leaf:Leaves)
        {
            Leaf.SetManuallyRedraw(true);
        }
        Ready=IsValid(C);
        if(Ready)LastPrintedSpread=Spread;
    }
    void DrawPage()
    {
        if(StockBook){SetPrintedSpread();return;}
        FLinearColor Paper(.69,.57,.38,1);
        Rendering::ClearRenderTarget2D(Sheet,Paper);
        UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
        Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
        if(IsValid(C))
        {
            if(!Book && IsValid(BookPaper))
                C.DrawTexture(BookPaper,FVector2D(),Size,FVector2D(9.0/1024,640.0/1024),FVector2D(240.0/1024,370.0/1024),FLinearColor::White,EBlendMode(0));
            else if(Book){
                auto Lib=UVREaselTextures::Get();
                if(IsValid(Lib))Lib.LoadTextures();
                if(IsValid(Lib) && IsValid(Lib.Linen))
                    C.DrawTexture(Lib.Linen,FVector2D(),Size,FVector2D(),FVector2D(1,1),FLinearColor(.97,.94,.87,1),EBlendMode(0));
            }
            if(Book) C.DrawLine(FVector2D(640,10),FVector2D(640,854),7,FLinearColor(.19,.13,.07,1));
            for(const auto& L:Lines)
            {
                int Side=L.Page-Spread;
                if(Side<0 || Side>(Book ? 1 : 0)) continue;
                float Left=52+PageWidth*Side;
                if(IsValid(L.Image))
                {
                    if(WideImages)Left+=float((PageWidth-106-L.PrintedSize.X)*0.5);
                    C.DrawTexture(L.Image,FVector2D(Left,L.Top)*Density,L.PrintedSize*Density,L.UVStart,L.UVSize,FLinearColor::White,EBlendMode(2));
                }
                else
                {
                    float S=LineScale*(L.Heading ? 1.18f : 1.0f);
                    UFont Face=IsValid(RasterFont) ? RasterFont : Font;
                    FVector2D DrawScale(S*Density,S*Density);
                    if(Face!=Font){
                        FVector2D OldSize=C.ClippedTextSize(Font,L.Text),NewSize=C.ClippedTextSize(Face,L.Text);
                        DrawScale.X*=OldSize.X/Math::Max(1.0,NewSize.X);
                        DrawScale.Y*=OldSize.Y/Math::Max(1.0,NewSize.Y);
                    }
                    C.DrawText(Face,L.Text,FVector2D(Left,L.Top)*Density,DrawScale,FLinearColor(.04,.025,.016,1),0,FLinearColor(0,0,0,0),FVector2D());
                }
            }
        }
        Rendering::EndDrawCanvasToRenderTarget(Ctx);
    }
    bool Begin(AGothicVRRuntime VR)
    {
        auto Store=UGothicVRInkStorage::Get();
        if(!IsValid(Store) || !IsValid(Player) || !IsValid(Entry) || !Type.IsValid() || Count()<=0)return false;
        Generation=Store.GetInkGeneration();if(Generation<0)return false;
        if(InventoryChart){
            auto MapItem=Cast<UWritingDefinition>(Type.Get().GetDefaultObject());
            if(!IsValid(MapItem) || !MapItem.HasItemSpec(GameplayTag::Item_Property_Map))return false;
            if(MapItem.m_WritingDocument.IsValid())Original=Cast<UDocument>(NewObject(this,MapItem.m_WritingDocument.Get()));
            Ready=true;return true;
        }
        Blank=Type==UItMi_Inscription_Parchment::StaticClass();
        bool Inked=Type==UItWr_VRInkedSheet::StaticClass();
        if(Type==UItWr_VRPainting::StaticClass())
        {
            auto Archive=UVRPaintingStorage::Get();
            if(!IsValid(Archive))return false;
            PaintData=Archive.ReadParchment(Player,Id);
            if(PaintData.IsEmpty())return false;
            Painting=VR.OpenVRPainting(Player,nullptr,nullptr,nullptr,false,false,true);
            if(!IsValid(Painting))return false;
            Sheet=Painting.Sheet;
            return IsValid(Sheet);
        }
        Font=Cast<UFont>(LoadObject(nullptr,"/Engine/EngineFonts/Roboto.Roboto"));
        if(!IsValid(Font))return false;
        TArray<UDocumentElement> Body;
        if(!Blank && !Inked)
        {
            auto W=Cast<UWritingDefinition>(Type.Get().GetDefaultObject());
            auto Def=Cast<UItemDefinition>(Type.Get().GetDefaultObject());
            if(!IsValid(W) && (!IsValid(Def) || !Def.GetItemType().MatchesTag(GameplayTag::Item_Writing)))return false;
            if(IsValid(W) && W.m_WritingDocument.IsValid())
            {
                Original=Cast<UDocument>(NewObject(this,W.m_WritingDocument.Get()));
                if(!IsValid(Original))return false;
                Book=IsValid(Cast<UBookDocument>(Original)) || IsValid(Cast<UBookMageDocument>(Original));
                Body=Original.BuildDocument(Player.CharacterState);
                // Some Build106 illustrations have a book template but no scroll prefix.
                // Check the constructed content once, retaining annotated spreads.
                if(Book && ((Body.Num()==1 && IsValid(Cast<UDocumentElementImage>(Body[0]))) ||
                    Type.Get().Name.ToString().StartsWith("ItWr_Scroll_")) &&
                    !Store.Ink.Colors.Contains(StyleKey())){
                    bool Content=false,Next=false,Multiple=false;
                    for(auto Element:Body){
                        if(!IsValid(Element))continue;
                        if(IsValid(Cast<UDocumentElementPageBreak>(Element))){Next=Content;continue;}
                        if(Next){Multiple=true;break;}
                        Content=true;
                    }
                    if(!Multiple){
                        // Check the paper marker under its own key. Ink from an
                        // earlier paper read is not a legacy book annotation.
                        Book=false;
                        if(HasOlderLayout(Store))Book=true;
                        else for(int I=Body.Num()-1;I>=0;I--)
                            if(IsValid(Cast<UDocumentElementPageBreak>(Body[I])))Body.RemoveAt(I);
                    }
                }
                if(Book)SelectBinding(Type.Get().Name.ToString());
            }
        }
        if(!Book){
            PortraitPaper=Blank || !HasOlderLayout(Store);
            if(PortraitPaper && !Blank && !Inked){
                auto Fonts=UGothicVRPaperFonts::Get();
                if(IsValid(Fonts)){Font=Fonts.ForSheet(Font);RasterFont=Fonts.ForFinePrint(Font);}
                Density=1.5;
                int Style=0;
                WideImages=!Store.Ink.Colors.Find(StyleKey(),Style) || Style==2;
            }
            BookPaper=Cast<UTexture2D>(LoadObject(nullptr,"/Game/Cinematics/Inventory_Diary/Textures/T_Inventory_Book_D.T_Inventory_Book_D"));
            if(IsValid(BookPaper))BookPaper.SetForceMipLevelsToBeResident(4.0f);
        }
        int Width=PortraitPaper ? 1400 : 1280,Height=PortraitPaper ? 1960 : 864;
        Sheet=Rendering::CreateRenderTarget2D(int(Width*Density),int(Height*Density),ETextureRenderTargetFormat(3),FLinearColor::White);
        if(!IsValid(Sheet))return false;
        if(!Blank && !Inked){
            UCanvas C;FVector2D Size;FDrawToRenderTargetContext Ctx;
            Rendering::BeginDrawCanvasToRenderTarget(Sheet,C,Size,Ctx);
            bool PreserveStock=Book && Store.Ink.Colors.Contains(StyleKey());
            FineBook=Book && (!PreserveStock || Store.ReadInkColor(StyleKey())==3);
            if(IsValid(C) && (!Book || HasOlderLayout(Store) || !PrepareBook(VR,Body)) && !PreserveStock)Layout(C,Body);
            Rendering::EndDrawCanvasToRenderTarget(Ctx);
            if(StockBook){
                Sheet=Rendering::CreateRenderTarget2D(3072,2250,ETextureRenderTargetFormat(3),FLinearColor::White);
                if(!IsValid(Sheet))return false;
                SetPrintedSpread();return true;
            }
            ReleasePageRenderer();
            if(PreserveStock)return false;
        }
        DrawPage();Ready=true;return true;
    }
    void PromoteBlank()
    {
        auto Store=UGothicVRInkStorage::Get();
        if(!IsValid(Store) || Generation!=Store.GetInkGeneration() || !IsValid(Player) || !IsValid(Player.Inventory))return;
        int Before=Count();if(Before<=0)return;
        auto Bag=DataModule::GetContainerDataModule(Player);
        if(!IsValid(Bag))return;
        auto NewType=UItWr_VRInkedSheet::StaticClass();
        TSet<int> Existing;
        for(const auto& Row:Bag.GetItemsInConst(EInventoryTypes::MainContainer))
            if(Row.m_SlotData.m_ItemDefinition==NewType)Existing.Add(Row.m_Id);
        Player.Inventory.AddItemOfClass(NewType,1);
        int NewId=-1;
        for(const auto& Row:Bag.GetItemsInConst(EInventoryTypes::MainContainer))
            if(Row.m_SlotData.m_ItemDefinition==NewType && !Existing.Contains(Row.m_Id)){NewId=Row.m_Id;break;}
        if(NewId<0)return;
        Bag.Multicast_ConsumeItem(Container,uint(Id),1,false);
        if(Count()!=Before-1){Bag.Multicast_ConsumeItem(EInventoryTypes::MainContainer,uint(NewId),1,false);return;}
        Container=EInventoryTypes::MainContainer;Id=NewId;Type=NewType;Blank=false;
        Store.ChangeInkSheet(Generation,InkKey(),false,FirstInk);
        Store.ChangeInkColor(Generation,InkKey(),FirstColor);
        if(PortraitPaper)Store.ChangeInkColor(Generation,StyleKey(),1);
    }
    UFUNCTION(BlueprintCallable) int SelectedColor() const
    {
        auto Store=UGothicVRInkStorage::Get();
        if(Blank || !IsValid(Store))return FirstColor;
        return Store.ReadInkColor(InkKey());
    }
    UFUNCTION(BlueprintCallable) bool PickColor(int Epoch,int Color)
    {
        auto Store=UGothicVRInkStorage::Get();
        if(!IsValid(Store) || Epoch!=Generation || Store.GetInkGeneration()!=Epoch || Color<0 || Color>5 || Closing || Failed)return false;
        if(Blank){FirstColor=Color;return true;}
        bool Changed=Store.ChangeInkColor(Epoch,InkKey(),Color);
        if(Changed && (StockBook || PortraitPaper))Store.ChangeInkColor(Epoch,StyleKey(),StockBook && FineBook ? 3 : WideImages ? 2 : 1);
        return Changed;
    }
    UFUNCTION(BlueprintCallable) bool CommitInk(int Epoch,bool Append,FString Data,int Color)
    {
        auto Store=UGothicVRInkStorage::Get();
        if(Epoch!=Generation || !IsValid(Store) || Epoch!=Store.GetInkGeneration() || Closing || Failed)return false;
        if(!Blank){
            bool Changed=Store.ChangeInkSheet(Epoch,InkKey(),Append,Data);
            if(Changed && (StockBook || PortraitPaper))Store.ChangeInkColor(Epoch,StyleKey(),StockBook && FineBook ? 3 : WideImages ? 2 : 1);
            return Changed;
        }
        if(Data.Len()%12!=0 || Data.Len()>192000 || (Append && FirstInk.Len()+Data.Len()>192000))return false;
        if(Append) FirstInk+=Data;else FirstInk=Data;
        FirstColor=Color;return true;
    }
    // Same units as gothic_easel_paint.replay_prefix. Count the actual tile
    // lifts and Canvas draws in PaintBatch, never splitting a saved record.
    int PaintPrefix(const FString&in Batch) const
    {
        int Lifts=0,Draws=0;
        if(Batch.Len()%18!=0)return -1;
        for(int I=0;I<Batch.Len();I+=18){
            int Marker=Batch[I];
            if(Marker==121 || Marker==122){
                int A=GothicVRPaintCode::Field(Batch,I+8,4,32);
                int B=GothicVRPaintCode::Field(Batch,I+12,4,32);
                if(A<0 || B<0)return -1;
                FVector2D Start(A>>10,(A&1023)*767.0/1023.0);
                FVector2D End(B>>10,(B&1023)*767.0/1023.0);
                int Steps=Math::Min(32,1+int((End-Start).Size()/12.0));
                if(Marker==121){Lifts+=Steps;Draws+=14*Steps;}
                else Draws+=13*(Steps+1);
            }else{
                Draws+=(GothicVRPaintCode::IsBristledOil(Marker) || Marker==119 || Marker==120) ? 2 : 1;
            }
            if(Lifts>12 || Draws>768)return Math::Max(18,I);
        }
        return Batch.Len();
    }

    void Advance(AGothicVRRuntime VR)
    {
        if(!Ready && !Failed && !Closing)
        {
            if(!IsValid(Sheet) && !Begin(VR)){Failed=true;return;}
            if(StockBook)FinishPrintedSpread();
            if(IsValid(Painting)){
                auto Batch=PaintData.Mid(PaintOffset,18*256);
                int Prefix=PaintPrefix(Batch);
                if(Prefix<0){Failed=true;return;}
                if(Prefix<Batch.Len())Batch=Batch.Mid(0,Prefix);
                if(!Painting.PaintBatch(Batch)){Failed=true;return;}
                PaintOffset+=Batch.Len();Ready=PaintOffset==PaintData.Len();
                if(Ready)PaintData="";
            }
        }
        if(!FirstInk.IsEmpty()){PromoteBlank();if(Blank)Failed=true;FirstInk="";}
        if(Visible && Ready && !Closed && !Notified && IsValid(Original))
        {Notified=true;Original.NotifyShownToReader(Player.CharacterState);}
    }
}

