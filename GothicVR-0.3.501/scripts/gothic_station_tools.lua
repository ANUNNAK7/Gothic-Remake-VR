-- Player-owned visuals. Recipe selection, resources and results stay with Gothic.
local M={}
-- UEVR makes the profile directory available while loading scripts, then
-- restores package.path before game callbacks. Retain the modules across ticks.
local effects_ok,effects=pcall(require,'gothic_station_effects')
local alchemy_ok,alchemy=pcall(require,'gothic_station_alchemy')
local cauldron_ok,cauldron=pcall(require,'gothic_station_cauldron')
local function cosmetic(s,loaded,module,...)
    if not loaded then s.cosmetic_error=tostring(module);return end
    local ok,instance=pcall(module.new,...)
    if ok then return instance end
    s.cosmetic_error=tostring(instance)
end
local spec={
    pan={asset='/Game/Assets/Items/Misc/SM_ItMi_Stuff_Pan_01',grip={x=0,y=0,z=2},tip={x=-2,y=0,z=41}},
    pot={asset='/Game/Assets/Environment/General/Decoration/SM_Cauldron_Coop',grip={x=-24,y=-37,z=126},tip={x=-14,y=-9,z=24}},
    alchemy={asset='/Game/Assets/Items/Misc/SM_ItMi_Alchemy_Flask',grip={x=0,y=0,z=16},tip={x=0,y=0,z=25}},
}
local food_asset='/Game/Assets/Environment/General/Food/Discards/Food_01/SM_Meat_Piece_A'
-- Six meat pieces in the original pan montage. Leave space for each portion
-- so a sustained tilt cannot push every mesh into the same visible position.
local portions={
    {-6.5,-5.8,18},{1.8,-7.5,73},{8.2,-2.1,131},
    {-8.1,2.6,159},{-.8,4.0,34},{6.4,6.7,103},
}
local alchemy_spoon='/Game/Assets/Environment/General/Decoration/SM_AlchemySpoon'
local S, cooldown, last_error
local function v(x,y,z) return {x=x,y=y,z=z} end
local function read(p) return v(p.X,p.Y,p.Z) end
local function add(a,b) return v(a.x+b.x,a.y+b.y,a.z+b.z) end
local function sub(a,b) return v(a.x-b.x,a.y-b.y,a.z-b.z) end
local function mul(a,k) return v(a.x*k,a.y*k,a.z*k) end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function cross(a,b) return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x) end
local function length(a) return math.sqrt(dot(a,a)) end
local function unit(a,fallback) local n=length(a);return n>.001 and mul(a,1/n) or fallback end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local zero,up=v(0,0,0),v(0,0,1)
local spoon_span=sub(spec.pot.grip,spec.pot.tip)
local spoon_axis=unit(spoon_span,up)
local function ue(s,p) return s.vec(p.x,p.y,p.z) end
local function asset(s,path)
    return s.asset('StaticMesh',path..'.'..path:match('[^/]+$'))
end
-- UEVR exposes get_full_name on UObjects. get_name is available on some
-- reflection descriptors, not on the actor and mesh instances in Shipping.
local function short_name(object)
    return object:get_full_name():match('[^.%s/:]+$') or ''
end
function M.classify(montage,station)
    local a,b=tostring(montage or ''):lower(),tostring(station or ''):lower()
    for _,name in ipairs({a,b}) do
        if name:find('waterpipe',1,true) then return 'waterpipe' end
        if name:find('cauldron',1,true) then return 'pot' end
        if name:find('alchem',1,true) then return 'alchemy' end
        if name:find('interact_campfire',1,true) or name:find('interactive_pan',1,true) or name:find('cook_pan',1,true)
            or name:find('interact_pan',1,true) or name:find('fryingpan',1,true)
            or name:find('space.pan',1,true) or name:find('cook.pan',1,true)
            or name:find('pandefault',1,true) then return 'pan' end
    end
end
function M.in_heat(p,c,was)
    local d=sub(p,c)
    local margin=was and 5 or 0
    return d.x*d.x+d.y*d.y <= (26+margin)^2 and d.z>=-9-margin and d.z<=30+margin
end
function M.confine(p,c,r)
    local d=sub(p,c)
    local k=math.min(1,r/math.max(.001,math.sqrt(d.x*d.x+d.y*d.y)))
    return v(c.x+d.x*k,c.y+d.y*k,c.z+clamp(d.z,-15,9))
end
function M.step_food(p,ax,ay,toss,dt)
    -- Fixed substeps make the rim and gravity behave alike at 30 and 90 Hz.
    p.time=(p.time or 0)+math.min(dt,.09)
    if toss then p.vz=math.max(p.vz,36) end
    local step=1/90
    while p.time+1e-9>=step do
        p.time=p.time-step
        p.vx=(p.vx+(ax-p.x*65)*step)*math.exp(-7*step)
        p.vy=(p.vy+(ay-p.y*65)*step)*math.exp(-7*step)
        p.x=p.x+p.vx*step;p.y=p.y+p.vy*step
        local r=math.sqrt(p.x*p.x+p.y*p.y)
        if r>2.2 then
            local nx,ny=p.x/r,p.y/r
            p.x,p.y=2.2*nx,2.2*ny
            local outward=math.max(0,p.vx*nx+p.vy*ny)
            p.vx,p.vy=p.vx-1.22*outward*nx,p.vy-1.22*outward*ny
        end
        p.vz=p.vz-360*step;p.h=p.h+p.vz*step
        if p.h<=0 then p.h=0;p.vz=p.vz< -23 and -p.vz*.21 or 0 end
    end
end
local pan_normal=unit(v(-1,0,-.132),v(-1,0,0))
local pan_tangent=v(-pan_normal.z,0,pan_normal.x)
local function meat_rotation(s,ext,angle)
    local co,si=math.cos(math.rad(angle)),math.sin(math.rad(angle))
    local a=v(pan_tangent.x*si,co,pan_tangent.z*si)
    local b=v(pan_tangent.x*co,-si,pan_tangent.z*co)
    -- Lay the broad face of the meat along the bowl, regardless of import axes.
    if ext.X<=ext.Y and ext.X<=ext.Z then a,b=pan_normal,a
    elseif ext.Y<=ext.Z then a,b=b,pan_normal end
    return s.km:MakeRotFromXY(ue(s,a),ue(s,b))
