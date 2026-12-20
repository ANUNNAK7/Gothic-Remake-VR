"""Drive the actual world pickup/drop/stow paths using a single native item identity."""
from pathlib import Path
from lupa import LuaRuntime

base = Path(__file__).resolve().parents[1] / 'scripts'
text = (base / 'gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(text)
vm.globals().shape = vm.execute((base/'gothic_lute.lua').read_text(encoding='utf-8'))
vm.execute("""
pickup={l={},r={},lute_shape=shape};cfg={enabled=true};state={ticks=1};dialogue_input={}
wheel={open=false};stable_body={}
live=function(a) return type(a)=='table' and not a.dead end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(p) return {x=p.X,y=p.Y,z=p.Z} end
Core.rebase_point=function(p) return p end
json={dump_file=function() end};StructObject={new=function() return {} end}
local feature={find_function=function() return true end}
world={};local level={get_outer=function() return world end}
local function hand() return {GetSocketLocation=function() return engine_vec(0,5,55) end} end
left,right=hand(),hand();d={palm_index='i',palm_pinky='p',wrist='w'}
rig={hand_driver=d,clone=left,actors={},anchors={[left]={},[right]={}}}
bone_named=function(_,name) return name end
local native={Conv_StringToName=function(_,s) return s end,
    InverseTransformLocation=function(_,tr,p) return p end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return native end} end}}
local itemclass={get_full_name=function() return 'ASClass /Script/Angelscript.ItMi_Lute' end}
local def={get_class=function() return itemclass end}
local removed=0
interact={get_class=function() return feature end,RemoveForever=function() removed=removed+1 end}
inv={units=0,get_class=function() return feature end}
function inv:AddItemOfClass(cls,n) assert(cls==itemclass and n==1);self.units=self.units+n end
pawn={get_outer=function() return level end,GetInventory=function() return inv end}
pickup.runtime_pawn=pawn
pickup.runtime={GetVRWorldItemAccess=function()return 0 end}
local transform={}
root={Mobility=0,sim=false,get_class=function() return feature end,K2_GetComponentToWorld=function() return transform end}
function root:SetMobility(m) self.Mobility=m end
function root:IsSimulatingPhysics() return self.sim end
function root:SetSimulatePhysics(s) self.sim=s end
item={drops=0,resets=0,RootComponent=root,get_class=function() return feature end,is_a=function() return true end,
    GetInteractiveComponent=function() return interact end,GetItemDefinition=function() return def end,
    get_full_name=function() return 'BP_ItMi_Lute_World_C.Lute_1' end,get_outer=function() return level end,
    K2_GetActorLocation=function() return engine_vec(0,0,0) end}
function item:K2_AttachToComponent(target)
    if not self.fail then assert(target==rig.anchors[left]);root.AttachParent=target;return true end
    return false
end
function item:K2_DetachFromActor() root.AttachParent=nil end
function item:K2_SetActorTransform(tr) assert(tr==transform);self.resets=self.resets+1 end
function item:SetDrop() assert(not self.dead and not root.AttachParent);self.drops=self.drops+1 end
function item:SetActorHiddenInGame(b) self.bHidden=b end
function item:SetActorEnableCollision() end
function item:K2_DestroyActor() assert(removed==1 and inv.units==1);self.dead=true end
function pickup.near_items() return {item} end
function pickup.pouch_step() return false end
function pickup.lute_mesh() return {K2_GetComponentToWorld=function() return transform end} end
function pickup.fit_lute(_,actor,hand)
    assert(hand==left and actor==item and root.AttachParent==rig.anchors[left])
    if item.fit_fail then error('fit failed') end
    return {music={stop=function() stops=stops+1 end}}
end
stops=0
function pickup.at_shoulder() return stowing end
""")
def section(first, end):
    vm.execute(text[text.index(first):text.index(end, text.index(first))])

section('function pickup.can_stow(', 'function pickup.at_shoulder(')
section('function pickup.stow(', 'function pickup.fit(')
section('function pickup.lute_audience(', 'function pickup.lute_tick(')
section('function pickup.clear_menu(', 'function pickup.reset(')
section('function pickup.hold_lute(', 'function pickup.attach_menu_visual(')
section('function pickup.step(', '-- Identify the input')
vm.execute("""
local function step(side,grip)
    state['grip_'..side]=grip;state.ticks=state.ticks+1
    pickup.step(pawn,side,d,side=='l' and left or right)
end
-- An occupied left hand leaves the real item and its original mobility alone.
pickup.l.purse={};step('r',true)
assert(not pickup.l.lute and root.Mobility==0 and not root.AttachParent and item.drops==0)
pickup.l.purse=nil;step('r',false)
-- Both attachment refusal and failure after attachment restore the same item.
item.fail=true;step('r',true);item.fail=false;step('r',false)
assert(item.resets==1 and root.Mobility==0 and not root.AttachParent and not pickup.l.actor)
item.fit_fail=true;step('l',true);item.fit_fail=false;step('l',false)
assert(item.resets==2 and root.Mobility==0 and not root.AttachParent and not pickup.l.actor)
-- Selecting by its neck (55 cm away from actor pivot) with the right hand
-- transfers to the left. Do not release the native item before a left squeeze.
root.Mobility=2;root.sim=true
step('r',true);step('l',false);step('r',false)
assert(pickup.l.actor==item and pickup.l.lute and pickup.l.lute.wait_grip and not pickup.r.actor)
assert(not root.sim and state.lute_held==pickup.l.lute and inv.units==0 and item.drops==0)
state.menu_active=true;step('l',false);assert(item.bHidden and pickup.l.actor==item)
state.menu_active=false;step('l',false);assert(not item.bHidden and pickup.l.actor==item)
step('l',true);step('l',false)
assert(item.drops==1 and not item.dead and root.sim and stops==1 and not state.lute_held and inv.units==0)
-- The native item can be picked up again and stowed once, with its own
-- definition and RemoveForever; no wheel copy, second drop or duplicate debit.
step('l',true);assert(pickup.l.actor==item and pickup.l.lute and not pickup.l.menu_visual)
stowing=true;step('l',false);step('l',false)
assert(item.dead and item.drops==1 and inv.units==1 and stops==2 and not pickup.l.actor and not state.lute_held)
""")
print('PASS world lute both hands, occupied hand, two rollback paths, one native drop and stow')
section('function pickup.start_swept_grip(', 'function pickup.adopt_part(')
vm.execute((base.parent/'tests/foreign_world_grip.lua').read_text('utf-8'))
print('PASS owned item: contact, claim refusal, drop, chest-only stow, one native request, no Lua credit')
