-- LOD0 of /Game/Assets/Items/Misc/SM_ItAm_Bolt: 513 cooked half-precision
-- vertices, X=-0.65576 at the nock and +49.0625 at the point (centimetres).
local M={}
local path='/Game/Assets/Items/Misc/SM_ItAm_Bolt.SM_ItAm_Bolt'
function M.placement(phase,hand,front,rear,progress,wrist,forward)
    local t=phase=='loaded' and 1 or math.min(1,math.max(0,progress or 0))
    local a,b=rear,front
    local x,y,z=front.X+(rear.X-front.X)*t,front.Y+(rear.Y-front.Y)*t,front.Z+(rear.Z-front.Z)*t
    local grip=-.65576171875
    if phase=='held' then
        x,y,z=hand.X,hand.Y,hand.Z
        grip=15 -- Hold the shaft immediately ahead of its fletching.
        if wrist and (hand.X-wrist.X)^2+(hand.Y-wrist.Y)^2+(hand.Z-wrist.Z)^2>1 then a,b=wrist,hand end
    end
    local dx,dy,dz=b.X-a.X,b.Y-a.Y,b.Z-a.Z
    if phase~='held' and forward then dx,dy,dz=forward.X,forward.Y,forward.Z end
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len<.1 then return end
    dx,dy,dz=dx/len,dy/len,dz/len
    return x-dx*grip,y-dy*grip,z-dz*grip,dx,dy,dz
end

