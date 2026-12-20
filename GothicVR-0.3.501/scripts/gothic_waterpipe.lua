-- The bowl and hose are one stock skinned mesh. Its original keeps playing
-- the paired montage and remains the source of the fixed base and hose curve.
local M={}
local pipe
local lookup
local recent,last_note={},nil
local grip_x,lip_x=29,39.6 -- cm along wire_08; rigid LOD0 vertices end at +39.68
-- Parent-local rotations from A_Man_WaterPipe_Pose01_IdleBreaker_01,
-- frame 160. Only the right finger joints come from the smoking animation.
local smoking_fingers={
    index={{-.09331,-.00572,.40002,.91172},{0,0,.59083,.80679},{.07456,-.01354,.48566,.87086}},
    middle={{.01030,-.07041,.56689,.82072},{.00383,.01725,.67871,.73420},{0,0,.30526,.95227}},
    ring={{.06853,-.15154,.54855,.81941},{.02257,.01436,.55983,.82818},{.02043,.01727,.23176,.97240}},
    pinky={{.16161,-.07215,.34428,.92203},{.01354,.02320,.37982,.92467},{.00707,.02576,.16564,.98582}},
    thumb={{-.92179,-.33778,-.05106,.18331},{0,0,.14705,.98913},{0,0,.12645,.99197}}
}
function M.grip(joints)
    if not joints or #joints~=15 then return end
    local pose={side='r',tracked_wrist=true,fingers={}}
    for _,joint in ipairs(joints) do
        local digit=smoking_fingers[joint.finger]
        local q=digit and digit[joint.segment]
        if not q then return end
        pose.fingers[joint.bone:to_string()]={x=q[1],y=q[2],z=q[3],w=q[4]}
    end
    return pose
end
local work={loop01=true,smoking01=true,smoking02=true,cough=true,lookaround=true,
    smallpuff=true,scratch=true,scratchface=true}
function M.working(section) return work[section]==true end

-- The native smoking task explicitly sets its used actor as the player's view
-- target. Sitting interactions can run their montage on a different mesh from
-- the one used for the clothing/body copy.
function M.owner(pawn,controller,known,active,frame,live)
    if not lookup or lookup.pawn~=pawn then lookup={pawn=pawn,due=0} end
    local q=lookup
    if frame<q.due and q.known==known and q.active==active then
        if live(q.actor) then return q.actor,q.from end
        return nil,q.from
    end
    q.due=frame+((active or known) and 8 or 15);q.known=known;q.active=active;q.actor=nil;q.from=nil
    local function check(actor)
        return live(actor) and actor~=pawn and actor:get_full_name():lower():find('waterpipe',1,true)
    end
    local ok,view=pcall(function()
        local target=controller:GetViewTarget()
        if check(target) then return target end
    end)
    if ok and view then q.actor=view;q.from='player_view_target';return view,q.from end
    if not active and not known then q.task_actor=nil;q.next_task=nil;return end
    if not q.next_task or frame>=q.next_task then
        q.next_task=frame+30
        local matched,actor=pcall(function()
            local cls=uevr.api:find_uobject('ASClass /Script/Angelscript.AbilityTask_Interaction_Human_Smoke_Ground')
            local ai=pawn.CharacterState:GetCharacterAI()
            if not cls or not live(ai) then return end
            for _,task in ipairs(ai:GetActiveTasksOfClass(cls) or {}) do
                if live(task) and task:GetSelf()==pawn then
                    local used=task:GetUsedActor()
                    if check(used) then return used end
                end
            end
        end)
        if matched and actor then q.task_actor=actor else q.task_actor=nil end
    end
    if live(q.task_actor) then q.actor=q.task_actor;q.from='player_active_task';return q.actor,q.from end
    if not known then
        local read,hero_pipe=pcall(function()
            local current=pawn:GetCurrentMontage()
            return live(current) and current:get_full_name():lower():find('/waterpipe/',1,true)~=nil
        end)
        if read and hero_pipe then q.from='player_montage';return nil,q.from end
    end
end

function M.draw(s,distance,dt)
    dt=math.max(0,math.min(dt or 0,.1))
    if s.delay then
        s.delay=s.delay-dt
        if s.delay<=0 then s.delay=nil;return true end
    end
    if distance>23 then s.ready=true;s.contact=0
    elseif s.ready and distance<12 and not s.delay then
        s.contact=(s.contact or 0)+dt
        if s.contact>=.18 then s.ready=false;s.contact=0;s.delay=.72 end
    else s.contact=0 end
    return false
end

