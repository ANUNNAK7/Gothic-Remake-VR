"""Replay a world bite through the actual hand, visual, transfer and release paths."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
runtime = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
credit = runtime[runtime.index("if (ConsumeFromWorld)"):runtime.index("else if (ConsumeBefore < 1)")]
assert credit.index("world_credit_missing") < credit.index("ConsumeWorldTransferred = ConsumeSerial") < credit.index("RemoveForever()")
assert credit.index("GetItemType() == GameplayTag::Item_Food") < credit.index("if (Food)") < credit.index("DispatchConsumeOnce(")
assert "ConsumeWorldTransferred" not in runtime[runtime.index("void ClearConsumeRequest("):runtime.index("void CancelVRConsumption(")]
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("pickup={};wheel={};dialogue_input={};menu_pointer={};cfg={enabled=true}")
for start, stop in (
    ("local function destroy_visual(", "local function clear_blade_markers("),
    ("function pickup.clear_menu(", "-- Angular velocity"),
    ("function pickup.release(", "function pickup.reset("),
    ("-- VR consumption owns", "function pickup.fit_colony_map("),
    ("function pickup.move_swept_grip(", "function pickup.adopt_part("),
    ("function pickup.step(pawn,", "    if h.attached and live(h.actor) then return end"),
):
    a = src.index(start)
    block = src[a:src.index(stop, a)].removeprefix("local ")
    vm.execute(block + ("end" if start.startswith("function pickup.step(") else ""))

vm.execute("""
-- A destroyed UE object can still have an address in UObjectHook during the hand callback.
function live(x) return type(x)=='table' and not x.collected end
function diagnostic_vec(v) return v end
local key={};local transform={};local material={};local meshAsset={}
local anchor={K2_GetComponentToWorld=function()return transform end}
local km={Conv_StringToName=function(_,s)return s end,ComposeTransforms=function(_,a,b)return b end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end} end}}
StructObject={new=function()return {} end}
json={dump_file=function(name)assert(name~='gothic_vr_consumption_attachments.json')end}
stable_body={tracker={K2_GetComponentLocation=function()return {x=0,y=0,z=9}end}}
local obj={GetSocketLocation=function()return {x=13,y=0,z=0}end};local driver={wrist='w'}
local pawn={GetCurrentMontage=function(self)return self.clip end}
local root={K2_GetComponentToWorld=function()return transform end}
local mesh={bVisible=true,StaticMesh=meshAsset,K2_GetComponentToWorld=root.K2_GetComponentToWorld,
    GetNumMaterials=function()return 1 end,GetMaterial=function(_,i)assert(i==0);return material end}
local world={RootComponent=root,K2_GetComponentsByClass=function()return {mesh}end,
    get_class=function()return {find_function=function()return true end}end,get_full_name=function()return 'food' end}
local reads,stock,uses,loads,moves,drops,removed,cancelled,side,copy
function world:K2_SetActorTransform()moves=moves+1 end
function world:K2_DetachFromActor()assert(not self.destroyed)end
function new_visual(p,kind,asset,hand,defer)
    assert(p==pawn and kind=='StaticMeshComponent' and asset==meshAsset and defer and hand==(side=='l' and 0 or 1))
    copy={SetVisibility=function(self,v)self.visible=v end,SetHiddenInGame=function(self,v)self.hidden=v end,
        SetMaterial=function(self,i,mat)self.material=mat end,
        K2_SetWorldTransform=function(self,tr,sweep,hit,teleport)assert(not sweep and teleport);self.pose=tr end,
        K2_DestroyComponent=function(self,owner)assert(rig.owned[self]==owner);self.collected=true end}
    local owner={RootComponent=copy,SetActorHiddenInGame=function(self,v)self.hidden=v end,
        K2_AttachToComponent=function(self,parent)copy.AttachParent=parent end,
        K2_DestroyActor=function(self)removed=removed+1;self.collected=true end}
    rig.owned[copy]=owner;rig.actors[owner]=true
    return copy
