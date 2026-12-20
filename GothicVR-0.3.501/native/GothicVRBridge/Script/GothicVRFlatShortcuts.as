// The same shoulder button is also an inventory tab. Disable the flat actions
// themselves in the running VR session. Preserve each cooked trigger and modifier.
struct FVRRemovedShortcut
{
    UPROPERTY() UInputMappingContext Context;
    UPROPERTY() FEnhancedActionKeyMapping Mapping;
    int Index;
}

struct FVRFlatShortcuts
{
    bool Active = false;
    UPROPERTY() TArray<FVRRemovedShortcut> Removed;
    UPROPERTY() UDataTable Commands;
    UPROPERTY() FCommonInputActionDataBase WheelRow;

    bool IsFlatAction(const UInputAction Action) const
    {
        if (!IsValid(Action)) return false;
        FName Name = Action.GetName();
        return Name == n"IA_Menu_QuickSlot_Show" || Name == n"IA_Menu_QuickSlot_Hide" ||
            Name == n"IA_Ability_Action_EquipWeaponAuto" || Name == n"IA_Ability_Action_ShelveWeapon" ||
            Name.ToString().StartsWith("IA_EquipItem_");
    }

    void MuteContext(FString Name)
    {
        FString Path = "/Game/Inputs/Mappings/" + Name + "." + Name;
        auto Context = Cast<UInputMappingContext>(LoadObject(nullptr, Path));
        if (!IsValid(Context)) return;
        int Before = Removed.Num();
        for (int I = Context.Mappings.Num() - 1; I >= 0; --I)
        {
            if (!IsFlatAction(Context.Mappings[I].Action)) continue;
            FVRRemovedShortcut Saved;
            Saved.Context = Context;
            Saved.Mapping = Context.Mappings[I];
            Saved.Index = I;
            Removed.Add(Saved);
            Context.Mappings.RemoveAt(I);
        }
        if (Removed.Num() != Before) EnhancedInput::RequestRebuildControlMappingsUsingContext(Context);
    }

    void MuteDevice(FString Device)
    {
        MuteContext("IMC_BasicAbilitiesAndMovementAndCamera_" + Device);
        MuteContext("IMC_EquipItems_" + Device);
        MuteContext("IMC_Combat_Base_" + Device);
        MuteContext("IMC_Combat_Torch_" + Device);
    }

    void Enable()
    {
        if (Active) return;
        Active = true;
        MuteDevice("Xbox");
        MuteDevice("KBM");

        // CommonUI handles the keyboard B and gamepad shortcut independently
        // from Enhanced Input. Keep the row available to its existing handles.
        auto Table = Cast<UDataTable>(LoadObject(nullptr, "/Game/UI/Controls/DT_Input_Generic.DT_Input_Generic"));
        if (IsValid(Table) && Table.FindRow(n"QuickWheel", WheelRow))
        {
            Commands = Table;
            FCommonInputActionDataBase Muted = WheelRow;
            Muted.KeyboardInputTypeInfo.Key = FKey();
            Muted.DefaultGamepadInputTypeInfo.Key = FKey();
            Muted.TouchInputTypeInfo.Key = FKey();
            Muted.GamepadInputOverrides.Empty();
            Table.AddRow(n"QuickWheel", Muted);
        }
    }

    void Restore()
    {
        if (!Active) return;
        Active = false;
        if (IsValid(Commands)) Commands.AddRow(n"QuickWheel", WheelRow);
        Commands = nullptr;
        TArray<UInputMappingContext> Changed;
        for (int I = Removed.Num() - 1; I >= 0; --I)
        {
            auto Context = Removed[I].Context;
            if (!IsValid(Context)) continue;
            int Position = Math::Min(Removed[I].Index, Context.Mappings.Num());
            Context.Mappings.Insert(Removed[I].Mapping, Position);
            Changed.AddUnique(Context);
        }
        Removed.Empty();
        for (auto Context : Changed)
        {
            EnhancedInput::RequestRebuildControlMappingsUsingContext(Context);
        }
    }
}
