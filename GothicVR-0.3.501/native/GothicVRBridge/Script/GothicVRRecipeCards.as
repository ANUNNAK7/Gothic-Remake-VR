// Presentation adapter for the native crafting selection. The original widget
// keeps focus and owns recipe choice, quantity, crafting costs and rewards.
delegate FText FGothicVRRecipeTitle();

class UGothicVRRecipeCards : UObject
{
    // Called while constructing the two UMG overlays. The widgets retain
    // the same font and brushes as the native menus for their own lifetime.
    UFUNCTION(BlueprintCallable)
    void StyleCaption(UTextBlock Label, int Size, int Tone)
    {
        if (!IsValid(Label)) return;
        auto Face=Cast<UFont>(LoadObject(nullptr,"/Game/UI/Fonts/NotoSerif-Regular_Font.NotoSerif-Regular_Font"));
        FSlateFontInfo Info=Label.Font;
        if (IsValid(Face)) { Info.FontObject=Face;Info.TypefaceFontName=n"Default"; }
        Info.Size=float32(Size);
        Label.SetFont(Info);
        Label.SetShadowOffset(FVector2D(1,1));
        Label.SetShadowColorAndOpacity(FLinearColor(0.005f,0.003f,0.002f,0.95f));
        FLinearColor Ink(0.96f,0.89f,0.76f,1);
        if (Tone==1) Ink=FLinearColor(1,0.60f,0.36f,1);
        if (Tone==2) Ink=FLinearColor(0.74f,0.65f,0.53f,1);
        Label.SetColorAndOpacity(Ink);
    }

    UFUNCTION(BlueprintCallable)
    UTexture2D MenuArt(FString Key)
    {
        FString Item;
        if (Key=="back") Item="ManagementUI/T_ManagementUI_Background2.T_ManagementUI_Background2";
        else if (Key=="line") Item="ManagementUI/Inventory/T_TooltipTitleLine.T_TooltipTitleLine";
        else if (Key=="focus") Item="MainMenus/T_OptionsRow_Hover.T_OptionsRow_Hover";
        else if (Key=="frame") Item="MainMenus/T_MainMenuButton_Frame.T_MainMenuButton_Frame";
        else if (Key=="diamond") Item="Crafting/T_Diamond.T_Diamond";
        else if (Key=="footer") Item="ManagementUI/Glossary/T_ManagementUI_ControlsBackground.T_ManagementUI_ControlsBackground";
        else if (Key=="bar") Item="Crafting/T_CraftingProgressBar_Fill.T_CraftingProgressBar_Fill";
        else return nullptr;
        return Cast<UTexture2D>(LoadObject(nullptr,"/Game/UI/Textures/"+Item));
    }

    UFUNCTION(BlueprintCallable)
    bool ApplyRecipeInput(UCraftingMain Root, APlayerController Owner, bool Back)
    {
        if (!IsValid(Root) || !IsValid(Owner) || Root.GetOwningPlayer() != Owner || !Root.IsActivated()) return false;
        if (Back)
        {
            Root.CloseWidget();
            return true;
        }
        if (!IsValid(Root.W_CraftingMenu) || Root.m_UICraftingState != EUICraftingStates::Default) return false;
        auto Selected = Root.W_CraftingMenu.GetCurrentRecipeUIData();
        if (!IsValid(Selected) || !Selected.IsCraftable()) return false;
        Root.StartCraftingCurrentRecipe();
        return true;
    }

    UFUNCTION(BlueprintCallable)
    void SetSectionCaption(UTextBlock Label, FString Caption)
    {
        if (IsValid(Label)) Label.SetText(FText::FromString(Caption));
    }

    UFUNCTION(BlueprintCallable)
    bool PaintRecipe(UTextBlock Label, UImage Icon, UCraftingRecipeUIData Recipe, bool Selected, int Quantity)
    {
        if (!IsValid(Label) || !IsValid(Icon) || !IsValid(Recipe)) return false;
        // UObject's non-reflected GetName() returns FName. The reflected
        // function on UCraftingRecipeUIData is the localized FText getter.
        FGothicVRRecipeTitle TitleGetter;
        TitleGetter.BindUFunction(Recipe, n"GetName");
        if (!TitleGetter.IsBound()) return false;
        FText Title = TitleGetter.Execute();
        if (Title.IsEmpty()) return false;
        auto Path = Recipe.GetIconSoftObjectPtr();
        if (Path.IsNull()) return false;
        Icon.SetBrushFromSoftTexture(Path, false);
        if (Selected && Quantity > 1) Label.SetText(FText::FromString(Title.ToString() + f"  ×{Quantity}"));
        else Label.SetText(Title);
        Label.SetOpacity(Recipe.IsCraftable() ? 1.0f : 0.62f);
        return true;
    }

    UFUNCTION(BlueprintCallable)
    bool PaintIngredient(UTextBlock Label, UImage Icon, UCraftingMenu Menu, UCraftingIngredientUIData Data, int Index)
    {
        if (!IsValid(Menu) || !IsValid(Data) || !IsValid(Label) || !IsValid(Icon)) return false;
        auto Tip = Menu.GetIngredientTooltipInfo(Index);
        auto Path = Data.GetIconSoftObjectPtr();
        if (Tip.ItemName.IsEmpty() || Path.IsNull()) return false;
        Icon.SetBrushFromSoftTexture(Path, false);
        int Needed = Data.GetRequiredAmount() * Math::Max(1, Menu.GetCraftingQuantity());
        int Owned = Data.GetAvailableAmount();
        Label.SetText(FText::FromString(Tip.ItemName.ToString() + f"  {Owned}/{Needed}"));
        Label.SetOpacity(Owned >= Needed ? 1.0f : 0.67f);
        return true;
    }
}
