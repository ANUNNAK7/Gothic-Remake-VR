struct FGothicVRInkArchive
{
    UPROPERTY(SaveGame) int32 Version = 1;
    UPROPERTY(SaveGame) TMap<FString,FString> Sheets;
    UPROPERTY(SaveGame) TMap<FString,int32> Colors;
}

class UGothicVRInkStorage : UPersistentDataBaseSubsystem
{
    UPROPERTY() FGothicVRInkArchive Ink;
    UPROPERTY() int32 InkGeneration = 1;
    bool Loading = false;

    UFUNCTION(BlueprintOverride)
    void OnPreSaveMessage(UGothicPersistentDataGame Slot)
    {
        if (IsValid(Slot) && !Loading)
            Slot.AddGenericData("GothicVR.PaperInk.v1", FInstancedStruct::Make(Ink));
    }

    void ClearInk()
    {
        FGothicVRInkArchive Empty;
        Ink = Empty;
        InkGeneration++;
    }

    UFUNCTION(BlueprintOverride)
    void OnPreLoadMessage()
    {
        ClearInk();
        Loading = true;
    }

    UFUNCTION(BlueprintOverride)
    void OnPostLoadMessage(UGothicPersistentDataGame Slot)
    {
        ClearInk();
        FInstancedStruct Value;
        if (IsValid(Slot) && Slot.GetGenericData("GothicVR.PaperInk.v1", Value))
            Value.Get(Ink);
        Loading = false;
    }

    UFUNCTION(BlueprintOverride)
    void OnCleanMessage()
    {
        ClearInk();
        Loading = false;
    }

    UFUNCTION(BlueprintCallable)
    int GetInkGeneration() const { return Loading || (Ink.Version != 1 && Ink.Version != 2) ? -1 : InkGeneration; }

    UFUNCTION(BlueprintCallable)
    FString ReadInkSheet(FString Sheet) const
    {
        FString Data;
        Ink.Sheets.Find(Sheet, Data);
        return Data;
    }

    UFUNCTION(BlueprintCallable)
    int ReadInkColor(FString Sheet) const
    {
        int32 Selected=0;
        Ink.Colors.Find(Sheet,Selected);
        return (Selected>=0 && Selected<=5) ? Selected : 0;
    }

    UFUNCTION(BlueprintCallable)
    bool ChangeInkColor(int32 Generation,FString Sheet,int32 Selected)
    {
        if (GetInkGeneration()<0 || Generation!=InkGeneration || Sheet.IsEmpty() || Sheet.Len()>(Sheet.StartsWith("doc.") ? 256 : 32) ||
            Selected<0 || Selected>5) return false;
        if (Selected==0) Ink.Colors.Remove(Sheet);
        else Ink.Colors.Add(Sheet,Selected);
        Ink.Version=2;
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool ChangeInkSheet(int32 Generation, FString Sheet, bool Append, FString Data)
    {
        if (Loading || (Ink.Version != 1 && Ink.Version != 2) || Generation != InkGeneration || Sheet.IsEmpty() || Sheet.Len() > (Sheet.StartsWith("doc.") ? 256 : 32)) return false;
        if (Data.Len() % 12 != 0 || Data.Len() > 192000) return false;
        if (Append)
        {
            FString& Existing = Ink.Sheets.FindOrAdd(Sheet);
            if (Existing.Len() + Data.Len() > 192000) return false;
            Existing += Data;
        }
        else if (Data.IsEmpty()) Ink.Sheets.Remove(Sheet);
        else Ink.Sheets.Add(Sheet, Data);
        Ink.Version=2;
        return true;
    }
}
// Lua references do not take part in Unreal's garbage collection. Once the
// printed target replaces the atlas on the MID, keep its inputs with the paper.
class UGothicVRPaperResources : USceneComponent
{
    UPROPERTY() UTexture2D Chart;
    UPROPERTY() UTexture2D Parchment;
    UPROPERTY() UTextureRenderTarget2D PrintedPage;
    UPROPERTY() UTextureRenderTarget2D InkBrush;
    UPROPERTY() UTextureRenderTarget2D RoughnessMap;
    UPROPERTY() UMaterialInstanceDynamic FaceMaterial;
    UPROPERTY() UTextureRenderTarget2D InkMask;
    UPROPERTY() UTextureRenderTarget2D InkColors;
    UPROPERTY() TArray<UTextureRenderTarget2D> InkBrushes;
    UFUNCTION(BlueprintCallable)
    void KeepInkBrush(int Index,UTextureRenderTarget2D Brush)
    {
        if(Index<0 || Index>=6 || !IsValid(Brush)) return;
        if(InkBrushes.Num()<6) InkBrushes.SetNum(6);
        InkBrushes[Index]=Brush;
    }
}

// Keep localized FText and Slate resources inside the engine when copying map ink.
class UGothicVRPaperInk : UObject
{
    UFUNCTION(BlueprintCallable)
    UGothicVRPaperResources OwnPaper(USceneComponent Paper)
    {
        if (!IsValid(Paper) || !IsValid(Paper.GetOwner())) return nullptr;
        auto R=UGothicVRPaperResources::Create(Paper.GetOwner());
        if (IsValid(R)) R.AttachToComponent(Paper,NAME_None,EAttachmentRule::KeepRelative);
        return R;
    }
    // UEVR cannot marshal TMap<FVector2D,FGameplayTag> or FText. Read the
    // save-backed world pins without constructing an inventory/map screen.
    UFUNCTION(BlueprintCallable)
    FString ReadPaperMarks(UMapData Data, FGameplayTag MapTag) const
    {
        FString Result;
        if (!IsValid(Data) || !MapTag.IsValid())
            return Result;
        auto Saved = Data.GetMarkersArrayFromTag(MapTag);
        for (auto Row : Saved.m_MapMarkersDataArray)
        {
            FVector2D UV = Row.Key;
            if (UV.X >= 0 && UV.X <= 1 && UV.Y >= 0 && UV.Y <= 1)
                Result += f"{Math::RoundToInt(UV.X * 100000)},{Math::RoundToInt(UV.Y * 100000)};";
        }
        return Result;
    }

