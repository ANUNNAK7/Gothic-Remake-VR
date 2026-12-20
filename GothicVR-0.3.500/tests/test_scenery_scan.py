"""Run the actual bounded cursor loop with a small stand-in for the UE scene graph."""
from pathlib import Path
import re
import subprocess

source = (Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script/GothicVRScenery.as").read_text()
body = source.split("bool Advance(", 1)[1].split("void Discover(", 1)[0]
body = body[body.index("{"):body.rindex("}") + 1]
body = re.sub(r"\b(?:int|auto)\s+", "let ", body)
body = body.replace("Cast<APawn>", "asPawn").replace("3000.f", "3000")
fixture = """
const assert = require('node:assert/strict');
Array.prototype.Num = function() { return this.length; };
Array.prototype.RemoveAt = function(i) { this.splice(i, 1); };
const IsValid = x => !!x;
const asPawn = x => x.pawn;
const DistanceSquared = (node, eye) => (node.x-eye)**2;
const visited = [];
function Remember(node) { visited.push(node.id); }
function PushNode(c, node) { c.Trail.push({Get:()=>node}); c.Child.push(-1); }
function makeActor(id, x) {
  const owner = {IsHidden:()=>false, Get(){return this}};
  const node = (name,kids) => ({id:name,x,GetOwner:()=>owner,
    GetNumChildrenComponents:()=>kids.length,GetChildComponent:i=>kids[i]});
  owner.RootComponent = node(id, id===96 ? Array.from({length:40},(_,n)=>node('wood'+n,[])) : []);
  return owner;
}
const actors = Array.from({length:97},(_,i)=>i===30 ? null : makeActor(i,i*99));
const level = {GetActors:()=>actors};
const cursor = {Trail:[],Child:[],ActorIndex:0,Owner:null};
"""
scenario = """
// Hero keeps moving before the catalog can complete a pass.
for(let frame=0;frame<250;frame++) {
  const old=cursor.ActorIndex;
  const ended=Advance(cursor,level,null,Math.min(96,frame*2)*99,3);
  assert(cursor.ActorIndex>=old && cursor.ActorIndex<=old+3);
  if(ended) break;
}
assert.equal(cursor.ActorIndex,97);
assert(visited.includes('wood39'));
assert(!visited.includes(30));
assert.equal(new Set(visited).size,visited.length);
"""
retire = source.split("int PerLevel =", 1)[1].split("if (Now < NextPublish)", 1)[0]
retire = "let PerLevel =" + retire.replace("Math::Max", "Math.max").replace("int(48.0f /", "Math.trunc(48.0 /")
retire = re.sub(r"\b(?:int|auto)\s+", "let ", retire)
stream_scenario = """
const weak = x=>({Get:()=>x});
const Eye=0, oldLevel={GetActors(){throw Error('visited unloaded level')}};
const replacement={GetActors:()=>[]}, stream={IsLevelVisible:()=>true,GetLoadedLevel:()=>replacement};
const Streams=[{Stream:weak(stream),Level:weak(oldLevel),ActorIndex:1,Trail:[],Child:[]}];
""" + retire + "assert.equal(Streams.length,0);"
subprocess.run(["node", "-e", fixture + "function Advance(Cursor,Level,Stream,Eye,Budget)" + body + scenario + stream_scenario], check=True)
assert "auto Handles = W.GetStreamingLevels()" in source and "const TArray" not in body
assert "Streams.Num() < 12" in source and "Cache.Num() < 96" in source
assert "S.GetLoadedLevel() != L" in source and "S.GetLoadedLevel() != Part.GetOwner().GetLevel()" in source
assert "GetAllActorsOfClass" not in source and "GetComponentsByClass" not in source
print("PASS: actor and child scan budgets, progress while walking, wide component tree, bounded cache and streaming checks")