function M.new(get_rig,pickup,api,live,vec,nocks)
    local function restore(entry)
        local mesh=entry.mesh
        if live(mesh) then
            if entry.visibility and mesh.bVisible==false then mesh:SetVisibility(true,false) end
            if entry.shadow and not mesh.bCastHiddenShadow then mesh.bCastHiddenShadow=true end
        end
    end
    local function hide_node(s)
        if live(s.node) and (s.visible or s.node.bVisible) then
            s.node:SetHiddenInGame(true,false);s.node:SetVisibility(false,false)
        end
        s.visible=false
    end
    local function remove_node(s)
        hide_node(s)
        if live(s.node) then s.node:K2_DestroyComponent(s.owner) end
        s.node=nil;s.owner=nil;s.rail=nil;s.rail_t=nil
    end
    local function finish(s)
        remove_node(s)
        for _,entry in pairs(s.leases) do restore(entry) end
        s.leases={}
    end
    local function parked(a,pawn,visual)
        if not live(a) then return false end
        local parent=a:GetAttachParentActor()
        if parent~=pawn and parent~=visual then return false end
        local movement=a.m_MovementComp
        if not live(movement) then return false end
        local v=movement.Velocity
        return v.X*v.X+v.Y*v.Y+v.Z*v.Z<=1
    end
    local function released(arrow)
        return live(pickup.runtime) and pickup.runtime:IsVRReleasedCrossbowBolt(arrow)
    end
    local function waiting(arrow)
        return live(arrow) and live(pickup.runtime) and pickup.runtime:IsVRWaitingCrossbowBolt(arrow)
    end
    local function conceal(entry)
        local mesh=entry.mesh
        -- A stock notch montage may turn the exact same mesh visible again.
        if mesh.bVisible then
            entry.visibility=true
            mesh:SetVisibility(false,false)
        end
        if mesh.bCastHiddenShadow then
            entry.shadow=true
            mesh.bCastHiddenShadow=false
        end
    end
    local function sync_native(s,pawn)
        local component,visual=pickup.crossbow_component(pawn)
        if not live(component) or not live(visual) then
            for a,entry in pairs(s.leases) do restore(entry);s.leases[a]=nil end
            return
        end
        local current=component:GetCurrentArrow()
        local count=0
        for a,entry in pairs(s.leases) do
            -- Retired, still-attached stock actors must not reappear merely
            -- because GetCurrentArrow changed for one engine frame.
            if not live(a) or not live(entry.mesh) or a.m_MeshComp~=entry.mesh or entry.visual~=visual
                or released(a) or (not parked(a,pawn,visual) and not waiting(a)) then
                restore(entry);s.leases[a]=nil
            else
                conceal(entry);count=count+1
            end
        end
        if (not parked(current,pawn,visual) and not waiting(current)) or s.leases[current]
            or released(current) then return end
        local mesh=current.m_MeshComp
        if live(mesh) and mesh.bVisible then
            -- Leave the stock visual in charge if an abnormal number of
            -- retired actors all remain attached to this weapon.
            if count>=6 then return false end
            local entry={mesh=mesh,visual=visual}
            s.leases[current]=entry;conceal(entry)
        end
    end
    return function(pawn,phase,hand,front,rear,progress,up,forward)
        local rig=get_rig()
        local s=rig.crossbow_bolt
        local shot=pickup.crossbow_shot
        local handoff=phase=='handoff'
        if not live(pawn) or (not handoff and (not front or not rear))
            or ((phase=='held' or phase=='drawing') and not hand)
            or (not handoff and phase~='empty' and phase~='held' and phase~='drawing' and phase~='loaded') then
            if s then finish(s);rig.crossbow_bolt=nil end
            return
        end
        if s and s.pawn~=pawn then finish(s);s=nil;rig.crossbow_bolt=nil end
        if handoff then
            if s and s.pawn==pawn and shot and shot.pawn==pawn then
                s.handoff=shot
                sync_native(s,pawn)
            end
            return
        end
        if s and s.handoff then
            local queued=s.handoff
            local waiting=queued==shot and live(queued.runtime) and queued.runtime:IsVRCrossbowRailPending(queued.serial)
            if waiting then
                -- The engine may still be waiting for the montage's notify
                -- after accepting the trigger. Keep the old socket concealed.
                if phase=='empty' or not queued.issued then phase='loaded' end
            else
                hide_node(s);sync_native(s,pawn);s.handoff=nil
            end
        elseif shot and shot.pending and not shot.issued then return end

        s=s or {pawn=pawn,leases={}};rig.crossbow_bolt=s
        if phase=='empty' then
            hide_node(s)
            local now=os.clock()
            if (shot and shot.priming) or not s.next_empty or now>=s.next_empty then
                s.next_empty=now+.12;sync_native(s,pawn)
            end
            return
        end
        s.next_empty=nil
        local driver=rig.hand_driver
        local owner=rig.weapon and rig.owned[rig.weapon]
        if not live(owner) then owner=(driver and rig.owned[driver.obj]) or s.owner end
        if not live(owner) then finish(s);return end
        if s.owner~=owner then remove_node(s) end
        if not live(s.node) then
            if not live(s.asset) then
                if s.retry and os.clock()<s.retry then return end
                s.retry=os.clock()+2;s.asset=pickup.ember_asset('StaticMesh',path)
                if not live(s.asset) then return end
            end
            s.math=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            s.hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
            local node=api:add_component_by_class(owner,api:find_uobject('Class /Script/Engine.StaticMeshComponent'))
            if not live(node) then return end
            s.owner=owner;s.node=node
            node:SetVisibility(false,false);node:SetMobility(2);node:SetCollisionEnabled(0)
            node:SetGenerateOverlapEvents(false);node.bCastHiddenShadow=false
            node:SetCastShadow(true);node:SetOwnerNoSee(false);node:SetHiddenInGame(false,false)
            if not node:SetStaticMesh(s.asset) then remove_node(s);return end
            -- A VR hand can use nonuniform bone or attachment scaling.
            node:SetAbsolute(true,true,true);node:SetWorldScale3D(vec(1,1,1))
        end
        if phase=='held' then
            if s.rail then
                s.node:K2_DetachFromComponent(1,1,1,false)
                s.node:SetAbsolute(true,true,true)
                s.rail=nil;s.rail_t=nil
            end
            local wrist=driver and live(driver.obj) and driver.wrist and driver.obj:GetSocketLocation(driver.wrist) or nil
            local x,y,z,dx,dy,dz=M.placement(phase,hand,front,rear,progress,wrist,forward)
            if not x then finish(s);return end
            s.node:K2_SetWorldLocationAndRotation(vec(x,y,z),s.math:MakeRotFromX(vec(dx,dy,dz)),false,s.hit,true)
        else
            -- Inherit the actual weapon's render-time transform; only move the
            -- nock locally as the skeletal mesh's draw morph advances.
            local rail=rig.weapon
            local n=nocks[rig.crossbow_fitted]
            if not live(rail) or not n then finish(s);return end
            if s.rail~=rail then
                if not s.node:K2_AttachToComponent(rail,'None',1,1,1,false) then finish(s);return end
                s.node:SetAbsolute(false,false,true)
                s.node:SetWorldScale3D(vec(1,1,1))
                local rotation=s.math:MakeRotFromXZ(vec(0,0,1),vec(-1,0,0))
                s.node:K2_SetRelativeRotation(rotation,false,s.hit,true)
                s.rail=rail;s.rail_t=nil
            end
            local t=phase=='loaded' and 1 or math.max(0,math.min(1,progress or 0))
            if s.rail_t~=t or s.rail_model~=n then
                local scale=rail:K2_GetComponentScale().Z
                if math.abs(scale)<.001 then finish(s);return end
                local pos=vec(n[1]+n[4]*t,n[2]+n[5]*t,n[3]+n[6]*t+.65576171875/scale)
                s.node:K2_SetRelativeLocation(pos,false,s.hit,true)
                s.rail_t=t;s.rail_model=n
            end
        end
        if sync_native(s,pawn)==false then hide_node(s);return end
        if not s.visible or not s.node.bVisible then
            s.node:SetHiddenInGame(false,false);s.node:SetVisibility(true,false);s.visible=true
        end
    end
end
return M
