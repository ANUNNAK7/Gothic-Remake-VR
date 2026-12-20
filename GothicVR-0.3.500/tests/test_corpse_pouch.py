"""Corpse-only eligibility, empty shell and grip lifecycle after the stock loot window."""
from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
bridge = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
request = bridge.split("int RequestBeltPouch(", 1)[1].split("void ReleaseBeltPouch(", 1)[0]
tick = bridge.split("void PouchTick()", 1)[1].split("bool Finishable(", 1)[0]
assert "OwnerCharacter.IsDead()" not in request
assert "PouchHeldFromCorpse && !Victim.IsDead()" in tick
corpse = tick.split("if (PouchPhase == 1 && Victim.IsDead())", 1)[1].split("if (PouchPhase == 3)", 1)[0]
assert "PouchPhase = 2;" in corpse and "return;" in corpse
assert tick.index(corpse) < tick.index("GetDexterityAttribute()") < tick.index("ReportPerceptionEvent(")
assert tick.index("Source.GetItemsInConst(EInventoryTypes::Pouch)") < tick.index("if (PouchPhase == 3)")
empty = tick.split('PouchStatus = "stowed_corpse_empty";', 1)[1].split("for (auto Definition", 1)[0]
assert "PouchVisualHidden = false;" in empty and "ClearPouch();" in empty and "return;" in empty
assert tick.index(empty) < tick.index("Multicast_ConsumeItemOfType")

vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute("""
pickup={}; cfg={enabled=true}; wheel={}; state={ticks=1,melee_drawn=true}
live=function(o) return o~=nil end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
local v=engine_vec
local world={};local level={get_outer=function() return world end}
pawn={get_outer=function() return level end}
local mesh={StaticMesh={GetBounds=function() return {Origin=v(-80,0,0),BoxExtent=v(4,3,4)} end},
 bVisible=true,K2_GetComponentLocation=function() return v(80,0,0) end,
 K2_GetComponentToWorld=function() return {} end,GetClosestPointOnCollision=function() return -1 end}
bag={RootComponent={},m_MeshComponent=mesh,
 get_outer=function() return level end,GetAttachParentActor=function() return {} end}
local mathlib={InverseTransformLocation=function(_,_,p) return v(p.X-80,p.Y,p.Z) end,
 TransformLocation=function(_,_,p) return v(p.X+80,p.Y,p.Z) end}
uevr={api={find_uobject=function(_,name)
 if name:find('PouchActor') then return {get_objects_matching=function() return {bag} end} end
 return {get_class_default_object=function() return mathlib end}
end}}
hand={GetSocketLocation=function() return v(0,0,0) end};driver={wrist='w'}
local serial=0
pickup.runtime={PouchPhase=0,RequestBeltPouch=function(self,actor)
 assert(actor==bag and self.PouchPhase==0)
 serial=serial+1;self.PouchSerial=serial;self.PouchPhase=1;return serial end,
 ReleaseBeltPouch=function(self,s,stow)
 assert(s==self.PouchSerial);released=stow;self.PouchPhase=0 end}
pickup.at_shoulder=function() return in_pocket end
""")
vm.execute(source[source.index("function pickup.end_pouch("):source.index("function pickup.step(pawn,side,driver,obj)")])
vm.execute("""
local h={}
assert(not pickup.pouch_step(pawn,'r',h,driver,hand,true,true)) -- sword hand
for i=1,2 do
 assert(pickup.pouch_step(pawn,'l',h,driver,hand,true,true) and h.purse.serial==i)
 pickup.runtime.PouchPhase=2
 in_pocket=i==2
 assert(pickup.pouch_step(pawn,'l',h,driver,hand,false,false))
 assert(not h.purse and released==in_pocket)
end
""")
print("PASS: corpse and empty-shell bridge contracts, off-centre corpse mesh, sword/free hand, belt return, re-grab and stow")
