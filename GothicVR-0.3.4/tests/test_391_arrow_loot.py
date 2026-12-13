"""Exercise the Lua order of passive contacts, grip, settlement and stow."""
from pathlib import Path

from lupa.lua54 import LuaRuntime

base = Path(__file__).resolve().parents[1]
src = (base / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("""
cfg={enabled=true};state={ticks=0};dialogue_input={};wheel={};stable_body={}
function live(x) return type(x)=='table' and not x.dead end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
function bone_named(_,name) return name end
local function origin() return engine_vec(0,0,0) end
left={GetSocketLocation=origin};right={GetSocketLocation=origin};driver={wrist='w'}
rig={actors={},anchors={[left]={},[right]={}}}
json={dump_file=function() end};StructObject={new=function()return {} end}
local strings={Conv_StringToName=function(_,s)return s end,
    TLerp=function(_,a,b,t)assert(t==1);return b end,
    ComposeTransforms=function(_,a,b)return a end,InvertTransform=function(_,a)return a end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return strings end} end}}
local world={}
local level={get_outer=function()return world end}
local function outer()return level end
local feature={find_function=function()return true end}
local function class()return feature end
local def={get_full_name=function()return 'ASClass /Script/Angelscript.ItAm_Arrow' end}
local inv={get_class=class}
function inv:AddItemOfClass(c,n) assert(c==def and n==1);added=added+n end
pawn={get_outer=outer,GetInventory=function()return inv end}
local interactive={get_class=class,RemoveForever=function()removed=removed+1 end}
pickup={runtime_pawn=pawn,runtime={GetVRWorldItemAccess=function()return 0 end},
    is_pouch=function()return false end,clear_menu=function()end,
    consumable_data=function()return {items={}} end,at_shoulder=function()return shoulder end,
    apply_item_grip=function()end,pouch_step=function()return false end,long_grip_axis=function()end,
    near_items=function()return {item} end}
function reset()
    pickup.l={};pickup.r={};pickup.settling={}
    state.ticks=state.ticks+1;shoulder=false
    added,removed,moves,drops,impulses,queries=0,0,0,0,0,0
    root={Mobility=2,sim=false,get_class=class,GetOwner=function()return item end,
        GetCollisionEnabled=function()return 3 end,GetCollisionResponseToChannel=function()return 1 end,
        GetClosestPointOnCollision=function()queries=queries+1;return 0 end,
        IsSimulatingPhysics=function(self)return self.sim end,
        SetSimulatePhysics=function(self,b)self.sim=b end,AddImpulse=function()impulses=impulses+1 end,
        K2_GetComponentToWorld=function()return {} end}
    item={RootComponent=root,get_outer=outer,get_class=class,is_a=function()return true end,
        get_full_name=function(self)assert(not self.dead);return self.name end,
        name='BP_ItAm_Arrow_World_C MainMap.PersistentLevel.BP_ItAm_Arrow_World_C_2147362014',
        GetItemDefinition=function()return {get_class=function()return def end} end,
        GetInteractiveComponent=function()return interactive end,
        GetCollisionComponent=function()return root end,K2_GetActorLocation=origin,
        SetActorHiddenInGame=function(self,v)self.bHidden=v end,SetActorEnableCollision=function()end,
        K2_DestroyActor=function(self)self.dead=true end,
        SetDrop=function()drops=drops+1 end}
    function item:K2_AttachToComponent(anchor)
        if self.vanish then self.dead=true;root.dead=true;return true end
        if self.replace then self.RootComponent={};return true end
        if self.fail then return false end
        root.AttachParent=anchor;return true
    end
    function item:K2_DetachFromActor()root.AttachParent=nil end
    function item:K2_SetActorLocation(p,sweep)
        if sweep then moves=moves+1 else assert(root.AttachParent) end
    end
end
function step(side,down)
    state['grip_'..side]=down
    pickup.step(pawn,side,driver,side=='l' and left or right)
end
function palm(side,direct)
    pickup.push_near(pawn,{x=-1,y=0,z=0},{x=0,y=0,z=0},1/90,direct,false,side)
end
function arm(side,x)
    state.ticks=state.ticks+1
    local points={{x=x,y=0,z=0},{x=x,y=1,z=0},{x=x,y=2,z=0}}
    pickup.push_arm(pawn,side,{contact_pose={tick=state.ticks,source=pawn,points=points}},1/90)
end
""")
for start, stop in (
    ("function pickup.location_distance(", "function pickup.near_bodies("),
    ("function pickup.push_near(", "function pickup.finger_contacts("),
    ("function pickup.settle(", "-- Short capsules"),
    ("function pickup.can_stow(", "function pickup.at_shoulder("),
    ("function pickup.stow(", "function pickup.fit("),
    ("function pickup.drop_item(", "function pickup.reset("),
    ("function pickup.start_swept_grip(", "function pickup.adopt_part("),
    ("function pickup.step(", "-- Identify the input"),
):
    vm.execute(src[src.index(start):src.index(stop, src.index(start))])

vm.execute("""
for _,side in ipairs({'l','r'}) do
    reset();palm(side,item)
    assert(moves==0 and not pickup.settling[item], 'direct contact swept resting loot')
    reset();palm(side)
    assert(queries==1 and moves==0 and not pickup.settling[item], 'nearby palm swept resting loot')
    reset();arm(side,-1);arm(side,0)
    assert(queries>0 and moves==0 and not pickup.settling[item], 'forearm swept resting loot')
    pickup.settle(true);assert(drops==0)
    -- Native A retains the same target and a single press edge.
    local s={world_use_focus=item,world_pickup_needs_hand=false}
    Core.world_pickup_button({wButtons=4096},s,true,true,true)
    assert(s.world_use_pending==item)
    s.world_use_pending=nil
    Core.world_pickup_button({wButtons=4096},s,true,true,true)
    assert(not s.world_use_pending)
    -- Grip and shoulder stow use the same world object once.
    step(side,true)
    assert(pickup[side].actor==item and root.AttachParent==rig.anchors[side=='l' and left or right])
    shoulder=true;step(side,false);pickup.settle(true)
    assert(added==1 and removed==1 and item.dead and drops==0 and not pickup[side].actor)
    -- An accepted grip on a blocking root still uses the normal collision-aware carrier.
    reset()
    local anchor=rig.anchors[side=='l' and left or right]
    anchor.K2_GetComponentToWorld=function()return {} end
    root.GetCollisionResponseToChannel=function()return 2 end
    local tracking=0
    item.K2_SetActorTransform=function(_,tr,sweep) if sweep then tracking=tracking+1 end end
    step(side,true)
    assert(pickup[side].swept_grip.actor==item and not root.AttachParent)
    pickup.move_swept_grip(pickup[side],.10,pawn)
    assert(tracking==1 and not pickup.settling[item])
    root.AttachParent={}
    step(side,true)
    assert(tracking==1 and not pickup[side].actor and root.AttachParent and drops==0)
    for _,sim in ipairs({false,true}) do
        reset();root.sim=sim;item.fail=true;step(side,true)
        assert(moves==0 and not pickup[side].actor and root.sim==sim, 'failed attachment swept arrow')
        step(side,false);assert(drops==0 and added==0)
    end
    reset();root.AttachParent={};local support=root.AttachParent
    item.fail=true;step(side,true);step(side,false)
    assert(root.AttachParent==support and not pickup[side].actor and moves==0 and drops==0)
    item.fail=false;step(side,true);step(side,false)
    assert(drops==1 and not root.AttachParent and added==0)
    reset();item.vanish=true;step(side,true)
    assert(not pickup[side].actor and drops==0 and moves==0)
    reset();item.replace=true;step(side,true)
    assert(not pickup[side].actor and drops==0 and moves==0)
    -- Simulating items retain their impulses. Other loose props still settle.
    reset();root.sim=true;palm(side,item)
    assert(impulses==1 and not pickup.settling[item])
    reset();item.name='BP_ItFo_Apple_World_C MainMap.PersistentLevel.Apple';palm(side,item)
    assert(moves==1 and pickup.settling[item]);pickup.settle(true);assert(drops==1)
end
assert(not Core.is_world_arrow({get_full_name=function()return 'BP_ItAm_Arrow_Visual_C MainMap.Arrow' end}))
""")
print("PASS: resting arrow, both palms/arms, failed and successful grip, A edge, stow, release and simulation")

