namespace GothicVRPaintCode
{
    bool IsBristledOil(int Marker) { return (Marker>=33 && Marker<=47) || Marker==58; }
    // w/x = wide / fine; y/z = drag pigment / restore linen. Same base32
    // positions and byte count as loaded oil so old offsets stay valid.
    bool IsLoadedOil(int Marker) { return (Marker>=103 && Marker<=122) || IsBristledOil(Marker); }

    int Digit(int C,int Radix)
    {
        int D=-1;
        if(C>=48 && C<=57) D=C-48;
        else if(C>=65 && C<=86) D=C-55;
        else if(Radix==16 && C>=97 && C<=102) D=C-87;
        return D<Radix ? D : -1;
    }

    int Field(const FString&in Data,int At,int Count,int Radix=16)
    {
        int V=0;
        for(int J=At;J<At+Count;J++)
        {
            int D=Digit(Data[J],Radix);
            if(D<0)return -1;
            V=V*Radix+D;
        }
        return V;
    }
}

class UItWr_VRPainting : UItemDefinition
{
    default m_Name = "Painted parchment";
    default m_UniqueName = n"ItWr_VRPainting";
    default m_Icon = "/Game/UI/Textures/ItemIcons/T_ItemIcon_ItWr_Scroll_Sketch.T_ItemIcon_ItWr_Scroll_Sketch";
    default m_ItemVisual = n"Blueprint'/Game/Items/Writing/BP_ItWr_Scroll_Sketch_Visual.BP_ItWr_Scroll_Sketch_Visual_C'";
    default m_MaxStack = 1;
    default m_CanBeSpawned = true;
    default SetItemType(GameplayTag::Item_Writing);
    default AddItemSpec(GameplayTag::Item_Property_NonTrade);
    default AddItemSpec(GameplayTag::Item_Property_NonDroppable);
}

struct FVRPaintingArchive
{
    UPROPERTY(SaveGame) TMap<FString,FString> Canvases;
    UPROPERTY(SaveGame) TMap<int,FString> Parchments;
    UPROPERTY(SaveGame) TMap<FString,int> PaletteSamples;
}

class UVRPaintingStorage : UPersistentDataBaseSubsystem
{
    UPROPERTY() FVRPaintingArchive Archive;
    int Generation=1;
    bool Loading=false;

    void Clear()
    {
        FVRPaintingArchive Empty;
        Archive=Empty;
        Generation++;
    }
    UFUNCTION(BlueprintOverride) void OnPreSaveMessage(UGothicPersistentDataGame Slot)
    {
        if (IsValid(Slot) && !Loading)
            Slot.AddGenericData("GothicVR.Paintings.v1",FInstancedStruct::Make(Archive));
    }
    UFUNCTION(BlueprintOverride) void OnPreLoadMessage() { Clear(); Loading=true; }
    UFUNCTION(BlueprintOverride) void OnCleanMessage() { Clear(); Loading=false; }
    UFUNCTION(BlueprintOverride) void OnPostLoadMessage(UGothicPersistentDataGame Slot)
    {
        Clear();
        FInstancedStruct Value;
        if (IsValid(Slot) && Slot.GetGenericData("GothicVR.Paintings.v1",Value)) Value.Get(Archive);
        Loading=false;
    }

    UFUNCTION(BlueprintCallable) int GetPaintingGeneration() const { return Loading ? -1 : Generation; }
    int ReadPaletteSample(int Epoch,int Slot) const
    {
        if(Loading || Epoch!=Generation || !IsValid(World) || Slot<0 || Slot>=5)return -1;
        int Color=-1;
        if(!Archive.PaletteSamples.Find(f"{World.Name}.{Slot}",Color))return -1;
        return Color>=0 && Color<=0xffffff ? Color : -1;
    }
    int SavePaletteSample(int Epoch,int RGB)
    {
        if(Loading || Epoch!=Generation || !IsValid(World) || RGB<0 || RGB>0xffffff)return -1;
        int Slot=0;
        for(int Index=0;Index<5;Index++){
            if(ReadPaletteSample(Epoch,Index)<0){Slot=Index;break;}
        }
        Archive.PaletteSamples.Add(f"{World.Name}.{Slot}",RGB);
        return Slot;
    }
    UFUNCTION(BlueprintCallable) bool HasPaintedCanvas() const { return !Loading && Archive.Canvases.Num()>0; }
    UFUNCTION(BlueprintCallable) bool HasCanvas(FString Key) const { return !Loading && Archive.Canvases.Contains(Key); }
    UFUNCTION(BlueprintCallable) FString ReadCanvas(FString Key) const
    {
        FString Data; if (!Loading) Archive.Canvases.Find(Key,Data);
        return Data;
    }
    UFUNCTION(BlueprintCallable) bool AppendPaint(int Epoch,FString Key,int Offset,FString Batch)
    {
        if (Loading || Epoch!=Generation || Key.IsEmpty() || Key.Len()>1024 || Offset<0 ||
            (Offset%18)!=0 || Batch.IsEmpty() || (Batch.Len()%18)!=0 || Batch.Len()>2147483646-Offset) return false;
        for (int I=0; I<Batch.Len(); I++)
        {
            auto C=Batch[I];
            int Pos=I%18;
            bool Loaded=GothicVRPaintCode::IsLoadedOil(Batch[I-Pos]);
            if(Pos==0 && (Loaded || (C>=71 && C<=86))) continue;
            int Radix=Loaded && Pos>=8 && Pos<16 ? 32 : 16;
            if(GothicVRPaintCode::Digit(C,Radix)<0) return false;
        }
        if(Offset!=0 && !Archive.Canvases.Contains(Key))return false;
        FString& Data=Archive.Canvases.FindOrAdd(Key);
        if (Data.Len()!=Offset) return false;
        Data+=Batch;
        return true;
    }
    UFUNCTION(BlueprintCallable) FString ReadParchment(AGothicCharacter Player,int Id) const
    {
        FString Data;
        if (Loading || !IsValid(Player)) return Data;
        auto Bag=DataModule::GetContainerDataModule(Player);
        if (!IsValid(Bag)) return Data;
        auto Items=Bag.GetItemsInConst(EInventoryTypes::MainContainer);
        for (int I=0; I<Items.Num(); I++)
        {
            auto Entry=Items[I];
            if (Entry.m_Id==Id && Entry.m_SlotData.m_ItemCount==1 &&
                Entry.m_SlotData.m_ItemDefinition==UItWr_VRPainting::StaticClass())
            { Archive.Parchments.Find(Id,Data); break; }
        }
        return Data;
    }

