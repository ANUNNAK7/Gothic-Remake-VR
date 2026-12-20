"""Run the native decoration narrow phase with deterministic UE query doubles."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
source = (root / "native/GothicVRBridge/Script/GothicVRWood.as").read_text(encoding="utf8")
body = source.split("bool SweepProps(", 1)[1].split("void AddPart(", 1)[0]
body = body[body.index("{"):body.rindex("}") + 1]
body = body.replace("FVector Span=To-From;", "const Span=sub(To,From);")
body = body.replace("FVector Mid=From+Span*0.5f;", "const Mid=mid(From,To);")
body = body.replace("for (const FVRPropSurface& P : Props)", "for (const P of Props)")
body = body.replace("FHitResult H; FVector Pos, Norm; FName Bone;", "let H=hit(), Pos, Norm, Bone;")
body = body.replace("Hit=H; InstanceIndex=P.Index;", "Object.assign(Hit,H); Hit.index=P.Index;")
body = re.sub(r"\b(float|bool|auto) ", "let ", body)
body = body.replace("0.5f", ".5").replace("0.0f", "0").replace("Math::Abs", "Math.abs")
fixture = """
const assert=require('node:assert/strict');
let ActiveProps=1, Props=[], traces=[];
const IsValid=o=>!!o;
function v(X=0,Y=0,Z=0){return {X,Y,Z,DotProduct(b){return X*b.X+Y*b.Y+Z*b.Z}}}
const sub=(a,b)=>v(a.X-b.X,a.Y-b.Y,a.Z-b.Z), mid=(a,b)=>v((a.X+b.X)/2,(a.Y+b.Y)/2,(a.Z+b.Z)/2);
function hit(){return {SetActor(a){this.actor=a},SetComponent(c){this.comp=c}}}
function prop(index,x,useSource,time,complexHit=true){
  let obj={GetOwner:()=>index};
  const query=(from,to,r,complex,d,p,a,n,b,h)=>{
    traces.push([index,complex]);
    if(complex && !complexHit)return false;
    h.Time=time;h.ImpactNormal=v(-1);return true;
  };
  obj.SphereTraceComponent=useSource?query:()=>{throw Error('NoCollision source was traced')};
  return {Index:index,Used:true,Source:obj,Query:{SphereTraceComponent:query},UseSource:useSource,
    Center:v(x),Extent:v(1,1,1)};
}
"""
checks = """
let output={};Props=[prop(1,9,true,.9),prop(2,5,false,.4,false),prop(3,350,false,.1)];
assert(sweep(v(),v(10),1,1,output,0));assert.equal(output.index,2);
assert.equal(output.actor,2);assert.equal(output.comp,Props[1].Source);
assert.deepEqual(traces,[[1,true],[2,true],[2,false]]);
traces=[];assert(!sweep(v(),v(10),1,.1,{},0));
Props[1].Used=false;assert(!sweep(v(),v(10),1,.5,{},0));
ActiveProps=0;traces=[];assert(!sweep(v(),v(10),2,1,{},0));assert.equal(traces.length,0);
"""
subprocess.run(["node", "-e", fixture + "\nfunction sweep(From,To,Probe,Limit,Hit,InstanceIndex)" + body + checks], check=True)
print("PASS: decoration traces use the visible source or its query mesh, preserve closer walls and reject distant instances")
