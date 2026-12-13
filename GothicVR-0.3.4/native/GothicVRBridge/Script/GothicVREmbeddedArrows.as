// A stock embed decision arms a short, local search for the actual stopped shaft.
// Gothic can replace the flight actor with the corresponding world ammunition.
struct FGothicVREmbedHit
{
    UPROPERTY() AArrowVisual Flight;
    UPROPERTY() TArray<AActor> Previous;
    FVector Point;
    bool Bolt;
    float Until;
}
struct FGothicVREmbedMount
{
    UPROPERTY() AActor Shaft;
    UPROPERTY() USceneComponent Original;
    UPROPERTY() USkinnedMeshComponent Display;
    UPROPERTY() UStaticMeshComponent StockMesh;
    UPROPERTY() UStaticMeshComponent Copy;
    bool Depth;
    bool Shadow;
    FName Socket;
    FName Bone;
}
struct FGothicVREmbeddedArrows
{
    UPROPERTY() TArray<FGothicVREmbedHit> Hits;
    UPROPERTY() TArray<FGothicVREmbedMount> Mounts;
    int Mounted = 0;
    int Accepted = 0;

    void Observe(AGothicVRRuntime R, AArrowVisual Arrow, AActor Victim, bool Bolt)
    {
        if (!IsValid(R.Hero) || Victim != R.Hero || !IsValid(R.EmbeddedBody) ||
            Arrow.GetInstigator() == Victim || Arrow.GetOwner() == Victim) return;
        Accepted++;
        FGothicVREmbedHit H;
        H.Flight = Arrow;
        H.Point = IsValid(Arrow.m_CollisionComp) ? Arrow.m_CollisionComp.GetWorldLocation() : Arrow.GetActorLocation();
        H.Bolt = Bolt;
        H.Until = R.GetGameTimeSinceCreation() + 0.35f;
        R.Hero.GetAttachedActors(H.Previous);
        Hits.Add(H);
    }

    bool Bind(AGothicVRRuntime R, AActor A, const FGothicVREmbedHit &in H)
    {
        if (!IsValid(A) || A.GetAttachParentActor() != R.Hero || !IsValid(A.RootComponent)) return false;
        if (A != H.Flight)
        {
            auto Item=Cast<AItemVisualWorld>(A);
            if (H.Previous.Contains(A) || !IsValid(Item) || A.GetActorLocation().Distance(H.Point)>120.0f) return false;
            if (H.Bolt && Item.m_WorldItemDefinition!=UItAm_Bolt::StaticClass()) return false;
            if (!H.Bolt && Item.m_WorldItemDefinition!=UItAm_Arrow::StaticClass()) return false;
        }
        for (int J=0; J<Mounts.Num(); J++)
        {
            if (Mounts[J].Shaft == A) return false;
        }
        FGothicVREmbedMount M;
        M.Shaft = A;
        auto Root = A.GetRootComponent();
        M.Original = Root.GetAttachParent();
        M.Socket = Root.GetAttachSocketName();
        M.Bone = M.Socket;
        auto Source = Cast<USkeletalMeshComponent>(M.Original);
        if (!IsValid(Source) || Source.GetBoneIndex(M.Bone) < 0)
        {
            Source=R.Hero.Mesh;
            if (!IsValid(Source)) return false;
            FVector P, N;
            float32 Dist = 0;
            if (!Source.GetClosestPointOnPhysicsAsset(H.Point,P,N,M.Bone,Dist) || Dist > 35.0f) return false;
        }
        auto Target = R.EmbeddedBody;
        FString B = M.Bone.ToString();
        if (B.EndsWith("_l") && (B.Contains("arm") || B.Contains("clavicle")) && IsValid(R.EmbeddedLeftArm)) Target=R.EmbeddedLeftArm;
        if (B.EndsWith("_r") && (B.Contains("arm") || B.Contains("clavicle")) && IsValid(R.EmbeddedRightArm)) Target=R.EmbeddedRightArm;
        bool Hand=B.StartsWith("hand_") || B.StartsWith("thumb_") || B.StartsWith("index_") ||
            B.StartsWith("middle_") || B.StartsWith("ring_") || B.StartsWith("pinky_");
        if (B.EndsWith("_l") && Hand && IsValid(R.EmbeddedLeftHand)) Target=R.EmbeddedLeftHand;
        if (B.EndsWith("_r") && Hand && IsValid(R.EmbeddedRightHand)) Target=R.EmbeddedRightHand;
        if (!IsValid(Target) || Target.GetBoneIndex(M.Bone)<0 || !IsValid(M.Original)) return false;
        // Convert the final native shaft pose, including its insertion depth.
        auto Flight=Cast<AArrowVisual>(A);
        M.StockMesh=IsValid(Flight) ? Flight.m_MeshComp : Cast<UStaticMeshComponent>(A.GetComponentByClass(UStaticMeshComponent::StaticClass()));
        if (!IsValid(M.StockMesh) || !IsValid(M.StockMesh.StaticMesh) || !M.StockMesh.bRenderInMainPass ||
            !M.StockMesh.IsVisible() || M.StockMesh.bHiddenInGame) return false;
        M.Copy=UStaticMeshComponent::Create(R);
        if (!IsValid(M.Copy)) return false;
        M.Copy.SetMobility(EComponentMobility::Movable);
        M.Copy.SetGenerateOverlapEvents(false);
        M.Copy.SetCollisionEnabled(ECollisionEnabled::NoCollision);
        M.Copy.SetStaticMesh(M.StockMesh.StaticMesh);
        for (int I=0;I<M.StockMesh.GetNumMaterials();++I) M.Copy.SetMaterial(I,M.StockMesh.GetMaterial(I));
        M.Copy.SetWorldTransform(M.StockMesh.GetWorldTransform());
        M.Copy.AttachToComponent(Source,M.Bone,EAttachmentRule::KeepWorld);
        M.Copy.AttachToComponent(Target,M.Bone,EAttachmentRule::KeepRelative);
        if (M.Copy.GetAttachParent()!=Target) { M.Copy.DestroyComponent(M.Copy);return false; }
        M.Depth=M.StockMesh.bRenderInDepthPass;
        M.Shadow=M.StockMesh.CastShadow;
        M.Copy.SetRenderInDepthPass(M.Depth);
        M.Copy.SetCastShadow(M.Shadow);
        M.StockMesh.SetRenderInMainPass(false);
        M.StockMesh.SetRenderInDepthPass(false);
        M.StockMesh.SetCastShadow(false);
        M.Display=Target;
        Mounts.Add(M); Mounted++;
        return true;
    }

