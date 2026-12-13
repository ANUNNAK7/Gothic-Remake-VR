// FText stays inside Unreal. This UI-only query holds no widget, world or hero references.
class UGothicVRDeathUI : UObject
{
    UFUNCTION(BlueprintCallable)
    int RestoreGameOverLabel(UTextBlock Label, FString Key) const
    {
        if (!IsValid(Label) || Key.IsEmpty()) return -1;
        FText Caption = FText::FromStringTable(n"AlkimiaLocalization", Key, EStringTableLoadingPolicy::Find);
        FString Localized = Caption.ToString();
        if (Localized.IsEmpty() || Localized == "<MISSING STRING TABLE ENTRY>") return -1;
        if (Label.GetText().ToString() == Localized) return 0;
        Label.SetText(Caption);
        return Label.GetText().ToString() == Localized ? 1 : -1;
    }
}