    UFUNCTION(BlueprintCallable)
    UImage ShowParchment(UInventoryMain Page,UTextureRenderTarget2D Texture)
    {
        if (!IsValid(Page) || !IsValid(Texture) || !Page.IsVisible()) return nullptr;
        // Follow the list outwards. The stock inventory also has headers and
        // filter controls, so a single-child descent can stop before its canvas.
        UPanelWidget Host;
        UWidget Child=Page.TileView_Items;
        for (int I=0; I<48 && IsValid(Child); I++)
        {
            auto Panel=Cast<UPanelWidget>(Child);
            if (IsValid(Cast<UCanvasPanel>(Panel)) || IsValid(Cast<UOverlay>(Panel))) Host=Panel;
            if (Child==Page.GetRootWidget()) break;
            Child=Child.GetParent();
        }
        auto Canvas=Cast<UCanvasPanel>(Host);
        auto Overlay=Cast<UOverlay>(Host);
        if (!IsValid(Canvas) && !IsValid(Overlay)) return nullptr;
        auto Size=Slate::GetLocalSize(Host.GetCachedGeometry());
        float Width=Size.X>1 && Size.Y>1 ? Math::Min(Size.X*.82,Size.Y*1.093333) : 640;
        auto Image=Cast<UImage>(NewObject(Page,UImage::StaticClass()));
        FVector2D Dim(Width,Width*.75);
        Image.SetBrushResourceObject(Texture);
        Image.SetDesiredSizeOverride(Dim);
        Image.SetVisibility(ESlateVisibility::HitTestInvisible);
        if (IsValid(Canvas))
        {
            auto Slot=Canvas.AddChildToCanvas(Image);
            FAnchors Center;
            Center.Minimum=FVector2D(.5,.5); Center.Maximum=Center.Minimum;
            Slot.SetAnchors(Center); Slot.SetAlignment(Center.Minimum);
            Slot.SetSize(Dim); Slot.SetPosition(FVector2D(0,0)); Slot.SetZOrder(100);
        }
        else
        {
            auto Slot=Overlay.AddChildToOverlay(Image);
            Slot.SetHorizontalAlignment(EHorizontalAlignment::HAlign_Center);
            Slot.SetVerticalAlignment(EVerticalAlignment::VAlign_Center);
        }
        return Image;
    }
}

class UVRPaintingText : UScriptWorldSubsystem
{
    UFUNCTION(BlueprintOverride) void OnWorldBeginPlay()
    {
        auto Page=UItWr_VRInkedSheet.GetDefaultObject();
        Page.m_Name=GothicVRPortablePipe::PortableText("inked_sheet","Ink drawing","Рисунок тушью","Tuschezeichnung","Rysunek tuszem","Dibujo a tinta");
        Page.m_Description=Page.m_Name;
        auto Item=UItWr_VRPainting.GetDefaultObject();
        Item.m_Name=GothicVRPortablePipe::PortableText("painting_name","Painted parchment","Пергамент с рисунком","Bemaltes Pergament","Namalowany pergamin","Pergamino pintado");
        Item.m_Description=GothicVRPortablePipe::PortableText("painting_use","Use to view your painting.","Используйте, чтобы посмотреть рисунок.","Benutzen, um das Bild anzusehen.","Użyj, aby obejrzeć obraz.","Úsalo para ver tu pintura.");
    }
}

namespace GothicVRPaintings
{
    // Called by the station's game-thread collection transaction. Removing the
    // draft only after finding its new bag entry also makes a retry harmless.
    bool Harvest(AGothicCharacter Player,FString Key)
    {
        auto Store=UVRPaintingStorage::Get();
        if (!IsValid(Store) || Store.Loading || !IsValid(Player) || !IsValid(Player.Inventory) || Key.IsEmpty()) return false;
        FString Data=Store.ReadCanvas(Key);
        if (Data.IsEmpty()) return true;
        auto Bag=DataModule::GetContainerDataModule(Player);
        if (!IsValid(Bag)) return false;
        TSet<int> Previous;
        for (const auto& Row : Bag.GetItemsInConst(EInventoryTypes::MainContainer))
        {
            if (Row.m_SlotData.m_ItemCount>0 && Row.m_SlotData.m_ItemDefinition==UItWr_VRPainting::StaticClass()) Previous.Add(Row.m_Id);
        }
        Player.Inventory.AddItemOfClass(UItWr_VRPainting::StaticClass(),1);
        for (const auto& Row : Bag.GetItemsInConst(EInventoryTypes::MainContainer))
        {
            if (Row.m_SlotData.m_ItemDefinition!=UItWr_VRPainting::StaticClass() || Row.m_SlotData.m_ItemCount!=1 || Previous.Contains(Row.m_Id)) continue;
            Store.Archive.Parchments.Add(Row.m_Id,Data);
            Store.Archive.Canvases.Remove(Key);
            return true;
        }
        return false;
    }
}
