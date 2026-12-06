local M={}
local bp_path='BlueprintGeneratedClass /Game/InteractiveObjects/Interactive_Cauldron.Interactive_Cauldron_C'

local function gap(a,b)
    return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
end

-- SoupPlane may have NoCollision. GameplayStatics supplies only actors in the pawn's world.
-- Called only during the hero's cauldron montage; s is private to that interaction.
function M.find(s,ctx)
    local live,pawn=ctx.live,ctx.pawn
    if ctx.kind~='pot' or not live(pawn) then return end
    local now=s.now or 0
    if s.cauldron_pawn~=pawn then
        s.cauldron_pawn=pawn;s.cauldron_retry=nil;s.cauldron_actor=nil
    end
    if now<(s.cauldron_retry or 0) then
        if live(s.cauldron_actor) then return s.cauldron_actor end
        return
    end
    s.cauldron_retry=now+1.5;s.cauldron_actor=nil
    local api=uevr.api
    local bp=api:find_uobject(bp_path)
    local gameplay=api:find_uobject('Class /Script/Engine.GameplayStatics')
    local characters=api:find_uobject('Class /Script/G1R.GothicCharacter')
    local interactions=api:find_uobject('Class /Script/G1R.InteractiveComponent')
    if not bp or not gameplay or not characters or not interactions then return end
    local lib=gameplay:get_class_default_object()
    local function actors(class)
        local out={};lib:GetAllActorsOfClass(pawn,class,out)
        return out.result or out
    end
    local mesh=ctx.mesh
    local origin=pawn:K2_GetActorLocation()
    local candidates={}
    for _,actor in ipairs(actors(bp)) do
        local ok,entry=pcall(function()
            if not live(actor) or not live(actor.SoupPlane) then return end
            local p=actor.SoupPlane:K2_GetComponentLocation()
            local d=gap(origin,p)
            if d>240 then return end
            local known,owner=pcall(function()
                local inter=actor:GetComponentByClass(interactions)
                return live(inter) and inter:GetActorToInteract() or nil
            end)
            if not known then owner=nil end
            if live(owner) and owner~=pawn then return end
            local spoon=actor.SpoonMesh
            local ours=owner==pawn
            if live(spoon) then
                local parent=spoon:GetAttachParent()
                if live(parent) then
                    local rider=parent:GetOwner()
                    if live(rider) and rider:is_a(characters) then
                        if rider~=pawn then return end
                        ours=true
                    end
                    if parent==mesh then ours=true end
                end
                local holder=spoon:GetOwner()
                if live(holder) then
                    if holder:is_a(characters) and holder~=pawn then return end
                    if holder==pawn or holder:GetAttachParentActor()==pawn then ours=true end
                end
            end
            if not ours and d>145 then return end
            return {actor=actor,p=p,d=d,ours=ours}
        end)
        if ok and entry then candidates[#candidates+1]=entry end
    end
    table.sort(candidates,function(a,b)
        if a.ours~=b.ours then return a.ours end
        return a.d<b.d
    end)
    local best,next_best=candidates[1],candidates[2]
    if not best or (next_best and next_best.ours==best.ours and next_best.d-best.d<30) then return end
    if not best.ours then
        for _,other in ipairs(actors(characters)) do
            if other~=pawn and live(other) and gap(other:K2_GetActorLocation(),best.p)<150 and live(other.Mesh) then
                local ai=other.Mesh:GetAnimInstance()
                local clip=live(ai) and ai:GetCurrentActiveMontage()
                if live(clip) and clip:get_full_name():lower():find('cauldron',1,true) then return end
            end
        end
    end
    s.cauldron_actor=best.actor
    return best.actor
end
return M
