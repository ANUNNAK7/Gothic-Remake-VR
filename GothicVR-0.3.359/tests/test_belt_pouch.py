from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
s = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(s)
vm.execute('''
pickup={};cfg={enabled=true};state={ticks=50};wheel={};live=function(o) return o~=nil end
local world={}
local function level(w) return {get_outer=function() return w end} end
pawn=level(level(world)); local other=level(world)
function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
function mesh(pivot,gap)
    return {StaticMesh={},bVisible=true,K2_GetComponentLocation=function() return {X=pivot,Y=0,Z=0} end,
        GetClosestPointOnCollision=function() return gap end}
end
function belt(level,mesh)
    return {RootComponent={},m_MeshComponent=mesh,get_outer=function() return level end,
        GetAttachParentActor=function() return {} end}
end
hidden=belt(other,mesh(0,0));hidden.m_MeshComponent.bHiddenInGame=true
foreign=belt(level({}),mesh(1,1));own=belt(other,mesh(2,2));near=belt(other,mesh(22,3));far=belt(other,mesh(6,6))
local class={get_objects_matching=function() return {hidden,foreign,own,far,near} end}
uevr={api={find_uobject=function() return class end}};StructObject={new=function() return {} end}
checks=0;pickup.runtime={PouchPhase=0,PouchSerial=42,RequestBeltPouch=function(_,p)
    checks=checks+1
    assert(p~=foreign and p~=hidden and p~=far)
    return p==near and 42 or 0 end,
    ReleaseBeltPouch=function(_,serial,stash) assert(serial==42);released=stash end}
obj={GetSocketLocation=function() return {X=0,Y=0,Z=0} end};driver={wrist='wrist'};h={}
destroy_visual=function() end
''')
vm.execute(s[s.index('function pickup.end_pouch('):s.index('function pickup.step(pawn,side,driver,obj)')])
vm.execute('''
assert(pickup.pouch_step(pawn,'l',h,driver,obj,true,true))
assert(h.purse.actor==near and checks==2)
wheel.open=true;assert(pickup.pouch_step(pawn,'l',h,driver,obj,true,false))
assert(not h.purse and released==false)
wheel.open=false;assert(pickup.pouch_step(pawn,'l',h,driver,obj,true,true))
pickup.runtime.PouchPhase=2;pickup.at_shoulder=function() return true end
local copied,attached,fit=0,0,0
local anchor={};local visual={SetWorldScale3D=function() end,
    SetHiddenInGame=function() end,SetVisibility=function() end}
local owner={K2_AttachToComponent=function(_,a,s,l,r,z)
    assert(a==anchor and s=='None' and l==1 and r==1 and z==1)
    attached=attached+1;return true end}
rig={owned={[visual]=owner},anchors={[obj]=anchor}}
new_visual=function() copied=copied+1;return visual end
near.m_MeshComponent.K2_GetComponentScale=function() return {X=1,Y=1,Z=1} end
near.m_MeshComponent.GetNumMaterials=function() return 0 end
pickup.item_grip=function(a,o,d,side,source)
    assert(a==owner and o==obj and d==driver and side=='l' and source==near.m_MeshComponent)
    fit=fit+1;state.item_grip_l={};return true end
local find=uevr.api.find_uobject
uevr.api.find_uobject=function(_,name)
    if name:find('KismetStringLibrary') then return {get_class_default_object=function()
        return {Conv_StringToName=function(_,v) return v end} end} end
    return find(nil,name)
end
for i=1,4 do assert(pickup.pouch_step(pawn,'l',h,driver,obj,true,false)) end
assert(copied==1 and attached==1 and fit==1 and h.purse.copy==visual)
assert(pickup.pouch_step(pawn,'l',h,driver,obj,false,false) and released==true and not h.purse)
assert(not state.item_grip_l)
''')

vm.execute(s[s.index('function pickup.at_shoulder('):s.index('function pickup.stow(')])
vm.execute('''
local function p(x,y,z) return {X=x,Y=y,Z=z} end
stable_body={ready=true,body_yaw=0,tracker={K2_GetComponentLocation=function() return p(0,0,100) end}}
local anchor={K2_GetComponentLocation=function() return p(-20,25,95) end}
rig={anchors={[obj]=anchor}}
assert(pickup.at_shoulder(obj,driver,'l',true)) -- left hand crossing to the right shoulder
anchor.K2_GetComponentLocation=function() return p(2,4,57) end
assert(pickup.at_shoulder(obj,driver,'r',true))
anchor.K2_GetComponentLocation=function() return p(35,0,95) end
assert(not pickup.at_shoulder(obj,driver,'r',true))
''')
vm.execute(s[s.index('function pickup.world_actors('):s.index('function pickup.near_bodies(')])
vm.execute(s[s.index('function pickup.is_pouch('):s.index('function pickup.push_arm(')])
vm.execute(s[s.index('function pickup.settle('):s.index('-- Short capsules',s.index('function pickup.settle('))])
vm.execute('''
local world={}; local level={get_outer=function() return world end}
local function actor(meta)
    return {RootComponent={},is_a=function() return meta end, get_outer=function() return level end,
        K2_GetActorLocation=function() return {X=1,Y=0,Z=0} end,
        SetDrop=function(self) self.dropped=true end}
end
local bag,food=actor(true),actor(false)
local items={get_class_default_object=function()return {GetAllActorsOfClass=function(_,p,cls,out) out.result={bag,food} end}end}
uevr.api.find_uobject=function(_,name) return name:find('PouchActor') and {} or items end
local list=pickup.near_items(actor(false));assert(#list==1 and list[1]==food)
pickup.push_near(nil,nil,nil,nil,bag,true) -- a direct palm hit bypasses all motion
pickup.l={};pickup.r={};pickup.settling={[bag]=state.ticks}
pickup.settle(true); assert(not bag.dropped and not next(pickup.settling))
''')

n = (root / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
body = n[n.index('void PouchTick()'):n.index('bool Finishable(')]
assert 'Server_GetItemsFromContainerInv(' not in body
assert body.index('PouchPhase = 4;') < body.index('Source.Multicast_ConsumeItemOfType')
assert body.index('if (Debited == 0) break;') < body.index('Destination.Multicast_AddNewItem')
assert 'Source.Multicast_AddNewItem(EInventoryTypes::Pouch, Definition, Debited - Credited' in body
assert 'Empty && PouchCreditedItems > 0 && PouchCreditedItems == PouchRequestedItems' in body
assert 'SensedCharacter = Hero, TargetActor = Victim, InstigatorActor = Hero, AffectedActor = Victim' in body
assert body.count('ReportPerceptionEvent(') == 1 and body.count('.AssessEvent(') == 1
failed = body[body.index('if (!Success)'):]
assert 'VictimAI = Victim.GetCharacterAI()' in failed and 'Failed_OnSelf' in failed
assert 'Perception.Origin.Character = Hero;' in failed and 'Perception.Target.Character = Victim;' in failed
assert 'VictimAI.AssessEvent(Perception.EventTag, Perception)' in failed
assert 'if (PouchPhase == 5)' in body and 'ClearPouch();' in n[n.index('void SuspendOwner()'):]
print('PASS: nearest visible belt mesh across levels, rejects stale/invalid actors, cancellation, stow, native transfer/witness contracts')