function M.note(phase,why,s)
    local key=phase..tostring(why)
    if key==last_note and phase~='exhale' then return end
    last_note=key
    local row={phase=phase,detail=why,hand='right',grip_gap_cm=s and s.gap,exhalations=s and s.puffs}
    recent[#recent+1]=row
    if #recent>10 then table.remove(recent,1) end
    if json then pcall(json.dump_file,'gothic_vr_waterpipe.json',{version='0.3.366',recent=recent},2) end
end
local function report(s,phase,why)
    M.note(phase,why,s)
end
function M.reset(abandon)
    local s=pipe;pipe=nil
    if abandon then lookup=nil end
    if not s or abandon then return end
    if s.live(s.source) then
        if s.hidden then pcall(function() s.source:SetVisibility(true,false) end) end
        if s.tick~=nil then pcall(function() s.source.VisibilityBasedAnimTickOption=s.tick end) end
    end
    if s.proxy then pcall(s.destroy,s.proxy) end
    for component in pairs(s.muted or {}) do
        if s.live(component) then pcall(function() component:SetVisibility(true,false) end) end
    end
    if s.live(s.puff) then pcall(function() s.puff:Deactivate();s.puff:K2_DestroyComponent(s.puff:GetOwner()) end) end
end
local function cdo(path) return uevr.api:find_uobject('Class /Script/'..path):get_class_default_object() end
local function prepare(s,c)
    local cls=uevr.api:find_uobject('Class /Script/Engine.SkeletalMeshComponent')
    for _,o in ipairs(c.station:K2_GetComponentsByClass(cls) or {}) do
        if s.live(o) and s.live(o.SkeletalMesh) and o.SkeletalMesh:get_full_name():lower():gsub('%z',''):match('%.sk_waterpipe$')
            and o:GetBoneIndex('wire_08')>=0 and o.bVisible and not o.bHiddenInGame then
            s.source=o;break
        end
    end
    assert(s.source,'No active SK_waterpipe on player station')
    local source=s.source
    s.km=cdo('Engine.KismetMathLibrary')
    s.proxy=c.spawn(c.pawn,'PoseableMeshComponent',source.SkeletalMesh,nil,true)
    assert(s.proxy:K2_AttachToComponent(source,'None',2,2,2,false),'Pipe attachment failed')
    for i=0,source:GetNumMaterials()-1 do s.proxy:SetMaterial(i,source:GetMaterial(i)) end
    s.tick=source.VisibilityBasedAnimTickOption
    source.VisibilityBasedAnimTickOption=0
    s.weights={.025,.075,.17,.32,.55,.82,1}
    s.bones={}
    for i=2,8 do s.bones[i]=string.format('wire_%02d',i) end
end
-- The lip is at +X of wire_08. It leaves the fist on the thumb/index
-- side. The second axis keeps the hose twist relative to the palm.
local function hand_frame(km,c,wrist)
    if not c.right_index or not c.right_pinky then return end
    local i=c.right:GetSocketLocation(c.right_index)
    local p=c.right:GetSocketLocation(c.right_pinky)
    local x,y,z=i.X-p.X,i.Y-p.Y,i.Z-p.Z
    local width=math.sqrt(x*x+y*y+z*z)
    if width<.5 then return end
    x,y,z=x/width,y/width,z/width
    local a,b,d=(i.X+p.X)*.5-wrist.X,(i.Y+p.Y)*.5-wrist.Y,(i.Z+p.Z)*.5-wrist.Z
    local dot=x*a+y*b+z*d
    a,b,d=a-dot*x,b-dot*y,d-dot*z
    local length=math.sqrt(a*a+b*b+d*d)
    if length<.5 then return end
    a,b,d=a/length,b/length,d/length
    -- The 314 reference point was in the plane of the metacarpal bones.
    -- Seat the shaft inside the curved fingers, distal and on the palmar
    -- side. Both offsets scale with the span of the knuckles.
    local forward,palmar=.17*width,.32*width
    local offset=c.vec(forward*a+palmar*(b*z-d*y),forward*b+palmar*(d*x-a*z),forward*d+palmar*(a*y-b*x))
    return km:MakeRotFromXY(c.vec(x-.18*a,y-.18*b,z-.18*d),c.vec(a,b,d)),offset
end
local function project(s,c)
    local km=s.km
    local hand=c.right:GetSocketTransform(c.right_wrist,0)
    local stock_end=s.source:GetSocketTransform('wire_08',0)
    local wrist=hand.Translation
    local fingers=c.right:GetSocketLocation(c.right_finger or c.right_wrist)
    local grasp=c.vec(.28*wrist.X+.72*fingers.X,.28*wrist.Y+.72*fingers.Y,.28*wrist.Z+.72*fingers.Z)
    local rotation,offset=hand_frame(km,c,wrist)
    local end_at
    if rotation then
        grasp=c.vec(grasp.X+offset.X,grasp.Y+offset.Y,grasp.Z+offset.Z)
        end_at=km:MakeTransform(grasp,rotation,stock_end.Scale3D)
    else
        if not s.end_in_hand then
            local stock=c.mesh:GetSocketTransform(c.right_wrist,0)
            s.end_in_hand=km:ComposeTransforms(stock_end,km:InvertTransform(stock))
        end
        end_at=km:ComposeTransforms(s.end_in_hand,hand)
    end
    local before=km:TransformLocation(end_at,c.vec(grip_x,0,0))
    local origin=end_at.Translation
    -- The mouthpiece is nearly 40 cm long beyond its last bone. Translating
    -- the stock wrist alone leaves the visible handle at the NPC pose's offset.
    end_at.Translation=c.vec(origin.X+grasp.X-before.X,origin.Y+grasp.Y-before.Y,origin.Z+grasp.Z-before.Z)
    local delta=km:ComposeTransforms(km:InvertTransform(stock_end),end_at)
    s.proxy:CopyPoseFromSkeletalComponent(s.source)
    for i=2,8 do
        local bone=s.bones[i]
        local to=end_at
        if i<8 then
            local from=s.source:GetSocketTransform(bone,0)
            to=km:TLerp(from,km:ComposeTransforms(from,delta),s.weights[i-1],0)
        end
        s.proxy:SetBoneTransformByName(bone,to,0)
    end
    if not s.hidden then
        s.proxy:SetHiddenInGame(false,false);s.proxy:SetVisibility(true,false)
        s.source:SetVisibility(false,false);s.hidden=true
    end
    local tr=s.proxy:GetSocketTransform('wire_08',0)
    local actual=km:TransformLocation(tr,c.vec(grip_x,0,0))
    s.gap=math.sqrt((actual.X-grasp.X)^2+(actual.Y-grasp.Y)^2+(actual.Z-grasp.Z)^2)
    if not s.live(c.tracker) then return end
    local mouth=km:TransformLocation(c.tracker:K2_GetComponentToWorld(),c.vec(4,0,-8))
    local tip=km:TransformLocation(tr,c.vec(lip_x,0,0))
    local x,y,z=tip.X-mouth.X,tip.Y-mouth.Y,tip.Z-mouth.Z
    return math.sqrt(x*x+y*y+z*z),mouth
end
local function exhale(s,c,mouth)
    local path='/Game/Assets/VFX/Particles/Ambient/CharacterFX/PS_CharacterFX_Smoke_Breath_03'
    s.asset=s.live(s.asset) and s.asset or c.asset('NiagaraSystem',path..'.PS_CharacterFX_Smoke_Breath_03')
    assert(s.live(s.asset),'Waterpipe breath system unavailable')
    if s.live(s.puff) then s.puff:Deactivate();s.puff:K2_DestroyComponent(s.puff:GetOwner()) end
    s.puff=cdo('Niagara.NiagaraFunctionLibrary'):SpawnSystemAtLocation(c.pawn,s.asset,mouth,
        c.tracker:K2_GetComponentRotation(),c.vec(3.4,3.4,3.4),true,true,0,false)
    assert(s.live(s.puff),'Waterpipe exhale spawn failed')
    s.puffs=(s.puffs or 0)+1;report(s,'exhale')
end
-- Both native human montages contain TimedNiagaraEffectAdvanced breath
-- notifies. Their components are attached to this character's source mesh.
-- Gate those two systems only; the pipe's ambient smoke and nearby NPCs keep
-- their own effects. The manually spawned puff lives in world space.
local function mute_montage_breath(s,c)
    s.check=(s.check or 0)-(c.dt or 0)
    if s.check>0 then return end
    s.check=.10
    s.niagara=s.niagara or uevr.api:find_uobject('Class /Script/Niagara.NiagaraComponent')
    if not s.niagara then return end
    s.muted=s.muted or {}
    for o in pairs(s.muted) do if not s.live(o) then s.muted[o]=nil end end
    for i=0,c.mesh:GetNumChildrenComponents()-1 do
        local o=c.mesh:GetChildComponent(i)
        if s.live(o) and o:is_a(s.niagara) and o.bVisible and s.live(o.Asset) then
            local name=o.Asset:get_full_name()
            if name:match('/CharacterFX/PS_CharacterFX_Smoke_Breath_0[13]%.PS_CharacterFX_Smoke_Breath_0[13]$') then
                o:SetVisibility(false,false);s.muted[o]=true
            end
        end
    end
end
function M.update(c)
    if pipe and (pipe.station~=c.station or pipe.pawn~=c.pawn) then M.reset(false) end
    if not c.live(c.station) then return false end
    if not pipe then pipe={station=c.station,pawn=c.pawn,live=c.live,destroy=c.destroy} end
    local s=pipe
    if s.retry then
        s.retry=s.retry-(c.dt or 0)
        if s.retry>0 then return false end
        s.retry=nil
    end
    local ok,d,mouth=pcall(function()
        if not s.proxy then prepare(s,c) end
        assert(s.live(s.proxy) and s.live(s.source),'Waterpipe mesh was replaced')
        return project(s,c)
    end)
    if not ok then
        report(s,'unavailable',tostring(d));M.reset(false)
        pipe={station=c.station,pawn=c.pawn,live=c.live,destroy=c.destroy,retry=1};return false
    end
    if not s.logged then report(s,'attached');s.logged=true end
    pcall(mute_montage_breath,s,c)
    if d and M.draw(s,d,c.dt) then
        if c.live(c.runtime) then
            local ok,queued=pcall(function()return c.runtime:QueueVRPipePuff(c.pawn,c.station) end)
            if not ok or not queued then report(s,'puff declined',ok and 'unavailable' or tostring(queued)) end
        end
        local emitted,err=pcall(exhale,s,c,mouth)
        if not emitted then report(s,'exhale failed',tostring(err)) end
    end
    return true
end
return M
