// The prepared exterior is rigid. Restore the original face weights for
// jaw motion only; the head capsule remains the sole physical body.
struct FVRJawSource
{
    FGothicVRPartReader Reader;
    TArray<int> Offsets;
    TArray<int> Counts;
    bool StockMorph=false;
    FVector Pivot, Axis, Lever;

    FVector Triple(double Divisor)
    {
        double X=Reader.SignedWord()/Divisor;
        double Y=Reader.SignedWord()/Divisor;
        double Z=Reader.SignedWord()/Divisor;
        return FVector(X,Y,Z);
    }
    void Load(FString PartPath,int Sections)
    {
        int Slash=-1;
        if (!PartPath.FindLastChar('/',Slash)) return;
        FString Key=PartPath.Mid(Slash+1,PartPath.Len()-Slash-7).ToLower();
        int Bucket=0;
        for (int I=0;I<Key.Len();++I) Bucket=(31*Bucket+Key[I])%64;
        FString Path=PartPath.Left(Slash+1)+f"Jaw{Bucket}.gjaw";
        if (!FFileHelper::LoadFileToString(Reader.Text,Path)) return;
        FString Marker="!"+Key+"!";
        int At=Reader.Text.Find(Marker);
        if (At<0) return;
        Reader.Offset=At+Marker.Len(); Reader.Packed=true;
        if (Reader.Offset+20>Reader.Text.Len()) return;
        Pivot=Triple(100); Axis=Triple(10000).GetSafeNormal(); Lever=Triple(10000).GetSafeNormal();
        int Encoded=Reader.Word();
        StockMorph=(Encoded&32768)!=0;
        if ((Encoded&32767)!=Sections || Axis.SizeSquared()<0.9 || Lever.SizeSquared()<0.9) return;
        for (int I=0;I<Sections;++I) {
            if (Reader.Offset+2>Reader.Text.Len()) break;
            int Count=Reader.Word();
            if(StockMorph && Count>0){
                if(Reader.Offset+2>Reader.Text.Len())break;
                int Active=Reader.Word();
                if(Active<1 || Active>Count || Reader.Offset+8*Active>Reader.Text.Len())break;
                Offsets.Add(Reader.Offset-2);Counts.Add(Count);Reader.Offset+=8*Active;
                continue;
            }
            if (Reader.Offset+Count>Reader.Text.Len()) break;
            Offsets.Add(Reader.Offset);Counts.Add(Count);Reader.Offset+=Count;
        }
        if (Offsets.Num()!=Sections || (Reader.PackedRange & ~255)!=0) Offsets.Empty();
    }
}

struct FVRJawSurface
{
    UPROPERTY() UProceduralMeshComponent Mesh;
    int Section;
    FVector Pivot,Axis,Lever;
    TArray<int> Moving;
    TArray<float> Weights;
    TArray<FVector> StockDeltas;
    TArray<FVector> P,N,DrawP,DrawN;
    TArray<FProcMeshTangent> T,DrawT;
    TArray<FVector2D> UV;
    void Draw(float Angle)
    {
        auto Rotation=FQuat(Axis,Math::DegreesToRadians(double(Angle)));
        for (int J=0;J<Moving.Num();++J) {
            int I=Moving[J]; float W=Weights[J];
            FVector Delta=P[I]-Pivot;
            if(StockDeltas.Num()==Moving.Num()) DrawP[I]=P[I]+StockDeltas[J]*Math::Clamp(Angle/28.0f,0.0f,1.0f);
            else DrawP[I]=P[I]+(Rotation.RotateVector(Delta)-Delta)*W;
            DrawN[I]=(N[I]+(Rotation.RotateVector(N[I])-N[I])*W).GetSafeNormal();
            if (I<T.Num()) {
                FVector A=T[I].TangentX;
                DrawT[I].TangentX=(A+(Rotation.RotateVector(A)-A)*W).GetSafeNormal();
            }
        }
        TArray<FVector2D> EmptyUV;TArray<FLinearColor> Colors;
        Mesh.UpdateMeshSection_LinearColor(Section,DrawP,DrawN,UV,EmptyUV,EmptyUV,EmptyUV,Colors,DrawT,false);
    }
}