    void Tick(AGothicVRRuntime R, bool Reset)
    {
        for (int I=Mounts.Num()-1;I>=0;--I)
        {
            auto M=Mounts[I];
            if (!Reset && IsValid(M.Shaft) && IsValid(M.Copy) && IsValid(M.Display) &&
                M.Shaft.GetAttachParentActor()==R.Hero && M.Shaft.RootComponent.GetAttachParent()==M.Original &&
                M.Shaft.RootComponent.GetAttachSocketName()==M.Socket && IsValid(M.StockMesh) &&
                M.StockMesh.IsVisible() && !M.StockMesh.bHiddenInGame && !M.Shaft.bHidden &&
                IsValid(R.EmbeddedBody) && (M.Display==R.EmbeddedBody || M.Display==R.EmbeddedLeftArm ||
                M.Display==R.EmbeddedRightArm || M.Display==R.EmbeddedLeftHand || M.Display==R.EmbeddedRightHand)) continue;
            if (IsValid(M.Copy)) M.Copy.DestroyComponent(M.Copy);
            if (IsValid(M.StockMesh))
            {
                M.StockMesh.SetRenderInMainPass(true);
                M.StockMesh.SetRenderInDepthPass(M.Depth);
                M.StockMesh.SetCastShadow(M.Shadow);
            }
            Mounts.RemoveAt(I);
        }
        if (Reset || !IsValid(R.Hero) || !IsValid(R.EmbeddedBody)) { Hits.Empty(); return; }
        if (Hits.IsEmpty()) return;
        TArray<AActor> Children; R.Hero.GetAttachedActors(Children);
        for (int I=Hits.Num()-1;I>=0;--I)
        {
            bool Done=false;
            for (int J=0; J<Children.Num(); J++)
            {
                if (Bind(R,Children[J],Hits[I])) { Done=true; break; }
            }
            if (Done || R.GetGameTimeSinceCreation()>Hits[I].Until) Hits.RemoveAt(I);
        }
    }
}
