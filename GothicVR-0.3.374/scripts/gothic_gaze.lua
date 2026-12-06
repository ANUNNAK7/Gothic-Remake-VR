-- Align the hero's native exploration view and interaction sensor. The HMD
-- render base and the controller rotation remain owned by their normal paths.
local M = {}

-- Scores angles on the viewing sphere, including when the player looks down.
-- A small margin on the current item prevents flicker between adjacent herbs.
function M.score(eye,point,forward,retained)
    local x,y,z=point.x-eye.x,point.y-eye.y,point.z-eye.z
    local distance=math.sqrt(x*x+y*y+z*z)
    if distance<3 or distance>300 then return end
    local dot=(x*forward.x+y*forward.y+z*forward.z)/distance
    if dot<math.cos(math.rad(retained and 34 or 30)) then return end
    local angle=math.deg(math.acos(math.min(1,dot)))
    return angle+(distance/250)*2-(retained and 3 or 0),angle
end

function M.new(api,live,vec,relative_point,wrap,hit_actor,cached_items,ignore_actor)
    local gaze = {}
    local owner, parts, hit, km, sensor
    local previous, retry, elapsed, reports = nil, 0, 0, 0
    local next_scan,assist,point,prior_sensor=0,nil,nil,nil
    local sys,items,interactive,color,visibility_hit
    local samples,last_choice,last_match=0,nil,nil

    local function choose(pawn,eye,forward)
        local native=sensor:GetNearestInteraction()
        if live(native) and native~=assist then return end
        if not sys then
            sys=api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
            items=api:find_uobject('Class /Script/G1R.ItemVisualWorld')
            interactive=api:find_uobject('Class /Script/G1R.InteractiveComponent')
            visibility_hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
            color=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
        end
        if not items then return end
        local origin=pawn:K2_GetActorLocation()
        local out,seen,ranked={},{},{}
        local ignore={pawn}
        if ignore_actor then ignore_actor(ignore) end
        for _,actor in ipairs(ignore) do seen[actor]=true end
        local function add(a)
            if seen[a] or not live(a) then return end
            seen[a]=true
            if a.bHidden then return end
            local v=a:K2_GetActorLocation()
            local spot={x=v.X,y=v.Y,z=v.Z}
            local score=M.score(eye,spot,forward,a==assist)
            if not score then return end
            local comp=a:GetInteractiveComponent()
            if not live(comp) or comp:GetForceDisableInteraction() or comp:GetForceDisableUI() then return end
            local reach=comp:GetPlayerInteractDistance()
            local dx,dy,dz=v.X-origin.X,v.Y-origin.Y,v.Z-origin.Z
            local definition=comp.m_InteractItem
            local height=live(definition) and definition.m_PlayerInteractZDistance
            if reach<=0 or (height and height>0 and math.abs(dz)>height) then return end
            local d2=dx*dx+dy*dy
            if not height or height<=0 then d2=d2+dz*dz end
            if d2>reach*reach then return end
            ranked[#ranked+1]={actor=a,point=spot,score=score}
        end
        local cache=cached_items and cached_items(pawn)
        if cache then
            for _,a in ipairs(cache) do add(a) end
        else
            sys:SphereOverlapActors(pawn,origin,250,{0,1,2,3,4,5},items,ignore,out)
            for _,a in ipairs(out.result or out) do add(a) end
        end
        table.sort(ranked,function(a,b)return a.score<b.score end)
        if ranked[1] then
            local ahead=vec(eye.x+forward.x*250,eye.y+forward.y*250,eye.z+forward.z*250)
            if sys:LineTraceSingle(pawn,vec(eye.x,eye.y,eye.z),ahead,0,true,ignore,0,
                visibility_hit,true,color,color,0) then
                local center=hit_actor(visibility_hit)
                if interactive and live(center) and center~=ranked[1].actor then
                    if live(center:GetComponentByClass(interactive)) then return end
                end
            end
        end
        for i=1,math.min(3,#ranked) do
            local candidate=ranked[i]
            local v=candidate.point
            local blocked=sys:LineTraceSingle(pawn,vec(eye.x,eye.y,eye.z),vec(v.x,v.y,v.z),0,true,ignore,0,
                visibility_hit,true,color,color,0)
            if not blocked or hit_actor(visibility_hit)==candidate.actor then
                return candidate.actor,v
            end
        end
    end

    local function capture(component,camera)
        local p,r=component.RelativeLocation,component.RelativeRotation
        return {component=component, position=vec(p.X,p.Y,p.Z),rotation=km:MakeRotator(r.Roll,r.Pitch,r.Yaw),
            absolute_location=component.bAbsoluteLocation,absolute_rotation=component.bAbsoluteRotation,
            camera=camera, control=camera and component.bUsePawnControlRotation, lock=camera and component.bLockToHmd}
    end

    function gaze:clear(restore)
        if restore and parts then
            for _,part in ipairs(parts) do
                local c=part.component
                if live(c) then
                    pcall(function()
                        c:SetAbsolute(part.absolute_location,part.absolute_rotation,c.bAbsoluteScale)
                        c:K2_SetRelativeLocationAndRotation(part.position,part.rotation,false,hit,true)
                        if part.camera then c.bUsePawnControlRotation=part.control;c.bLockToHmd=part.lock end
                    end)
                end
            end
        end
        owner,parts,previous,sensor,hit,km=nil,nil,nil,nil,nil,nil
        elapsed,retry,reports=0,0,0
        next_scan,assist,point,prior_sensor=0,nil,nil,nil
        last_choice,last_match=nil,nil
    end

    local function attach(pawn)
        local camera=pawn.m_FollowCamera
        local cls=api:find_uobject('Class /Script/G1R.InteractSensor')
        local sensors=cls and pawn:K2_GetComponentsByClass(cls)
        sensor=sensors and sensors[1]
        if not live(camera) or not live(sensor) then
            local reason=not live(camera) and 'FollowCamera unavailable' or 'InteractSensor unavailable'
            if gaze.unavailable~=reason then
                gaze.unavailable=reason
                pcall(function() json.dump_file('gothic_vr_gaze_error.json',{version='0.3.261',error=reason},0) end)
            end
            return false
        end
        km=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        parts={capture(camera,true),capture(sensor,false)}
        owner=pawn
        gaze.unavailable=nil
        for _,part in ipairs(parts) do
            local c=part.component
            if part.camera then c.bUsePawnControlRotation=false;c.bLockToHmd=false end
            c:SetAbsolute(true,true,c.bAbsoluteScale)
        end
        return true
    end

    function gaze:update(pawn,controller,tracker,base,current,enabled,dt)
        if owner and owner~=pawn then self:clear(true) end
        if not enabled or not base or not current or not live(tracker) or controller:GetViewTarget()~=pawn then
            if owner then self:clear(true) end
            return
        end
        retry=math.max(0,retry-dt)
        if retry>0 then return end
        local raw=tracker:K2_GetComponentLocation()
        local p=relative_point({x=raw.X,y=raw.Y,z=raw.Z},base,current)
        local dx,dy,dz=p.x-current.x,p.y-current.y,p.z-current.z
        local r=tracker:K2_GetComponentRotation()
        local yaw=wrap(r.Yaw+wrap(current.yaw-base.yaw))
        if not (dx*dx+dy*dy+dz*dz<250^2 and math.abs(r.Pitch)<=180 and math.abs(yaw)<=180) then
            if owner then self:clear(true) end
            return
        end
        if not owner and not attach(pawn) then retry=1;return end
        if not live(parts[1].component) or not live(sensor) then self:clear(true);retry=1;return end
        local head_moved=not previous or math.abs(p.x-previous.x)+math.abs(p.y-previous.y)+math.abs(p.z-previous.z)>.04
            or math.abs(wrap(yaw-previous.yaw))+math.abs(r.Pitch-previous.pitch)+math.abs(wrap(r.Roll-previous.roll))>.08
        if head_moved then
            p.yaw,p.pitch,p.roll=yaw,r.Pitch,r.Roll
            local pos=vec(p.x,p.y,p.z)
            local rot=km:MakeRotator(p.roll,p.pitch,p.yaw)
            parts[1].component:K2_SetWorldLocationAndRotation(pos,rot,false,hit,true)
            previous=p
        end
        local sy,sp=yaw,r.Pitch
        if hit_actor then
            next_scan=next_scan-dt
        end
        if hit_actor and (next_scan<=0 or point) then
            local h,v=math.rad(yaw),math.rad(r.Pitch)
            local forward={x=math.cos(h)*math.cos(v),y=math.sin(h)*math.cos(v),z=math.sin(v)}
            if next_scan<=0 then
                local ok,a,b=pcall(choose,pawn,p,forward)
                assist,point=ok and a or nil,ok and b or nil
                next_scan=ok and .20 or 2
                if not ok and gaze.scan_error~=tostring(a) then
                    gaze.scan_error=tostring(a)
                    pcall(function() json.dump_file('gothic_vr_gaze_assist_error.json',{version='0.3.261',error=gaze.scan_error},0) end)
                elseif ok and a and samples<12 then
                    local matched=sensor:GetNearestInteraction()==a
                    if last_choice~=a or last_match~=matched then
                        last_choice,last_match,samples=a,matched,samples+1
                        pcall(function() json.dump_file('gothic_vr_gaze_assist.json',{version='0.3.261',sample=samples,
                            item=a:get_full_name(),native_selected=matched},0) end)
                    end
                end
            end
            if point and live(assist) and M.score(p,point,forward,true) then
                local x,y,z=point.x-p.x,point.y-p.y,point.z-p.z
                sy=math.deg(math.atan(y,x));sp=math.deg(math.atan(z,math.sqrt(x*x+y*y)))
            end
        end
        if head_moved or not prior_sensor or math.abs(wrap(sy-prior_sensor.yaw))+math.abs(sp-prior_sensor.pitch)>.08 then
            sensor:K2_SetWorldLocationAndRotation(vec(p.x,p.y,p.z),km:MakeRotator(r.Roll,sp,sy),false,hit,true)
            prior_sensor={yaw=sy,pitch=sp}
        end
        -- Bounded diagnostics use the same selected actor that Gothic exposes
        -- to interaction. Sampling never writes the target or invokes its action.
        if reports<4 then
            elapsed=elapsed+dt
            if elapsed>=1.5 then
                reports,elapsed=reports+1,0
                pcall(function()
                    local view=controller.PlayerCameraManager:GetCameraRotation()
                    local target=sensor:GetNearestInteraction()
                    json.dump_file('gothic_vr_gaze.json',{version='0.3.261',sample=reports,
                        hmd_yaw=yaw,hmd_pitch=r.Pitch,native_yaw=view.Yaw,native_pitch=view.Pitch,
                        target=live(target) and target:get_full_name() or 'none'},0)
                end)
            end
        end
    end

    function gaze:failed()
        self:clear(true)
        retry=2
    end
    function gaze:focus()
        if previous and live(sensor) then return sensor:GetNearestInteraction(),previous end
    end

    return gaze
end

return M
