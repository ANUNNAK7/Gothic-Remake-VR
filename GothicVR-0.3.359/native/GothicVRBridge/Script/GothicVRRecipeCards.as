// Presentation adapter for the native crafting selection. The original widget
// keeps focus and owns recipe choice, quantity, crafting costs and rewards.
delegate FText FGothicVRRecipeTitle();

class UGothicVRRecipeCards : UObject
{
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
