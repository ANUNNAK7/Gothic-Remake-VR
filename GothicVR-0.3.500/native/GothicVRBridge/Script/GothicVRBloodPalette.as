namespace GothicVRBloodPalette
{
    bool Sample(AGothicCharacter Target,FLinearColor&out Color)
    {
        Color=FLinearColor(0.0625f,0,0,1);
        if (!IsValid(Target)) return false;
        auto Blood=Target.m_BloodComponent;
        if (!IsValid(Blood)) return true;
        Color=Blood.GetBloodColor();
        return Blood.m_HasBlood && Color.A>0;
    }

    // Build106's component supplies the same linear color to its weapon trail.
    // Only the baked diffuse needs a discrete swatch. FX use the exact color.
    int Swatch(FLinearColor C)
    {
        if (C.R+C.G+C.B<0.001f) return 5;
        if (C.B>C.R && C.B>C.G) {
            if (C.R>1.5f*C.G) return 4;
            return 1;
        }
        if (C.G>C.R && C.G>C.B) return 3;
        if (C.G>0.6f*C.R) return C.B>0.5f*C.R ? 6 : 2;
        return 0;
    }

    UNiagaraSystem Burst(FLinearColor C)
    {
        if (Swatch(C)==0)
            return Cast<UNiagaraSystem>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Splash/Niagara/NS_BloodSplash_Low.NS_BloodSplash_Low"));
        // An instantaneous stock blood burst with an exposed color and no
        // camera offset. Set its color before the first simulation step.
        return Cast<UNiagaraSystem>(LoadObject(nullptr,"/Game/Assets/VFX/Particles/Creatures_montages/Orc/Butcher/P_Orc_Butcher_Blood_01.P_Orc_Butcher_Blood_01"));
    }

    void ColorBurst(UNiagaraComponent FX,FLinearColor C)
    {
        if (Swatch(C)!=0) FX.SetVariableLinearColor(n"User.Color",C);
    }

    void ColorMark(UMaterialInstanceDynamic M,FLinearColor C)
    {
        if (!IsValid(M)) return;
        M.SetVectorParameterValue(n"MainColor",FLinearColor(C.R*2.5f,C.G*2.5f,C.B*2.5f,1));
        M.SetVectorParameterValue(n"SecondaryColor",FLinearColor(C.R,C.G,C.B,1));
    }

    UMaterialInterface GroundMark(UGothicVRCutLibrary Lib,bool Pool)
    {
        if (Pool) {
            auto M=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/Environment/General/Decals/00_Materials/MI_BloodDeadPool_Decal.MI_BloodDeadPool_Decal"));
            if (IsValid(M)) return M;
        }
        if (!IsValid(Lib.FloorBlood))
            Lib.FloorBlood=Cast<UMaterialInterface>(LoadObject(nullptr,"/Game/Assets/Environment/General/Decals/00_Materials/MI_BloodSplatter_Decal_V2.MI_BloodSplatter_Decal_V2"));
        return Lib.FloorBlood;
    }

    void GroundTint(UDecalComponent Drop,FLinearColor C,bool Pool)
    {
        bool Colored=Swatch(C)!=0;
        if (!Pool && !Colored) return;
        auto M=Drop.CreateDynamicMaterialInstance();
        if (!IsValid(M)) return;
        if (Colored) M.SetVectorParameterValue(n"Albedo Tint",C);
        if (Pool) {
            M.SetScalarParameterValue(n"Use Game Time",1.0f);
            M.SetScalarParameterValue(n"Starting Time",float(Gameplay::GetTimeSeconds()));
            M.SetScalarParameterValue(n"Appearing Duration",1.4f);
        }
    }
}