    UFUNCTION(BlueprintCallable)
    FString ReadPaperPlaceName(FString Key) const
    {
        FString Label=FText::FromStringTable(n"AlkimiaLocalization", Key).ToString();
        return Label=="<MISSING STRING TABLE ENTRY>" ? "" : Label;
    }

    // Authored folds supply the coordinate transform for pens and markers.
    // The visible mesh follows the opaque chart contour inside these folds.
    TArray<FVector> PaperVertices;
    TArray<FVector2D> PaperUV;
    TArray<int> PaperIndices;
    void AddPaperVertex(float X,float Y,float Z,float U,float V)
    {
        PaperVertices.Add(FVector(X,Y,Z)); PaperUV.Add(FVector2D(U,V));
    }
    void AddPaperTriangle(int A,int B,int C)
    {
        PaperIndices.Add(A);PaperIndices.Add(B);PaperIndices.Add(C);
    }
    default AddPaperVertex(-14.7890625,7.5898438,0.8363594,0.00000000,0.88759058);
    default AddPaperVertex(-14.0390625,9.6875000,1.4994453,0.00000000,1.00000000);
    default AddPaperVertex(-11.3984375,10.4453125,1.3392891,0.09667870,1.00000000);
    default AddPaperVertex(-14.9296875,5.9453125,0.4110664,0.00000000,0.80430506);
    default AddPaperVertex(-8.9687500,10.5156250,1.1928047,0.18221898,1.00000000);
    default AddPaperVertex(-14.9140625,4.2500000,0.3419746,0.00000000,0.71875632);
    default AddPaperVertex(-6.3867188,10.5390625,1.4017891,0.27308841,1.00000000);
    default AddPaperVertex(-0.4960938,0.2257080,0.5075020,0.49031316,0.50849059);
    default AddPaperVertex(-0.4152832,10.5781250,1.6205391,0.48323700,1.00000000);
    default AddPaperVertex(-14.8984375,0.8969727,0.3219551,0.00000000,0.54956146);
    default AddPaperVertex(-0.0507812,10.5781250,1.4340156,0.49606439,1.00000000);
    default AddPaperVertex(-14.8671875,0.5078125,0.1856025,0.00000000,0.52986131);
    default AddPaperVertex(-0.1320801,0.2081299,0.3209785,0.50267881,0.50765602);
    default AddPaperVertex(0.3071289,10.5781250,1.5336250,0.50865981,1.00000000);
    default AddPaperVertex(-0.4943848,-0.1319580,0.3705391,0.49037122,0.49150941);
    default AddPaperVertex(-14.8515625,-1.1845703,0.5995430,0.00000000,0.44446040);
    default AddPaperVertex(0.2252197,0.1875000,0.4200996,0.51481638,0.50667656);
    default AddPaperVertex(7.2773438,10.5468750,0.8441719,0.75395497,1.00000000);
    default AddPaperVertex(-0.1313477,-0.1495361,0.2279609,0.50270369,0.49067484);
    default AddPaperVertex(-0.4948730,-0.4897461,0.5075020,0.49035463,0.47452244);
    default AddPaperVertex(-14.9062500,-6.1210938,0.6244453,0.00000000,0.19534922);
    default AddPaperVertex(7.1914062,-0.2424316,0.7401680,0.75145966,0.48626437);
    default AddPaperVertex(9.3125000,10.5390625,0.6024727,0.82557581,1.00000000);
    default AddPaperVertex(-5.0507812,-10.4687500,0.8739570,0.32772992,0.00000000);
    default AddPaperVertex(-6.9062500,-10.4609375,0.7504219,0.26344023,0.00000000);
    default AddPaperVertex(-14.9062500,-6.6992188,0.5365547,0.00000000,0.16617716);
    default AddPaperVertex(-0.3630371,-10.4843750,0.8026680,0.49015391,0.00000000);
    default AddPaperVertex(-9.6640625,-10.4453125,0.5526680,0.16788476,0.00000000);
    default AddPaperVertex(-14.9140625,-7.6250000,0.3942207,0.00000000,0.11946078);
    default AddPaperVertex(-14.4843750,-9.9531250,0.1372017,0.00000000,0.00000000);
    default AddPaperVertex(-0.1307373,-0.5073242,0.3209785,0.50272442,0.47368787);
    default AddPaperVertex(0.0002804,-10.4843750,0.6732734,0.50274230,0.00000000);
    default AddPaperVertex(0.2268066,-0.1701660,0.2831367,0.51487029,0.48969538);
    default AddPaperVertex(0.2264404,-0.5278320,0.4200996,0.51485785,0.47271421);
    default AddPaperVertex(0.3581543,-10.4843750,0.7723945,0.51514208,0.00000000);
    default AddPaperVertex(7.1914062,-0.6000977,0.6034492,0.75145966,0.46928320);
    default AddPaperVertex(7.1914062,-0.9580078,0.7401680,0.75145966,0.45229043);
    default AddPaperVertex(7.2539062,-10.4609375,1.1478828,0.75407060,0.00000000);
    default AddPaperVertex(14.4375000,-0.6899414,1.3646797,1.00000000,0.47000174);
    default AddPaperVertex(14.4375000,-1.0478516,1.2269844,1.00000000,0.45276718);
    default AddPaperVertex(14.5078125,7.9648438,0.6786445,1.00000000,0.88677211);
    default AddPaperVertex(14.4296875,-1.4052734,1.3637031,1.00000000,0.43555202);
    default AddPaperVertex(14.4296875,-4.2695312,1.5121406,1.00000000,0.29762851);
    default AddPaperVertex(10.2343750,10.5390625,0.7557930,0.85801802,1.00000000);
    default AddPaperVertex(11.9062500,-10.4453125,1.5902656,0.91526803,0.00000000);
    default AddPaperVertex(14.5078125,8.4296875,0.8441719,1.00000000,0.90915588);
    default AddPaperVertex(14.3437500,-4.9960938,1.7826484,1.00000000,0.26239823);
    default AddPaperVertex(12.3437500,10.5000000,0.4471992,0.93226293,1.00000000);
    default AddPaperVertex(12.1093750,-10.4531250,1.8510078,0.92231120,0.00000000);
    default AddPaperVertex(14.3515625,-10.4453125,1.6342109,1.00000000,0.00000000);
    default AddPaperVertex(14.4765625,9.0156250,0.4481758,1.00000000,0.93741082);
    default AddPaperVertex(14.2578125,10.2968750,0.1107734,1.00000000,1.00000000);
    default AddPaperTriangle(0,1,2);
    default AddPaperTriangle(2,3,0);
    default AddPaperTriangle(4,3,2);
    default AddPaperTriangle(4,5,3);
    default AddPaperTriangle(6,5,4);
    default AddPaperTriangle(6,7,5);
    default AddPaperTriangle(7,6,8);
    default AddPaperTriangle(7,9,5);
    default AddPaperTriangle(10,7,8);
    default AddPaperTriangle(9,7,11);
    default AddPaperTriangle(7,10,12);
    default AddPaperTriangle(13,12,10);
    default AddPaperTriangle(14,11,7);
    default AddPaperTriangle(7,12,14);
    default AddPaperTriangle(11,14,15);
    default AddPaperTriangle(12,13,16);
    default AddPaperTriangle(16,13,17);
    default AddPaperTriangle(14,12,18);
    default AddPaperTriangle(12,16,18);
    default AddPaperTriangle(15,14,19);
    default AddPaperTriangle(14,18,19);
    default AddPaperTriangle(19,20,15);
    default AddPaperTriangle(16,17,21);
    default AddPaperTriangle(21,17,22);
    default AddPaperTriangle(20,19,23);
    default AddPaperTriangle(20,23,24);
    default AddPaperTriangle(20,24,25);
    default AddPaperTriangle(23,19,26);
    default AddPaperTriangle(25,24,27);
    default AddPaperTriangle(25,27,28);
    default AddPaperTriangle(27,29,28);
    default AddPaperTriangle(30,26,19);
    default AddPaperTriangle(19,18,30);
    default AddPaperTriangle(26,30,31);
    default AddPaperTriangle(18,32,30);
    default AddPaperTriangle(18,16,32);
    default AddPaperTriangle(16,21,32);
    default AddPaperTriangle(33,31,30);
    default AddPaperTriangle(30,32,33);
    default AddPaperTriangle(31,33,34);
    default AddPaperTriangle(32,35,33);
    default AddPaperTriangle(32,21,35);
    default AddPaperTriangle(33,36,34);
    default AddPaperTriangle(33,35,36);
    default AddPaperTriangle(34,36,37);
    default AddPaperTriangle(21,38,35);
    default AddPaperTriangle(39,35,38);
    default AddPaperTriangle(35,39,36);
    default AddPaperTriangle(21,40,38);
    default AddPaperTriangle(41,36,39);
    default AddPaperTriangle(40,21,22);
    default AddPaperTriangle(42,36,41);
    default AddPaperTriangle(36,42,37);
    default AddPaperTriangle(40,22,43);
    default AddPaperTriangle(37,42,44);
    default AddPaperTriangle(43,45,40);
    default AddPaperTriangle(46,44,42);
    default AddPaperTriangle(47,45,43);
    default AddPaperTriangle(44,46,48);
    default AddPaperTriangle(46,49,48);
    default AddPaperTriangle(45,47,50);
    default AddPaperTriangle(47,51,50);
    FVector MapPoint(float X,float Y,bool FromUV) const
    {
        for (int I=0; I<PaperIndices.Num(); I+=3)
        {
            int A=PaperIndices[I], B=PaperIndices[I+1], C=PaperIndices[I+2];
            FVector2D P=PaperUV[A], Q=PaperUV[B], R=PaperUV[C];
            if (!FromUV)
            {
                P=FVector2D(PaperVertices[A].X,PaperVertices[A].Y);
                Q=FVector2D(PaperVertices[B].X,PaperVertices[B].Y);
                R=FVector2D(PaperVertices[C].X,PaperVertices[C].Y);
            }
            double D=(Q.X-P.X)*(R.Y-P.Y)-(Q.Y-P.Y)*(R.X-P.X);
            double S=((X-P.X)*(R.Y-P.Y)-(Y-P.Y)*(R.X-P.X))/D;
            double T=((Q.X-P.X)*(Y-P.Y)-(Q.Y-P.Y)*(X-P.X))/D;
            if (S < -0.00001 || T < -0.00001 || S+T > 1.00001) continue;
            FVector Pos=PaperVertices[A]*(1-S-T)+PaperVertices[B]*S+PaperVertices[C]*T;
            if (FromUV) return Pos;
            FVector2D UV=PaperUV[A]*(1-S-T)+PaperUV[B]*S+PaperUV[C]*T;
            return FVector(UV.X,UV.Y,Pos.Z);
        }
        return FVector(-1,-1,-1000);
    }
    TArray<int> ChartSpans;
    TArray<FVector> ChartVertices;
    TArray<FVector2D> ChartUV;
    TArray<int> ChartIndices;
    TArray<FVector> ChartNormals;

