// The placed flame and its two author-controlled spotlights are separate objects.
// Only the spotlights' existing illumination changes. Extinguishing the source
// and changes made by the game take priority over a correction owned by VR.
struct FVRFireLamp
{
    UPROPERTY() USpotLightComponent Light;
    float BaseI=-1;
    float BaseR=0;
    float LastI=0;
    float LastR=0;

    void SetBlend(float Blend)
    {
        if (Blend<=0 && BaseI<0) return;
        if (!IsValid(Light)) { BaseI=-1; return; }
        float I=Light.Intensity;
        float R=Light.AttenuationRadius;
        bool OwnI=Math::Abs(I-LastI)<=0.01f;
        bool OwnR=Math::Abs(R-LastR)<=0.1f;
        if (BaseI>=0 && (!OwnI || !OwnR))
        {
            if (OwnI) Light.SetIntensity(BaseI);
            if (OwnR) Light.SetAttenuationRadius(BaseR);
            BaseI=-1;
            return;
        }
        const float Weight=Light.IsVisible() && I>0 ? Blend : 0.0f;
        if (Weight<=0 && BaseI<0) return;
        if (BaseI<0) { BaseI=I;BaseR=R; }
        float32 TargetI=float32(BaseI*(1.0f+2.24f*Weight));
        float32 TargetR=float32(BaseR*(1.0f+0.6f*Weight));
        if (Math::Abs(I-TargetI)>0.01f) Light.SetIntensity(TargetI);
        if (Math::Abs(R-TargetR)>0.1f) Light.SetAttenuationRadius(TargetR);
        LastI=Light.Intensity;LastR=Light.AttenuationRadius;
        if (Weight<=0) BaseI=-1;
    }
}

struct FVRFireFixture
{
    UPROPERTY() AActor Source;
    UPROPERTY() FVRFireLamp A;
    UPROPERTY() FVRFireLamp B;
    FVector Position;
}

struct FGothicVRDistantFires
{
    UPROPERTY() TArray<FVRFireFixture> Fires;
    UPROPERTY() TArray<AActor> Candidates;
    int Cursor=0;
    bool PendingMeshes=false;
    int ScanSerial=0;
    FVector SearchOrigin;
    float NextScan=0, NextChange=0;

    void Reset()
    {
        for (auto& F : Fires) { F.A.SetBlend(0);F.B.SetBlend(0); }
        Fires.Empty();Candidates.Empty();Cursor=0;NextScan=0;NextChange=0;PendingMeshes=false;
    }

    void Discover(const FVector&in Eye, float Now)
    {
        // Consume one class at a time. Avoid holding and appending a second
        // world-sized array on the same tick as the initial flame search.
        if (Candidates.IsEmpty() && PendingMeshes)
        {
            PendingMeshes=false;
            Gameplay::GetAllActorsOfClass(AStaticMeshActor::StaticClass(),Candidates);
            Cursor=0; ScanSerial++;
            return;
        }
        if (Candidates.IsEmpty() && (Now>=NextScan || Eye.Distance(SearchOrigin)>4000))
        {
            SearchOrigin=Eye;NextScan=Now+30;
            Gameplay::GetAllActorsOfClass(ABaseFlameActor::StaticClass(),Candidates);
            Cursor=0; PendingMeshes=true; ScanSerial++;
            return;
        }
        int End=Math::Min(Cursor+96,Candidates.Num());
        for (;Cursor<End;++Cursor)
        {
            auto Actor=Candidates[Cursor];
            if (!IsValid(Actor) || (Actor.GetActorLocation()-SearchOrigin).SizeSquared()>22500.0f*22500.0f) continue;
            auto First=Actor.GetComponentByClass(USpotLightComponent::StaticClass());
            if (!IsValid(First)) continue;
            bool Known=false;
            for (const auto& F : Fires) { if (F.Source==Actor) {Known=true;break;} }
            if (Known) continue;
            TArray<USpotLightComponent> Spots;Actor.GetComponentsByClass(USpotLightComponent::StaticClass(),Spots);
            FVRFireFixture NewFire;
            for(auto S : Spots) {
                if (!IsValid(S)) continue;
                if (S.Name==n"SpotLight1") NewFire.A.Light=S;
                if (S.Name==n"SpotLight2") NewFire.B.Light=S;
            }
            if (!IsValid(NewFire.A.Light) || !IsValid(NewFire.B.Light)) continue;
            auto P=NewFire.A.Light.GetWorldLocation();
            if (P.Distance(NewFire.B.Light.GetWorldLocation())>150) continue;
            // Exclude other paired lights, including non-fire decoration.
            auto Color=NewFire.A.Light.GetLightColor();
            if (Color.R<=Color.B*1.12f && (!NewFire.A.Light.bUseTemperature || NewFire.A.Light.Temperature>4400)) continue;
            NewFire.Source=Actor;NewFire.Position=P;Fires.Add(NewFire);
        }
        if (Cursor>=Candidates.Num()) {Candidates.Empty();Cursor=0;}
    }

    void Update(const FVector&in Eye,const FVector&in Forward,float Now,float Night)
    {
        Discover(Eye,Now);
        if (Now<NextChange) return;
        NextChange=Now+0.35f;
        TArray<int> Best;TArray<float> Scores;TArray<float> Weights;
        for(int I=Fires.Num()-1;I>=0;--I) {
            auto& F=Fires[I];
            if (!IsValid(F.Source) || F.Position.Distance(Eye)>22500) {
                F.A.SetBlend(0);F.B.SetBlend(0);Fires.RemoveAt(I);
            }
        }
        for(int I=0;I<Fires.Num();++I) {
            auto& F=Fires[I];auto Offset=F.Position-Eye;
            float D=Offset.Size();float Facing=Offset.GetSafeNormal().DotProduct(Forward);
            float W=Night*Math::Clamp((D-2200)/3800,0.0f,1.0f)*Math::Clamp((18000-D)/4000,0.0f,1.0f)
                    *Math::Clamp((Facing+0.25f)/0.70f,0.0f,1.0f);
            Weights.Add(W);
            if (W<=0 || !IsValid(F.A.Light) || !F.A.Light.IsVisible() || F.A.Light.Intensity<=0) continue;
            float Score=W*(1+Facing)/(1+D/10000);
            int K=0;while(K<Scores.Num() && Scores[K]>=Score) ++K;
            if (K>=24) continue;
            Scores.Insert(Score,K);Best.Insert(I,K);
            if (Best.Num()>24) {Best.RemoveAt(24);Scores.RemoveAt(24);}
        }
        for(int I=0;I<Fires.Num();++I) {
            float W=Best.Contains(I)?Weights[I]:0;
            Fires[I].A.SetBlend(W);Fires[I].B.SetBlend(W);
        }
    }
}
