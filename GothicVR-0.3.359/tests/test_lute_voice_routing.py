"""Exercise the shipped distance and cheer decisions with deterministic mock actors.

The small AngelScript subset used by these two methods also compiles as C# after
adapting declarations and namespace spelling. Animation and voice playback are mocked.
"""
import os
import subprocess
import tempfile
from pathlib import Path

source = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
audience = (source / "GothicVRLuteAudience.as").read_text(encoding="utf-8")
cheers = audience.split("struct FVRLuteCheers", 1)[1].split("struct FVRLuteAudience", 1)[0]
cheers = cheers.replace("const TArray<FVRLuteListener>&in", "ListenersArray")
cheers = cheers.replace("auto ", "var ").replace("nullptr", "null").replace("::", ".")
cheers = cheers.replace("void Tick(", "public void Tick(").replace("Math.RandRange", "TestRandom")
cheers = cheers.replace("FGenericVoicelineRequestContext Context;", "var Context = new FGenericVoicelineRequestContext();")
district = (source / "GothicVRLuteDistrict.as").read_text(encoding="utf-8")
radius = district.split("bool VRLuteInRange", 1)[1].split("struct FVRLuteDistrict", 1)[0]

mock = """
using System;
using System.Collections.Generic;
struct Point {
    public double X,Y,Z;
    public static Point operator -(Point a,Point b){return new Point{X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z};}
    public double SizeSquared(){return X*X+Y*Y+Z*Z;}
}
enum GameplayTag { Sound_Voice_Reaction_Concert_Appreciate,Sound_Voice_Reaction_Concert_Brawl,Sound_Voice_Reaction_Interjection_Happy }
enum EPerceptionNoiseLoudness { Loud }
struct FGenericVoicelineRequestContext {}
class Speech {
    public bool Happy=true, Busy; public int Calls;
    public bool HasVoicelineForWithContext(GameplayTag tag,object target,FGenericVoicelineRequestContext ctx){
        if(target!=null)throw new Exception("Addressed line");
        return Happy && tag==GameplayTag.Sound_Voice_Reaction_Interjection_Happy;
    }
    public bool SayVoicelineWithContext(GameplayTag tag,object target,FGenericVoicelineRequestContext ctx,EPerceptionNoiseLoudness volume){
        if(!HasVoicelineForWithContext(tag,target,ctx))throw new Exception("Unknown line");Calls++;return !Busy;
    }
}
class CharacterState { public Speech Voiceline=new Speech(); public bool IsSpeaking(){return false;} }
class AGothicCharacter {
    public CharacterState CharacterState=new CharacterState(); public Point Position; public int World=1; public bool Protected;
    public int GetWorld(){return World;} public Point GetActorLocation(){return Position;}
}
class Listener { public AGothicCharacter NPC=new AGothicCharacter(); public bool FacingReady=true, Playing=false; }
class ListenersArray:List<Listener> { public int Num(){return Count;} }
class Bindings {
    public static bool IsValid(object o){return o!=null;}
    public static bool VRLuteCanInterrupt(AGothicCharacter n,AGothicCharacter h){return !n.Protected;}
    public static int TestRandom(int a,int b){return a;}
"""
driver = """
class Probe:Bindings {
    static void Check(bool ok){if(!ok)throw new Exception("Audience regression");}
    static void Main(){
        var h=new AGothicCharacter(); var l=new Listener(); var a=new ListenersArray{l}; var chorus=new Chorus();
        l.NPC.Position=new Point{X=600,Y=800};Check(VRLuteInRange(h,l.NPC));
        l.NPC.Position.Z=1;Check(!VRLuteInRange(h,l.NPC));l.NPC.Position.Z=0;
        l.NPC.World=2;Check(!VRLuteInRange(h,l.NPC));l.NPC.World=1;
        Check(!VRLuteInRange(h,h));Check(!VRLuteInRange(h,null));
        chorus.Tick(h,a,0); l.FacingReady=false;chorus.Tick(h,a,3);Check(l.NPC.CharacterState.Voiceline.Calls==0);
        l.FacingReady=true;l.NPC.Protected=true;chorus.Tick(h,a,5);Check(l.NPC.CharacterState.Voiceline.Calls==0);
        l.NPC.Protected=false;l.NPC.Position.X=1100;chorus.Tick(h,a,7);Check(l.NPC.CharacterState.Voiceline.Calls==0);
        l.NPC.Position.X=0;chorus.Tick(h,a,9);Check(l.NPC.CharacterState.Voiceline.Calls==1);
        chorus.Tick(h,a,12);Check(l.NPC.CharacterState.Voiceline.Calls==1);
        l.NPC.CharacterState.Voiceline.Happy=false;var b=new Listener();b.NPC.CharacterState.Voiceline.Busy=true;
        var c=new Listener();a.Add(b);a.Add(c);chorus.Tick(h,a,18);
        Check(c.NPC.CharacterState.Voiceline.Calls==1 && b.NPC.CharacterState.Voiceline.Calls==1);
    }
}
"""
compiler = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
with tempfile.TemporaryDirectory() as directory:
    folder = Path(directory)
    cs = folder / "Probe.cs"
    cs.write_text(mock + "public static bool VRLuteInRange" + radius + "}\nclass Chorus:Bindings" +
                  cheers.replace("FGameplayTag ", "GameplayTag ") + driver, encoding="utf-8")
    exe = folder / "Probe.exe"
    subprocess.run([str(compiler), "/nologo", "/out:" + str(exe), str(cs)], check=True)
    subprocess.run([str(exe)], check=True, timeout=10)
print("Real radius/voice decisions: exact sphere, turned silent pose, fallback voice, cooldown and next listener OK")