end
local function note(s,phase,why)
    if not json then return end
    local report={version='0.3.297',phase=phase,kind=s.kind,stage=s.stage,
        station=s.station_name,station_source=s.station_source,hand=s.side,anchor=s.anchor_name,
        grip_source=s.grip_source,grip_error=s.grip_error,pan_lookup_error=s.pan_lookup_error,
        left_grip=s.handles and s.handles.l and s.handles.l.source,
        right_grip=s.right_grip_source,
        soup_shader=(s.soup_updates or 0)>0,soup_updates=s.soup_updates,soup_error=s.soup_error,
        pieces=#(s.food or {}),two_hands=s.support~=nil,
        attached=s.attached or false,shown=s.shown or false,hot=s.hot or false,stirs=s.stirs or 0,shakes=s.shakes or 0,
        travel_cm=math.floor(s.travel or 0),max_grip_gap_cm=s.max_grip_gap,error=why,
        stock_hidden=#(s.leases or {}),cosmetic_error=s.cosmetic_error,
        spoon_right=s.spoon_shown or false,spoon_socket=s.spoon_socket,spoon_error=s.spoon_error,
        alchemy_hidden=s.alchemy_props and s.alchemy_props.borrowed,
        alchemy_hand_asset=s.alchemy_props and s.alchemy_props.last_hand_asset}
    pcall(json.dump_file,'gothic_vr_station.json',report,0)
    pcall(json.dump_file,'gothic_vr_station_'..s.kind..'.json',report,0)
end
local function release_soup(s)
    local lease=s.soup_lease
    s.soup_lease=nil
    if lease and s.live(lease.surface) and s.live(lease.original) and lease.surface:GetMaterial(0)==lease.mid then
        lease.surface:SetMaterial(0,lease.original)
    end
end
local function cleanup(s)
    if s.alchemy_props then pcall(s.alchemy_props.reset,s.alchemy_props,not not s.live(s.pawn)) end
    if not s.live(s.pawn) then
        if s.fx then pcall(s.fx.reset,s.fx,false) end
        return
    end
    if s.fx then pcall(s.fx.reset,s.fx,true) end
    if s.soup_lease then pcall(release_soup,s) end
    if s.soup_rotated and s.soup_rest and s.live(s.soup) then
        pcall(function() s.soup:K2_SetRelativeRotation(s.soup_rest,false,s.hit,true) end)
    end
    for _,node in ipairs(s.nodes) do
        if s.live(node) then pcall(function() node:K2_DestroyComponent(node:GetOwner()) end) end
    end
    for _,lease in ipairs(s.leases) do
        if s.live(lease.obj) then pcall(function()
            if lease.bone then lease.obj:UnHideBoneByName(lease.bone)
            else lease.obj:SetVisibility(true,false) end
        end) end
    end
end
function M.reset()
    if S then cleanup(S);note(S,'exit');S=nil end
    cooldown=nil;last_error=nil
end
function M.abandon()
    if S and S.fx then pcall(S.fx.reset,S.fx,false) end
    if S and S.alchemy_props then pcall(S.alchemy_props.reset,S.alchemy_props,false) end
    S=nil;cooldown=nil;last_error=nil
end
function M.grips()
    return S~=nil and (S.side=='l' or S.support~=nil), S~=nil and (S.side=='r' or S.support~=nil or S.spoon_shown==true)
end
function M.correction(side)
    return S and S.corrections and S.corrections[side]
end
function M.poses()
    if not S then return end
    if S.pan_pose then
        if S.pan_pose.side=='l' then return S.pan_pose,nil end
        return nil,S.pan_pose
    end
    local h=S.handles
    return h and h.l and h.l.pose,h and S.support and h.r and h.r.pose