    bool OnChart(double U,double V) const
    {
        double X=U*3840,Y=V*2160;
        for (int I=0;I<ChartSpans.Num();I+=5) {
            double Dy=Y-ChartSpans[I];
            if (Dy<0) return false;
            if (Dy>24) continue;
            double A=Dy/24.0;
            double L=ChartSpans[I+1]*(1-A)+ChartSpans[I+3]*A;
            double R=ChartSpans[I+2]*(1-A)+ChartSpans[I+4]*A;
            if (X>=L && X<=R) return true;
        }
        return false;
    }

    void PrepareChart()
    {
        if (ChartVertices.Num()>0) return;
        GothicVRChartOutline::GetSpans(ChartSpans);
        FGothicVRPartReader Reader;
        Reader.Text=GothicVRChartOutline::Vertices();
        while (Reader.Offset<Reader.Text.Len()) {
            double X=Reader.SignedWord()*0.001;
            double Y=Reader.SignedWord()*0.001;
            double Z=Reader.SignedWord()*0.001;
            double U=Reader.Word()/65535.0;
            double V=Reader.Word()/65535.0;
            ChartVertices.Add(FVector(X,Y,Z)); ChartUV.Add(FVector2D(U,V));
            ChartNormals.Add(FVector::ZeroVector);
        }
        Reader.Text=GothicVRChartOutline::Indices(); Reader.Offset=0;
        while (Reader.Offset<Reader.Text.Len()) {
            int A=Reader.Word(); int B=Reader.Word(); int C=Reader.Word();
            ChartIndices.Add(A); ChartIndices.Add(B); ChartIndices.Add(C);
            FVector N=(ChartVertices[C]-ChartVertices[A]).CrossProduct(ChartVertices[B]-ChartVertices[A]);
            ChartNormals[A]+=N;ChartNormals[B]+=N;ChartNormals[C]+=N;
        }
        for (int I=0;I<ChartNormals.Num();++I) ChartNormals[I]=ChartNormals[I].GetSafeNormal();
    }