end
pickup.consume_asset=function()loads=loads+1 end
pickup.consume_count=function()reads=reads+1;return stock end
pickup.track_throw=function()end
pickup.drop_item=function(_,v)drops=drops+1 end
pickup.at_shoulder=function()return false end
pickup.can_stow=pickup.at_shoulder
local vr={QueueVRConsumption=function(self,p,def,actor,n,clip,quick,seated)
    assert(p==pawn and def==key and actor==world and n==stock and clip==nil and not quick and not seated)
    uses=uses+1;self.ConsumeSerial=17;self.ConsumeStatus=0;return 17 end,
    CancelVRConsumption=function(self,n)assert(n==17);if self.ConsumeStatus==0 then cancelled=cancelled+1 end end}
pickup.runtime=vr
local function trial(hand,id,mode,fps)
    side=hand
    reads,stock,uses,loads,moves,drops,removed,cancelled=0,3,0,0,0,0,0,0
    vr.ConsumeWorldTransferred=16
    pawn.clip=nil;world.collected=false;world.destroyed=false
    rig={actors={},owned={},anchors={[obj]=anchor}}
    local fingers={}
    state={grip_dt=1/fps,ticks=7,['grip_'..side]=true,['item_grip_'..side]=fingers}
    pickup.l={};pickup.r={};pickup.push_cache={list={{},world,{}}}
    local h=pickup[side]
    h.actor=world;h.root=root;h.loose_id=id;h.loose_def=key;h.down=true
    if mode=='attached' then h.attached=true
    else h.swept_grip={actor=world,anchor=anchor,km=km,relative=transform} end
    local function step()
        state.ticks=state.ticks+1;pickup.step(pawn,side,driver,obj)
    end
    step()
    local owner=h.menu_visual
    assert(uses==1 and loads==0 and owner.hidden and copy.pose==transform and copy.material==material)
    assert(copy.visible and not copy.hidden and copy.AttachParent==anchor)
    assert(h.consumption.world and h.consumption.stock_food and state['item_grip_'..side]==fingers)
    step() -- Busy before native use. A previous receipt must not remove this actor.
    assert(h.actor==world and owner.hidden and uses==1)
    local before=moves
    if mode=='cancel' then
        state['grip_'..side]=false;step()
        assert(drops==1 and cancelled==1 and stock==3)
    elseif mode=='reject' then
        vr.ConsumeStatus=-1;step()
        assert(h.actor==world and h.swept_grip and not h.menu_visual and stock==3)
        assert(state['item_grip_'..side]==fingers)
        step();assert(uses==1 and not h.consumption)
        state['grip_'..side]=false;step();assert(drops==1)
    else
        world.destroyed=true;world.collected=mode=='collected'
        vr.ConsumeWorldTransferred=17;stock=4;vr.ConsumeStatus=1;pawn.clip={}
        if mode=='reset' then pickup.release(h,true)
        else
            if mode=='release' then state['grip_'..side]=false end
            if mode=='suspend' then vr.ConsumeStatus=-1 end
            step()
            if h.consumption then
                assert(h.consumption.transferred and not owner.hidden and state['item_grip_'..side]==fingers)
                for i=1,fps do step() end
                assert(reads==1 and h.menu_visual==owner)
                stock=3;pawn.clip=nil;step()
                assert(reads==2 and pickup.consume_events[#pickup.consume_events].stage=='consumed')
            end
        end
        assert(drops==0 and moves==before and not h.root and not h.loose_def and #pickup.push_cache.list==2)
    end
    assert(not h.actor and not h.swept_grip and not h.consumption and not h.menu_visual and not h.food_copy)
    assert(not pickup.consuming_hand and not next(rig.owned) and not next(rig.actors) and removed==1 and uses==1)
    assert(not state['item_grip_'..side])
end
for _,hand in ipairs({'l','r'}) do
    for _,id in ipairs({'ItFo_Sausage','ItFo_Carrot','ItFo_Onion','ItFo_Loaf'}) do
        for _,mode in ipairs({'swept','attached','collected','cancel','reject','release','reset','suspend'}) do
            for _,fps in ipairs({30,60,90,120}) do trial(hand,id,mode,fps) end
        end
    end
end
""")
print("PASS: 256 world food sequences, both hands, exactly one stock action, mesh pose and transfer lifetime")
