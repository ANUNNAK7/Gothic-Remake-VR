-- Continue the world pickup fixture with a placed, owned apple and a free hand.
local definition={get_class=function() return {get_full_name=function()return 'ASClass /Script/Angelscript.ItFo_Apple' end} end}
local claims,attempts,drops=0,0,0
local denied=false
local access=1
function pickup.runtime:GetVRWorldItemAccess(hero,actor)
    assert(hero==pawn and actor==item)
    return access
end
function pickup.runtime:QueueVRWorldItemTheft(hero,actor)
    assert(hero==pawn and actor==item and root.AttachParent==rig.anchors[right])
    attempts=attempts+1
    if denied then return false end
    claims=claims+1
    return true
end
function pickup.runtime:QueueVRWorldItemDrop(hero,actor)
    assert(hero==pawn and actor==item and not root.AttachParent)
    drops=drops+1
end
function item:get_full_name()return 'BP_ItFo_Apple_World_C.Owned_02' end
function item:GetItemDefinition()return definition end
function item:K2_GetActorLocation()return right:GetSocketLocation('w') end
function item:K2_AttachToComponent(anchor)
    if self.fail then return false end
    assert(anchor==rig.anchors[right])
    root.AttachParent=anchor
    return true
end
function item:K2_SetActorLocation() end
function pickup.apply_item_grip() end
local sweeping=false
function root:GetCollisionEnabled()return sweeping and 3 or 0 end
function root:GetCollisionResponseToChannel()return 2 end
local anchor=rig.anchors[right]
function anchor:K2_GetComponentToWorld()return root:K2_GetComponentToWorld()end
local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
function km:ComposeTransforms(a,b)return a end
function km:InvertTransform(a)return a end
function km:TLerp(a,b,alpha)return b end
function pickup.long_grip_axis()end
local swept_frames=0
local set_transform=item.K2_SetActorTransform
function item:K2_SetActorTransform(tr,sweep,hit,teleport)
    if sweep then
        assert(not root.AttachParent and pickup.r.foreign_actor==self)
        swept_frames=swept_frames+1
    else set_transform(self,tr) end
end
function pickup.consumable_data()return {items={ItFo_Apple='Item_Food_Fruit'}} end
local function step(grip)
    state.grip_r=grip;state.ticks=state.ticks+1;pickup.step(pawn,'r',d,right)
end
item.dead=false;item.bHidden=false;root.Mobility=0;root.sim=false;stowing=false
assert(Core.stow_zone(-25,20,0) and not Core.stow_zone(-25,20,0,true))
assert(Core.stow_zone(0,0,-36,true) and not Core.stow_zone(30,0,-36,true))
access=0;step(false);step(true)
assert(not pickup.r.actor and attempts==0 and root.Mobility==0)
access=1
step(false)
item.fail=true;step(true);step(false);item.fail=false
assert(claims==0 and attempts==0 and not pickup.r.actor and root.Mobility==0)
denied=true;step(true);step(false);denied=false
assert(claims==0 and attempts==1 and not pickup.r.actor and root.Mobility==0)
step(true);step(true)
assert(pickup.r.actor==item and pickup.r.foreign_actor==item and not pickup.r.loose_id and claims==1)
assert(inv.units==1 and not item.bHidden)
step(false)
assert(not pickup.r.foreign_actor and not pickup.r.actor and inv.units==1 and item.drops==2)
local stows=0
local accept_stow=false
function pickup.runtime:QueueVRStowWorldItem(hero,actor)
    assert(hero==pawn and actor==item and not root.AttachParent)
    stows=stows+1
    return accept_stow
end
function pickup.at_shoulder(obj,driver,side,controller,torso_only)
    assert(side=='r' and torso_only==true)
    return true
end
step(true);step(false)
assert(stows==1 and claims==2 and inv.units==1 and item.drops==3 and not item.dead)
accept_stow=true
sweeping=true
step(true)
assert(pickup.r.actor==item and pickup.r.foreign_actor==item and pickup.r.swept_grip.actor==item and not root.AttachParent)
step(true);step(true)
assert(swept_frames==2 and stows==1 and claims==3 and drops==2)
step(false);step(false)
assert(stows==2 and claims==3 and drops==2 and inv.units==1 and item.drops==3 and not item.dead)