    UFUNCTION(BlueprintCallable)
    FVector PaperPoint(float U,float V) const
    {
        if (!OnChart(U,V)) return FVector(-1,-1,-1000);
        return MapPoint(U,V,true);
    }
    UFUNCTION(BlueprintCallable)
    FVector PaperUVAt(float X,float Y) const
    {
        auto P=MapPoint(X,Y,false);
        if (!OnChart(P.X,P.Y)) return FVector(-1,-1,-1000);
        return P;
    }
    UFUNCTION(BlueprintCallable)
    float PaperSurfaceZ(float U,float V) const { return MapPoint(U,V,true).Z; }
    UFUNCTION(BlueprintCallable)
    bool BuildPaperSurface(UProceduralMeshComponent Surface)
    {
        if (!IsValid(Surface) || PaperVertices.Num()!=52 || PaperIndices.Num()!=186) return false;
        PrepareChart();
        TArray<FVector2D> EmptyUV; TArray<FLinearColor> Colors; TArray<FProcMeshTangent> Tangents;
        Surface.CreateMeshSection_LinearColor(0,ChartVertices,ChartIndices,ChartNormals,ChartUV,EmptyUV,EmptyUV,EmptyUV,Colors,Tangents,false,false);
        TArray<FVector> Back=ChartVertices; TArray<FVector> Normals=ChartNormals; TArray<int> Indices=ChartIndices;
        for (int I=0;I<Back.Num();++I) { Back[I].Z-=0.015; Normals[I]=-Normals[I]; }
        for (int I=0;I<Indices.Num();I+=3) { int T=Indices[I];Indices[I]=Indices[I+1];Indices[I+1]=T; }
        Surface.CreateMeshSection_LinearColor(1,Back,Indices,Normals,ChartUV,EmptyUV,EmptyUV,EmptyUV,Colors,Tangents,false,false);
        return Surface.GetNumSections()==2;
    }

    UFUNCTION(BlueprintCallable)
    void CopyMapImage(UImage Source, UImage Output) const
    {
        if (!IsValid(Source) || !IsValid(Output)) return;
        Output.SetBrush(Source.Brush);
        Output.SetColorAndOpacity(Source.ColorAndOpacity);
    }

    UFUNCTION(BlueprintCallable)
    void CopyMapText(UTextBlock Source, UTextBlock Output) const
    {
        if (!IsValid(Source) || !IsValid(Output)) return;
        Output.SetFont(Source.Font);
        Output.SetColorAndOpacity(Source.ColorAndOpacity);
        Output.SetShadowOffset(Source.ShadowOffset);
        Output.SetShadowColorAndOpacity(Source.ShadowColorAndOpacity);
        Output.SetJustification(Source.Justification);
        Output.SetText(Source.GetText());
    }
}