end
local function make_node(s,mesh,owner)
    local obj=assert(uevr.api:add_component_by_class(owner,s.static_class),'Cannot create station visual')
    s.nodes[#s.nodes+1]=obj
    obj:SetVisibility(false,false);obj:SetMobility(2);obj:SetCollisionEnabled(0)
    obj:SetGenerateOverlapEvents(false);obj:SetCastShadow(true);obj:SetOwnerNoSee(false)
    assert(obj:SetStaticMesh(mesh),'Cannot set station mesh')
    obj:SetHiddenInGame(false,false)
    return obj
end
local function remember(s,c,name,bone)
    if c==s.tool then return end
    if not s.known[c] then
        s.known[c]=true
        s.originals[#s.originals+1]={obj=c,name=name,bone=bone}
    end
end
-- The animated asset includes the fire and the pan in a single component. Its
-- root stays at the fire while the pan bone and its food follow the animation.
local function pan_fire(s,c)
    local tr=c:K2_GetComponentToWorld()
    local p=s.km:TransformLocation(tr,s.vec(0,-1.75,18.77))
    s.anchor={x=p.X,y=p.Y,z=p.Z};s.anchor_name='SK_ItMi_Stuff_Pan_01_ALL:hearth'
end
local function recover_pan(s,ctx)
    if s.kind~='pan' or s.live(s.pan_component) or not s.live(ctx.mesh) then return end
    local now=s.now or 0
    if now<(s.next_pan_lookup or 0) then return end
    s.next_pan_lookup=now+((s.pan_passes or 0)<3 and 2 or 8)
    local api=uevr.api
    local lib=api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
    local spec='/Game/InteractiveObjects/Food/Interactive_Pan.Interactive_Pan_C'
    local bp=api:find_uobject('BlueprintGeneratedClass '..spec)
    local iclass=api:find_uobject('Class /Script/G1R.InteractiveComponent')
    local people=api:find_uobject('Class /Script/G1R.GothicCharacter')
    local palm={ctx.mesh:GetSocketLocation(ctx.left_wrist or 'hand_l'),ctx.mesh:GetSocketLocation(ctx.right_wrist or 'hand_r')}
    local function gap(a,b)
        return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
    end
    local choices,seen={},{}
    local function inspect(c,owner,from_world)
        if not s.live(c) or seen[c] or not s.live(owner) then return end
        seen[c]=true
        local asset=c.SkeletalMesh or c:GetSkeletalMeshAsset()
        if not s.live(asset) or short_name(asset):lower()~='sk_itmi_stuff_pan_01_all' or c:GetBoneIndex('pan')<0 then return end
        if not from_world then
            local world=lib:GetGameState(ctx.pawn)
            if not s.live(world) or lib:GetGameState(owner)~=world then return end
        end
        if people and owner:is_a(people) and owner~=ctx.pawn then return end
        local pos=c:GetSocketLocation('pan')
        local d=math.min(gap(pos,palm[1]),gap(pos,palm[2]))
        if gap(ctx.pawn:K2_GetActorLocation(),c:K2_GetComponentLocation())>215 then return end
        local has_clip,label=pcall(function()
            local ai=c:GetAnimInstance()
            local clip=s.live(ai) and ai:GetCurrentActiveMontage()
            return s.live(clip) and short_name(clip):lower()
        end)
        if has_clip and label=='object_interact_pan_montage_ai' then return end
        local player_clip=has_clip and label=='object_interact_pan_montage'
        if d>(player_clip and 90 or 34) then return end
        local user
        if iclass then
            local ok,val=pcall(function()
                local ic=owner:GetComponentByClass(iclass)
                return s.live(ic) and ic:GetActorToInteract() or nil
            end)
            if ok then user=val end
        end
        if s.live(user) and user~=ctx.pawn then return end
        choices[#choices+1]={c=c,owner=owner,d=d,ours=user==ctx.pawn or ctx.station==owner,player_clip=player_clip}
    end
    if bp then
        local list={}
        lib:GetAllActorsOfClass(ctx.pawn,bp,list)
        for _,actor in ipairs(list.result or list) do
            if s.live(actor) and gap(ctx.pawn:K2_GetActorLocation(),actor:K2_GetActorLocation())<245 then
                for _,c in ipairs(actor:K2_GetComponentsByClass(s.skel_class) or {}) do pcall(inspect,c,actor,true) end
            end
        end
    end
    if #choices==0 and (s.pan_passes or 0)<3 then
        -- Some streamed stations use a level actor instead of Interactive_Pan_C.
        -- At most three fallback component snapshots per pan session; identify
        -- the exact cooked model before any world or attachment checks.
        s.pan_passes=(s.pan_passes or 0)+1
        local items=s.skel_class:get_objects_matching(false)
        for _,c in ipairs(items or {}) do
            if s.live(c) and s.live(c.SkeletalMesh) and short_name(c.SkeletalMesh):lower()=='sk_itmi_stuff_pan_01_all' then
                pcall(inspect,c,c:GetOwner(),false)
            end
        end
    end
    table.sort(choices,function(a,b)
        if a.ours~=b.ours then return a.ours end
        if a.player_clip~=b.player_clip then return a.player_clip end
        return a.d<b.d
    end)
    local best,next_choice=choices[1],choices[2]
    if not best or (next_choice and best.ours==next_choice.ours and best.player_clip==next_choice.player_clip and next_choice.d-best.d<12) then return end
    if not best.ours then
        if not people then return end
        local neighbors={}
        lib:GetAllActorsOfClass(ctx.pawn,people,neighbors)
        for _,npc in ipairs(neighbors.result or neighbors) do
            if npc~=ctx.pawn and s.live(npc) and gap(npc:K2_GetActorLocation(),best.c:K2_GetComponentLocation())<180 and s.live(npc.Mesh) then
                local ai=npc.Mesh:GetAnimInstance()
                local montage=s.live(ai) and ai:GetCurrentActiveMontage()
                if s.live(montage) then
                    local label=short_name(montage):lower()
                    if label:find('campfire',1,true) or label:find('cookpan',1,true) or label:find('cook_pan',1,true) then
                        local handle=best.c:GetSocketLocation('pan')
                        if math.min(gap(handle,npc.Mesh:GetSocketLocation('hand_l')),gap(handle,npc.Mesh:GetSocketLocation('hand_r')))<=best.d+12 then return end
                    end
                end
            end
        end
    end
    pan_fire(s,best.c)
    remember(s,best.c,'sk_itmi_stuff_pan_01_all','pan')
    s.pan_component,s.pan_station=best.c,best.owner
    s.station_name=short_name(best.owner);s.station_source=best.player_clip and 'player_pan_montage' or 'pan_bone_at_animated_hand'
end
local function scan(s,ctx,attachments_only)
    -- Only inspect components belonging to this station or the local player.
    -- Child actors and animation-prop attachments can live outside GetComponentsByClass.
    local q,seen={},{}
    local function enqueue(o)
        if #q<180 and o~=s.tool and s.live(o) and not seen[o] then seen[o]=true;q[#q+1]=o end
    end
    if attachments_only then
        enqueue(ctx.mesh)
        -- A notify can register a render component with the pawn before its
        -- attachment to weapon_r is traversable on the next game frame.
        if ctx.pawn and s.live(ctx.pawn) then
            for _,component in ipairs(ctx.pawn:K2_GetComponentsByClass(s.static_class) or {}) do enqueue(component) end
        end
    else
        for _,actor in ipairs({ctx.station or false,ctx.pawn}) do
            if actor and s.live(actor) then
                for _,component in ipairs(actor:K2_GetComponentsByClass(s.scene_class) or {}) do enqueue(component) end
            end
        end
    end
    local head=1
    while head<=#q do
        local c=q[head];head=head+1
        for i=0,math.min(32,c:GetNumChildrenComponents())-1 do enqueue(c:GetChildComponent(i)) end
        if c:is_a(s.static_class) and s.live(c.StaticMesh) then
            local name=short_name(c.StaticMesh):lower()
            if s.kind=='pan' and (name=='sm_itmi_stuff_pan_01' or name=='sm_fryingpan_01_goldrushtools')
                or s.kind=='pot' and (name=='sm_ladle_01' or name=='sm_cauldron_coop' or name=='sm_itmi_coop') then
                remember(s,c,name)
            end
            if s.kind=='pot' and (name=='sm_cauldron_soup' or name=='sm_cauldron')
                and (not s.anchor or name=='sm_cauldron_soup') then
                local box=c.StaticMesh:GetBounds()
                local o,e=box.Origin,box.BoxExtent
                local tr=c:K2_GetComponentToWorld()
                local surf=name=='sm_cauldron_soup' and s.vec(.016,-2.086,74.75) or s.vec(o.X,o.Y,o.Z+e.Z*.67)
                s.anchor=read(s.km:TransformLocation(tr,surf))
                s.radius=clamp(math.min(e.X*math.abs(tr.Scale3D.X),e.Y*math.abs(tr.Scale3D.Y))*.63,9,30)
                s.anchor_name=name
            elseif s.kind=='pan' and (name=='sm_pan_fire_01' or name=='sm_campfire_01' or name=='sm_csandstonecampfire_01')
                and (not s.anchor or name=='sm_pan_fire_01') then
                local b=c.StaticMesh:GetBounds()
                s.anchor=read(s.km:TransformLocation(c:K2_GetComponentToWorld(),s.vec(b.Origin.X,b.Origin.Y,b.Origin.Z+b.BoxExtent.Z*.67)))
                s.anchor_name=name
            end
        elseif c:is_a(s.skel_class) and s.live(c.SkeletalMesh) then
            local n=short_name(c.SkeletalMesh):lower()
            if s.kind=='pan' and n=='sk_itmi_stuff_pan_01_all' then
                remember(s,c,n,'pan')
                if s.km and s.vec then pan_fire(s,c);s.pan_component=c end
            elseif s.kind=='alchemy' and n:find('alchemy_table',1,true) then
                s.table_mesh=c
            end
        end
    end
    if s.kind=='pan' and not s.live(s.pan_component) then
        local ok,err=pcall(recover_pan,s,ctx)
        if not ok then s.pan_lookup_error=tostring(err) end
    end
end
local function property(obj,name)
    if not obj then return end
    local ok,value=pcall(function() return obj[name] end)
    if ok then return value end
end
local function wrist(ctx,side,source)
    local left=side=='l'
    local obj=source or (left and ctx.left or ctx.right)
    local bone=left and ctx.left_wrist or ctx.right_wrist
    local finger=left and ctx.left_finger or ctx.right_finger
    local frame=obj:GetSocketTransform(bone,0)
    local p=read(frame.Translation)
    if finger then p=add(p,mul(unit(sub(read(obj:GetSocketLocation(finger)),p),zero),4)) end
    return frame,p
end
local function world(s,rot,grip,scale)
    local tr=s.km:MakeTransform(s.vec(0,0,0),rot,scale or s.one)
    tr.Translation=ue(s,sub(grip,read(s.km:TransformLocation(tr,s.grip_vec))))
    return tr
end
local function aim_spoon(s,axis,right)
    local ref=s.km:MakeTransform(s.vec(0,0,0),s.km:MakeRotFromXY(ue(s,axis),ue(s,right)),s.one)
    return s.km:Quat_Rotator(s.km:ComposeTransforms(s.inverse_spoon_basis,ref).Rotation)
end
local function hide(s,entry)
    if not s.attached or not s.live(s.tool) or not s.tool.bVisible or entry.obj==s.tool or not s.live(entry.obj) then return end
    local function borrow()
        if not entry.borrowed then
            entry.borrowed=true;s.leases[#s.leases+1]=entry
        end
    end
    if entry.bone then
        if entry.obj:GetBoneIndex(entry.bone)>=0 and not entry.obj:IsBoneHiddenByName(entry.bone) then
            borrow();entry.obj:HideBoneByName(entry.bone,0)
        end
    elseif entry.obj.bVisible then
        borrow();entry.obj:SetVisibility(false,false)
    end
end
local function attach_tool(s,tracker,path)
    assert(s.live(tracker),'Hand tracking root unavailable')
    local owner=tracker:GetOwner()
    assert(s.live(owner),'Hand tracking owner unavailable')
    local mesh=asset(s,path)
    assert(s.live(mesh),'Station tool mesh unavailable: '..path)
    local tool=make_node(s,mesh,owner)
    assert(tool:K2_AttachToComponent(tracker,'None',1,1,1,false),'Cannot attach tool to tracked hand')
    tool:SetAbsolute(false,false,true)
    return tool
end
local function prepare_spoon(s,ctx,authored_wrist,face)
    -- The hero montage mounts SM_AlchemySpoon on weapon_r without offsets.
    -- Preserve its rotation relative to hand_r; translation comes from the VR pinch.
    local source=authored_wrist
    local rot
    if ctx.mesh:DoesSocketExist('weapon_r') then
        rot=s.km:Quat_Rotator(ctx.mesh:GetSocketTransform('weapon_r',0).Rotation)
        s.spoon_socket='weapon_r'
    else
        source=wrist(ctx,'r')
        rot=s.km:MakeRotFromZX(s.vec(0,0,1),ue(s,mul(face,-1)))
        s.spoon_socket='upright'
    end
    local aligned=s.km:MakeTransform(source.Translation,rot,s.one)
    s.spoon_relative=s.km:ComposeTransforms(aligned,s.km:InvertTransform(source))
    s.spoon_tool=attach_tool(s,ctx.right_anchor,alchemy_spoon)
end
local function place_spoon(s,ctx)
    local right,grip=wrist(ctx,'r')
    local facing=s.km:ComposeTransforms(s.spoon_relative,right)
    -- The handle crosses the asset origin. Keep that point between the
    -- tracked thumb and index finger, independently of the left-hand flask.
    local tr=s.km:MakeTransform(ctx.right_pinch or ue(s,grip),s.km:Quat_Rotator(facing.Rotation),s.one)
    s.spoon_tool:K2_SetWorldTransform(tr,false,s.hit,true)
    if not s.spoon_shown then s.spoon_tool:SetVisibility(true,false);s.spoon_shown=true end
end
local function stock_pan_frame(s,e)
    if e.bone=='pan' then
        -- Mapping measured on the static mesh and the pan bone's vertices.
        local align=s.km:MakeRotFromXY(s.vec(0,0,1),s.vec(0,-1,0))
        local basis=s.km:MakeTransform(s.vec(0,0,0),align,s.one)
        return s.km:ComposeTransforms(basis,e.obj:GetSocketTransform(e.bone,0))
    elseif e.name=='sm_itmi_stuff_pan_01' then
        return e.obj:K2_GetComponentToWorld()
    end
end
local function fit_pan(s,ctx,native,reference,level)
    local km=s.km
    local obj=s.side=='r' and ctx.right or ctx.left
    local component=obj:K2_GetComponentToWorld()
    local relative=km:InverseTransformRotation(component,level)
    -- Express the game's cooking wrist relative to its pan, then apply that
    -- relation to the level VR pan. Never feed the posed wrist back into the
    -- controller rotation that carries the pan.
    local base=reference or km:MakeTransform(native.Translation,level,s.one)
    local wrist_local=km:InverseTransformRotation(base,km:Quat_Rotator(native.Rotation))
    local vr_basis=km:MakeTransform(s.vec(0,0,0),level,s.one)
    local pose={side=s.side,fingers={},wrist=km:InverseTransformRotation(component,km:TransformRotation(vr_basis,wrist_local))}
    for _,joint in ipairs(ctx[s.side=='r' and 'right_joints' or 'left_joints'] or {}) do
        local q=ctx.mesh:GetSocketTransform(joint.bone,3).Rotation
        pose.fingers[joint.bone:to_string()]={x=q.X,y=q.Y,z=q.Z,w=q.W}
    end
    if reference then
        local grip=km:TransformLocation(reference,s.grip_vec)
        local offset=km:InverseTransformDirection(native,ue(s,sub(read(grip),read(native.Translation))))
        if length(read(offset))<13 then s.pan_palm=offset end
    end
    s.pan_pose=pose
    s.pan_rotation=relative
    s.grip_source=reference and 'pan_and_hero' or 'hero_cooking_pose'
end
local function handle_fit(s,ctx,side,tool,face)
    local km=s.km
    local bone=side=='l' and ctx.left_wrist or ctx.right_wrist
    local wrist=ctx.mesh:GetSocketTransform(bone,0)
    local origin=read(wrist.Translation)
    local i=read(ctx.mesh:GetSocketLocation('index_01_'..side))
    local p=read(ctx.mesh:GetSocketLocation('pinky_01_'..side))
    local forward=sub(mul(add(i,p),.5),origin)
    local across=sub(i,p)
    if length(forward)<3 or length(forward)>16 or length(across)<2 or length(across)>12 then return end
    -- Index-to-pinky span and palm length define the same wrist reference on
    -- mirrored skeletons. The index finger sits toward the end of the handle.
    local basis=km:MakeRotFromZX(ue(s,across),ue(s,forward))
    local local_hand=km:InverseTransformRotation(km:MakeTransform(wrist.Translation,basis,s.one),km:Quat_Rotator(wrist.Rotation))
    local axis=s.kind=='pot' and read(km:TransformDirection(tool,ue(s,spoon_axis))) or up
    local lateral=v(-face.y,face.x,0)
    local aim=add(face,mul(lateral,side=='l' and .25 or -.25))
    if length(cross(aim,axis))<.1 then aim=lateral end
    local desired=km:MakeRotFromZX(ue(s,axis),ue(s,aim))
    local grip_basis=km:MakeTransform(wrist.Translation,desired,s.one)
    local offset=s.vec(length(forward)*.78,side=='l' and 1.9 or -1.9,0)
    local fit={pose={side=side,fingers={}},source=s.kind=='pot' and 'ladle_shaft' or 'flask_neck'}
    local wrist_world=km:TransformRotation(grip_basis,local_hand)
    local center_world=km:TransformDirection(grip_basis,offset)
    -- In the hero's cauldron montage SM_ItMi_Coop is mounted on weapon_r.
    -- Its -Z points up the handle, unlike the oblique shaft on the station
    -- mesh. Transfer the native grip only when the right palm is on that shaft.
    if side=='r' and ctx.mesh:DoesSocketExist('weapon_r') then
        local socket=ctx.mesh:GetSocketTransform('weapon_r',0)
        local rod=unit(read(km:TransformDirection(socket,s.vec(0,0,-1))),up)
        local pivot=sub(read(socket.Translation),origin)
        if length(pivot)<13 and math.abs(dot(unit(across,up),rod))>.70 then
            local guide=length(cross(rod,face))>.1 and face or lateral
            local stock=km:MakeTransform(wrist.Translation,km:MakeRotFromZX(ue(s,rod),ue(s,guide)),s.one)
            wrist_world=km:TransformRotation(grip_basis,km:InverseTransformRotation(stock,km:Quat_Rotator(wrist.Rotation)))
            center_world=km:TransformDirection(grip_basis,km:InverseTransformDirection(stock,ue(s,pivot)))
            for _,joint in ipairs(ctx.right_joints or {}) do
                local q=ctx.mesh:GetSocketTransform(joint.bone,3).Rotation
                fit.pose.fingers[joint.bone:to_string()]={x=q.X,y=q.Y,z=q.Z,w=q.W}
            end
            fit.source='hero_ladle_socket'
        end
    end
    fit.rotation=km:InverseTransformRotation(tool,wrist_world)
    fit.offset=km:InverseTransformDirection(tool,center_world)
    return fit
end
local function grip_center(s,fit,tool,wrist)
    return add(read(wrist.Translation),read(s.km:TransformDirection(tool,fit.offset)))
end
local function pose_handle(s,ctx,side,tool)
    local fit=s.handles and s.handles[side]
    if not fit then return end
    local hand=side=='l' and ctx.left or ctx.right
    local wanted=s.km:TransformRotation(tool,fit.rotation)
    fit.pose.wrist=s.km:InverseTransformRotation(hand:K2_GetComponentToWorld(),wanted)
    if side=='r' then s.right_grip_source=fit.source end
end
local function find_soup(s,ctx)
    if s.live(s.soup) then return end
    local owner=ctx.station
    if cauldron_ok and (not s.live(owner) or not s.live(property(owner,'SoupPlane'))) then owner=cauldron.find(s,ctx) end
    if not s.live(owner) then return end
    local surface=property(owner,'SoupPlane')
    if not s.live(surface) then return end
    local center=surface:K2_GetComponentLocation()
    if s.live(surface.StaticMesh) then
        center=s.km:TransformLocation(surface:K2_GetComponentToWorld(),surface.StaticMesh:GetBounds().Origin)
    end
    s.anchor=read(center);s.anchor_name='SoupPlane'
    s.soup=surface;s.pot_station=owner;s.station_name=short_name(owner)
    if owner~=ctx.station then s.station_source='nearby_cauldron_surface' end
    local r=surface.RelativeRotation
    s.soup_rest=s.km:MakeRotator(r.Roll,r.Pitch,r.Yaw);s.soup_yaw=0
    local ladle=property(owner,'SM_CauldronSpoon')
    if s.live(ladle) then remember(s,ladle) end
end
local function drive_soup(s,tr)
    if not s.live(s.soup) then return end
    local lease=s.soup_lease
    if lease and lease.surface~=s.soup then release_soup(s);lease=nil end
    if not lease or s.now>=(s.soup_check or 0) then
        local visible=s.soup:GetMaterial(0)
        if not lease or visible~=lease.mid or not s.live(lease.mid) then
            if s.now<(s.soup_retry or 0) or not s.live(visible) then return end
            s.soup_retry=s.now+1
            -- Gothic writes into SoupMID from its own spoon every tick. Give
            -- the surface a private instance of the same cooked material.
            local source=visible
            local stock=property(s.pot_station,'SoupMID')
            if visible==stock or short_name(visible):lower():find('materialinstancedynamic',1,true) then
                source=property(visible,'Parent')
                if not s.live(source) and visible==stock then
                    source=s.asset('MaterialInstanceConstant','/Game/Assets/Environment/General/Decoration/00_Materials/MI_Soup.MI_Soup')
                end
                if not s.live(source) then return end
            end
            local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
            local mid=s.soup:CreateDynamicMaterialInstance(0,source,'None')
            if not s.live(mid) or mid==visible then return end
            lease={surface=s.soup,original=visible,mid=mid,color=color}
            s.soup_lease=lease
            if source~=visible then
                -- Keep the current material values when borrowing the surface.
                pcall(function() mid:K2_CopyMaterialInstanceParameters(visible,true) end)
            end
        end
        s.soup_check=s.now+.5
    end
    -- Counterparts of the carried ladle's Hanging and Bottom sockets on the
    -- longer, oblique station mesh. The material expects world centimetres.
    local a=read(s.km:TransformLocation(tr,s.ladle_top))
    local b=read(s.km:TransformLocation(tr,s.ladle_bottom))
    if lease.a and length(sub(a,lease.a))<.05 and length(sub(b,lease.b))<.05 then return end
    local c=lease.color
    c.R,c.G,c.B,c.A=a.x,a.y,a.z,1
    lease.mid:SetVectorParameterValue('PointA',c)
    c.R,c.G,c.B=b.x,b.y,b.z
    lease.mid:SetVectorParameterValue('PointB',c)
    lease.a,lease.b=a,b
    s.soup_updates=(s.soup_updates or 0)+1
end
local function prepare(s,ctx)
    local api=uevr.api
    s.km=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    s.static_class=api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    s.skel_class=api:find_uobject('Class /Script/Engine.SkeletalMeshComponent')
    s.scene_class=api:find_uobject('Class /Script/Engine.SceneComponent')
    s.hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    s.one=s.vec(1,1,1)
    s.grip_vec=ue(s,spec[s.kind].grip);s.tip_vec=ue(s,spec[s.kind].tip)
    s.stage='station_components'
    scan(s,ctx)
    if s.kind=='pot' then
        local ok,err=pcall(find_soup,s,ctx)
        if not ok then s.soup_error=tostring(err) end
        -- Endcaps measured on SM_Cauldron_Coop. The contact constraint uses
        -- the centre of the bowl; the shader needs the full rod segment.
        s.ladle_top=s.vec(-24.75,-42.08,144.7);s.ladle_bottom=s.vec(-14.36,-8.43,20.45)
    end
    local face=read(ctx.pawn:GetActorForwardVector())
    local p0=read(ctx.pawn:K2_GetActorLocation())
    local owner=s.pot_station or ctx.station
    local station=s.live(owner) and read(owner:K2_GetActorLocation()) or nil
    if station then
        s.station_name=short_name(owner)
        local d=sub(station,p0);face=unit(v(d.x,d.y,0),face)
    end
    s.stage='grip_calibration'
    local ltr,lp=wrist(ctx,'l',ctx.mesh)
    local rtr,rp=wrist(ctx,'r',ctx.mesh)
    local reference,best_distance
    for _,e in ipairs(s.originals) do
        local mesh_frame=s.kind=='pan' and stock_pan_frame(s,e)
        if mesh_frame then
            local pos=read(s.km:TransformLocation(mesh_frame,s.grip_vec))
            local dl,dr=length(sub(pos,lp)),length(sub(pos,rp))
            local gap=math.min(dl,dr)
            if gap<26 and (not best_distance or gap<best_distance) then
                best_distance=gap;s.side=dl<dr and 'l' or 'r'
                reference=mesh_frame
            end
        end
    end
    local hand,grip=wrist(ctx,s.side)
    if not s.anchor and station then
        s.anchor=add(station,v(0,0,s.kind=='pot' and 76 or 20));s.anchor_name='station_origin'
    end
    local rot
    if s.kind=='pan' then
        rot=s.km:MakeRotFromZX(ue(s,face),s.vec(0,0,-1))
        local ok,err=pcall(fit_pan,s,ctx,s.side=='r' and rtr or ltr,reference,rot)
        if not ok then s.grip_error=tostring(err) end
    elseif s.kind=='pot' then
        local local_basis=s.km:MakeRotFromXY(ue(s,spoon_axis),s.vec(0,1,0))
        s.inverse_spoon_basis=s.km:InvertTransform(s.km:MakeTransform(s.vec(0,0,0),local_basis,s.one))
        -- Seat the hand on the shaft at its actual height above the liquid.
        -- Fixing every user at its far end would pull a seated player's wrist
        -- away from the controller on the very first frame.
        local reach=s.anchor and length(sub(grip,s.anchor)) or length(spoon_span)*.65
        s.shaft_grip=clamp(reach,20,length(spoon_span))
        s.grip_vec=ue(s,add(spec.pot.tip,mul(spoon_axis,s.shaft_grip)))
        local incline=unit(v(-face.x,-face.y,.9),up)
        local along=s.anchor and unit(sub(grip,s.anchor),incline) or incline
        rot=aim_spoon(s,along,v(-face.y,face.x,0))
    else
        rot=s.km:MakeRotFromZX(s.vec(0,0,1),ue(s,face))
    end
    local pose=s.km:MakeTransform(hand.Translation,rot,s.one)
    s.relative=s.km:ComposeTransforms(pose,s.km:InvertTransform(hand))
    if s.kind~='pan' then
        s.handles={}
        for _,side in ipairs(s.kind=='pot' and {'l','r'} or {'l'}) do
            local ok,fit=pcall(handle_fit,s,ctx,side,pose,face)
            if ok then s.handles[side]=fit else s.grip_error=tostring(fit) end
        end
        if s.handles.l then s.handle_rotation=s.km:InverseTransformRotation(ctx.left:K2_GetComponentToWorld(),rot) end
    end
    s.stage='tracked_attachment'
    local tracker=s.side=='l' and ctx.left_anchor or ctx.right_anchor
    -- Share the motion-controller root with the visible hand. The VR compositor
    -- applies its late pose to both. Parenting to the corrected spoon hand
    -- instead would apply its rim displacement twice.
    s.tool=attach_tool(s,tracker,spec[s.kind].asset)
    s.attached=true
    if s.kind=='alchemy' then
        local ok,err=pcall(prepare_spoon,s,ctx,rtr,face)
        if not ok then s.spoon_error=tostring(err) end
        s.alchemy_props=cosmetic(s,alchemy_ok,alchemy,s,ctx)
    end
    if s.kind=='pan' then
        local meat=asset(s,food_asset);assert(s.live(meat),'Pan food mesh unavailable')
        local b=meat:GetBounds()
        s.food_scale=3.15/math.max(.2,b.BoxExtent.X,b.BoxExtent.Y,b.BoxExtent.Z)
        s.food_origin=read(b.Origin)
        s.food_height=math.min(b.BoxExtent.X,b.BoxExtent.Y,b.BoxExtent.Z)*s.food_scale
        for i,portion in ipairs(portions) do
            local node=make_node(s,meat,s.tool:GetOwner())
            assert(node:K2_AttachToComponent(s.tool,'None',1,1,1,false),'Cannot attach food to pan')
            local size=s.food_scale
            local tr=s.km:MakeTransform(s.vec(0,0,0),meat_rotation(s,b.BoxExtent,portion[3]),s.vec(size,size,size))
            local origin=read(s.km:TransformLocation(tr,ue(s,s.food_origin)))
            node:K2_SetRelativeTransform(tr,false,s.hit,true)
            s.food[i]={node=node,origin=origin,cx=portion[1],cy=portion[2],x=0,y=0,h=0,vx=0,vy=0,vz=0}
        end
    end
    s.fx=cosmetic(s,effects_ok,effects,{live=s.live,pawn=s.pawn,
        station=function() return s.pan_station or s.pot_station or s.station end,asset=s.asset,vec=s.vec})
end
local function motion(s,point,dt)
    local delta=s.prev and sub(point,s.prev)
    s.prev=point
    if not delta or dt>.13 or length(delta)>55 then s.velocity=zero;return zero end
    local raw=mul(delta,1/dt)
    local velocity=add(s.velocity,mul(sub(raw,s.velocity),1-math.exp(-dt*18)))
    local accel=mul(sub(velocity,s.velocity),1/dt);s.velocity=velocity
    return accel
end
local function steer(s,ctx,raw,grip,dt)
    local right_hand,other=wrist(ctx,'r')
    local right_fit=s.handles and s.handles.r
    if right_fit then other=grip_center(s,right_fit,raw,right_hand) end
    local axis=read(s.km:TransformDirection(raw,ue(s,spoon_axis)))
    local off=sub(other,grip)
    -- Either side of the left palm can hold the remaining physical shaft.
    local distance=clamp(-dot(off,axis),s.shaft_grip-length(spoon_span),s.shaft_grip-12)
    local near=length(add(off,mul(axis,distance)))
    if not ctx.grip_right or length(off)>132 then s.support=nil
    elseif not s.support and math.abs(distance)>=9 and near<14 then s.support=distance end
    if s.support then
        local target=unit(mul(sub(grip,other),s.support<0 and -1 or 1),axis)
        s.tilt=unit(add(s.tilt or axis,mul(sub(target,s.tilt or axis),1-math.exp(-dt*22))),axis)
        local right=read(s.km:TransformDirection(raw,s.vec(0,1,0)))
        local rot=aim_spoon(s,s.tilt,right)
        raw=world(s,rot,grip)
        if s.handles and s.handles.l then
            grip=grip_center(s,s.handles.l,raw,ctx.left:GetSocketTransform(ctx.left_wrist,0))
            raw=world(s,rot,grip)
        end
        if right_fit then other=grip_center(s,right_fit,raw,right_hand) end
    else s.tilt=nil end
    local tip=read(s.km:TransformLocation(raw,s.tip_vec))
    -- During streaming the interaction can be known before the soup geometry.
    -- Keep both grips live; apply the rim only when it has a world-space centre.
    local bounded=s.anchor and M.confine(tip,s.anchor,s.radius or 24) or tip
    local correction=sub(bounded,tip)
    raw.Translation=ue(s,add(read(raw.Translation),correction))
    s.corrections.l=correction
    if s.support then
        local hold=s.km:TransformLocation(raw,ue(s,sub(read(s.grip_vec),mul(spoon_axis,s.support))))
        s.corrections.r=sub(read(hold),other)
    end
    if not s.anchor then return raw,grip end
    local radial=sub(bounded,s.anchor)
    if s.radial then
        local cross=s.radial.x*radial.y-s.radial.y*radial.x
        local dotxy=s.radial.x*radial.x+s.radial.y*radial.y
        if radial.x^2+radial.y^2>16 and dotxy>0 then
            local angle=math.atan(cross,dotxy)
            if math.abs(angle)<.9 then
                if not s.soup_lease and s.soup_rest and s.live(s.soup) and math.abs(angle)>.001 then
                    s.soup_yaw=(s.soup_yaw+math.deg(angle))%360
                    local local_turn=s.km:MakeRotator(0,0,s.soup_yaw)
                    s.soup:K2_SetRelativeRotation(s.km:ComposeRotators(local_turn,s.soup_rest),false,s.hit,true)
                    s.soup_rotated=true
                end
                s.sweep=s.sweep+angle
                if math.abs(s.sweep)>.65 and s.now>=s.next_stir then
                    s.gesture='stir';s.sweep=0;s.next_stir=s.now+.28;s.stir_until=s.now+.65;s.stirs=s.stirs+1
                end
            end
        end
    end
    s.radial=radial
    return raw,grip
end
local function step(s,ctx)
    local dt=clamp(ctx.dt or 0,.001,.20)
    s.now=s.now+dt;s.corrections={}
    local hand,grip=wrist(ctx,s.side)
    if s.pan_palm then grip=add(read(hand.Translation),read(s.km:TransformDirection(hand,s.pan_palm))) end
    if s.last_grip then
        local delta=length(sub(grip,s.last_grip))
        if delta<55 then s.travel=(s.travel or 0)+delta end
    end
    s.last_grip=grip
    local rot
    if s.handle_rotation then
        rot=s.km:TransformRotation(ctx.left:K2_GetComponentToWorld(),s.handle_rotation)
    elseif s.pan_rotation then
        local obj=s.side=='r' and ctx.right or ctx.left
        rot=s.km:TransformRotation(obj:K2_GetComponentToWorld(),s.pan_rotation)
    else rot=s.km:Quat_Rotator(s.km:ComposeTransforms(s.relative,hand).Rotation) end
    local tr=world(s,rot,grip)
    if s.handles and s.handles.l then
        local center=grip_center(s,s.handles.l,tr,hand)
        tr.Translation=ue(s,add(read(tr.Translation),sub(center,grip)))
        grip=center
    end
    if s.kind=='pot' then tr,grip=steer(s,ctx,tr,grip,dt) end
    if s.handles then
        pose_handle(s,ctx,'l',tr)
        if s.support then pose_handle(s,ctx,'r',tr) end
    end
    s.tool:K2_SetWorldTransform(tr,false,s.hit,true)
    if s.kind=='pot' then
        if not s.live(s.soup) and s.now>=(s.next_soup_lookup or 0) then
            s.next_soup_lookup=s.now+1
            local ok,err=pcall(find_soup,s,ctx)
            if not ok then s.soup_error=tostring(err) end
        end
        if s.now>=(s.soup_error_until or 0) then
            local ok,err=pcall(drive_soup,s,tr)
            if not ok then
                pcall(release_soup,s)
                s.soup_error=tostring(err);s.soup_error_until=s.now+3
            end
        end
    end
    if s.now>=(s.next_measure or 0) then
        s.next_measure=s.now+.5
        local actual=read(s.km:TransformLocation(s.tool:K2_GetComponentToWorld(),s.grip_vec))
        local expected=add(grip,s.corrections[s.side] or zero)
        local gap=length(sub(actual,expected))
        s.max_grip_gap=math.max(s.max_grip_gap or 0,math.floor(gap*10+.5)/10)
    end
    if not s.shown then s.tool:SetVisibility(true,false) end
    if s.spoon_tool and not s.spoon_error then
        local ok,err=pcall(place_spoon,s,ctx)
        if not ok then
            s.spoon_error=tostring(err);s.spoon_shown=false
            if s.live(s.spoon_tool) then s.spoon_tool:SetVisibility(false,false) end
        end
    end
    if s.now>=(s.next_visibility or 0) then
        s.next_visibility=s.now+.25
        if s.kind~='alchemy' and s.now>=(s.next_props or .5) then
            -- Animation notifies can attach or replace the pan/ladle after entry.
            s.next_props=s.now+1
            local ok,err=pcall(scan,s,ctx,true)
            if not ok then s.cosmetic_error=tostring(err) end
        end
        for _,e in ipairs(s.originals) do
            if s.kind=='pan' and s.grip_source~='pan_and_hero' and not e.pose_checked and s.live(e.obj) then
                e.pose_checked=true
                local ok,err=pcall(function()
                    local reference=stock_pan_frame(s,e)
                    if not reference then return end
                    local native,palm=wrist(ctx,s.side,ctx.mesh)
                    local handle=read(s.km:TransformLocation(reference,s.grip_vec))
                    -- Animation notifies may bring the player's model in late.
                    -- Adopt its grip without changing the already tracked pan.
                    if length(sub(handle,palm))<26 then fit_pan(s,ctx,native,reference,rot) end
                end)
                if not ok then s.grip_error=tostring(err) end
            end
            local ok,err=pcall(hide,s,e)
            if not ok then s.cosmetic_error=tostring(err) end
        end
        if s.alchemy_props then
            local ok,err=pcall(s.alchemy_props.update,s.alchemy_props,s.now)
            if not ok then s.cosmetic_error=tostring(err) end
        end
    end
    local tip=read(s.km:TransformLocation(tr,s.tip_vec))
    local accel=motion(s,tip,dt)
    if s.kind=='pan' then
        s.hot=s.anchor and M.in_heat(tip,s.anchor,s.hot) or false
        local local_force=read(s.km:InverseTransformDirection(tr,ue(s,sub(v(0,0,-380),accel))))
        local toss=accel.z>580 and s.velocity.z>28 and s.now>s.next_toss
        if toss then s.next_toss=s.now+.48;s.gesture='toss' end
        -- Mesh normal points towards -X. The two in-plane directions are Y and Z.
        for _,p in ipairs(s.food) do
            M.step_food(p,clamp(local_force.y,-800,800),clamp(local_force.z,-800,800),toss,dt)
            local y,z=p.cx+p.x,p.cy+p.y
            local floor=v(2.074-.132*(1+z),y,41+z)
            local point=sub(add(floor,mul(pan_normal,s.food_height+p.h)),p.origin)
            if not p.last or length(sub(point,p.last))>.015 then
                p.node:K2_SetRelativeLocation(ue(s,point),false,s.hit,true);p.last=point
            end
            if not s.shown then p.node:SetVisibility(true,false) end
        end
    elseif s.kind=='alchemy' then
        local speed=length(s.velocity)
        if speed>32 then
            local dir=mul(s.velocity,1/speed)
            if s.last_dir and dot(dir,s.last_dir)<-.42 and s.now-s.last_move<.6 and s.now>=s.next_shake then
                s.gesture='shake';s.shakes=s.shakes+1;s.next_shake=s.now+.30;s.shaken_until=s.now+.55
            end
            s.last_dir=dir;s.last_move=s.now
        end
    end
    local active=s.hot or (s.stir_until or 0)>s.now or (s.shaken_until or 0)>s.now
    if s.fx then
        local ok,err=pcall(s.fx.update,s.fx,s.kind,s.tool,active or false,s.now,spec[s.kind].tip)
        if ok and s.gesture then ok,err=pcall(s.fx.trigger,s.fx,s.gesture,s.now) end
        if not ok then
            s.cosmetic_error=tostring(err)
            pcall(s.fx.reset,s.fx,true);s.fx=nil
        end
    end
    s.gesture=nil
    s.shown=true
end
function M.update(ctx)
    if not ctx or not spec[ctx.kind] or not ctx.live(ctx.pawn) or not ctx.live(ctx.left)
        or not ctx.live(ctx.right) or not ctx.live(ctx.mesh) or not ctx.left_wrist or not ctx.right_wrist then
        M.reset();return false
    end
    if S and (S.kind~=ctx.kind or S.pawn~=ctx.pawn or S.station~=ctx.station or not ctx.live(S.tool)) then M.reset() end
    if cooldown then
        cooldown=cooldown-math.min(ctx.dt or .016,.15)
        if cooldown>0 then return false end
        cooldown=nil
    end
    local fresh=not S
    if fresh then
        S={kind=ctx.kind,pawn=ctx.pawn,station=ctx.station,station_source=ctx.station_source,live=ctx.live,asset=ctx.asset,vec=ctx.vec,
            side=ctx.kind=='pan' and 'r' or 'l',leases={},known={},originals={},nodes={},food={},now=0,velocity=zero,
            next_toss=0,next_stir=0,next_shake=0,sweep=0,stirs=0,shakes=0}
    end
    local ok,err=pcall(function()
        if fresh then prepare(S,ctx) end
        S.stage='tracked_motion'
        step(S,ctx)
    end)
    if not ok then
        local why=tostring(err)
        if why~=last_error then note(S,'unavailable',why) end
        cleanup(S);S=nil;last_error=why;cooldown=2
        return false
    end
    if fresh then note(S,'active');last_error=nil
    elseif S.now>=(S.next_report or 3) then
        S.next_report=S.now+5
        note(S,'active')
    end
    return true
end
return M
