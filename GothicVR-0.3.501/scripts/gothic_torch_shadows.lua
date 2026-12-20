-- Shadow sampling in native stereo, the optional local SMRT comparison, and legacy recovery.
local I=require('gothic_i18n')
local M={}
local projection='r.Shadow.Virtual.OnePassProjection'
local rays='r.Shadow.Virtual.SMRT.RayCountLocal'
local cvar_file='gothic_vr_torch_shadow_restore.json'
local radius_file='gothic_vr_torch_radius_restore.json'
local report_file='gothic_vr_shadow_trial.json'
local trial,status,status_reason,reset_registered

local function journal(file)
    local ok,row=pcall(json.load_file,file)
    return ok and type(row)=='table' and row or {}
end

local function get_integer(name)
    local cm=uevr.api:get_console_manager()
    if not cm or not cm:find_variable(name) then return end
    local lib=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local value=lib:GetConsoleVariableIntValue(name)
    if lib:GetConsoleVariableFloatValue(name)==value then return value end
end

local function set_integer(name,value)
    local pc=uevr.api:get_player_controller(0)
    if not pc then return false end
    local lib=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    lib:ExecuteConsoleCommand(pc,name..' '..tostring(value),pc)
    return get_integer(name)==value
end

local stereo={delay=0}
local local_light={name=rays,file='gothic_vr_stereo_local_restore.json'}
local shadow_settings={local_light,{name='r.Shadow.Virtual.SMRT.RayCountDirectional',file='gothic_vr_stereo_directional_restore.json'}}
local function release_setting(setting)
    setting.checked=false
    if not setting.original then return end
    local value=get_integer(setting.name)
    if value==nil or (value==0 and not set_integer(setting.name,setting.original)) then return end
    if json.dump_file(setting.file,{},0)==true then setting.original=nil end
end
local function release_stereo()
    for _,setting in ipairs(shadow_settings) do release_setting(setting) end
end

local function mod_flag(vr,key)
    local value=vr:get_mod_value(key)
    if value==nil then return nil end
    value=tostring(value):lower()
    if value=='true' or value=='1' then return true end
    if value=='false' or value=='0' then return false end
end

-- UEVR option readback and renderer CVar readback. Allocation/submission of the
-- right-eye texture is reported by the D3D12 backend itself.
local function report_stereo(vr)
    local fix=mod_flag(vr,'VR_NativeStereoFix')
    local same_pass=mod_flag(vr,'VR_NativeStereoFixSamePass')
    local one_pass=get_integer(projection)
    local signature=tostring(fix)..'|'..tostring(same_pass)..'|'..tostring(one_pass)
    for _,setting in ipairs(shadow_settings) do
        setting.actual=get_integer(setting.name)
        signature=signature..'|'..tostring(setting.actual)
    end
    if signature~=stereo.reported then
        if json.dump_file('gothic_vr_stereo_lighting.json',{version='0.3.330',mode='native_stereo',
            native_stereo_fix=fix,same_stereo_pass=same_pass,vsm=1,one_pass=one_pass,
            settings=shadow_settings},2)==true then stereo.reported=signature end
    end
end

-- Engine tick only. Check the rendering mode once a second without searching for lights.
-- Build106 stereo viewport A/B/A: each light type needs its own single-sample VSM lookup.
function M.update_stereo(dt,enabled)
    if trial then return end
    stereo.delay=stereo.delay-dt
    if stereo.delay>0 then return end
    stereo.delay=1
    if not stereo.session then
        local engine=uevr.api:get_engine()
        if not engine then return end
        local session=tostring(engine:get_address())
        for _,setting in ipairs(shadow_settings) do
            local saved=journal(setting.file)
            if saved.session==session and type(saved.original)=='number' and saved.original>0 and saved.applied==0 then
                setting.original=saved.original
            end
        end
        uevr.sdk.callbacks.on_script_reset(function() pcall(release_stereo) end)
        stereo.session=session
    end
    local vr=uevr.params.vr
    local active=enabled and vr.is_runtime_ready() and vr.is_hmd_active()
        and tonumber(vr:get_mod_value('VR_RenderingMethod'))==0 and get_integer('r.Shadow.Virtual.Enable')==1
    if not active then
        stereo.checked=false;stereo.reported=nil
        release_stereo()
        return
    end
    if stereo.checked then
        stereo.audit=stereo.audit-1
        if stereo.audit<=0 then stereo.audit=5;report_stereo(vr) end
        return
    end
    if not uevr.api:get_player_controller(0) then return end
    for _,setting in ipairs(shadow_settings) do
        if not setting.checked then
            local before=get_integer(setting.name)
            if before and before>0 then
                if json.dump_file(setting.file,{session=stereo.session,original=before,applied=0},0)~=true then return end
                setting.original=before
                set_integer(setting.name,0)
            end
            setting.before=before
            setting.actual=get_integer(setting.name)
            if setting.actual~=0 then release_setting(setting) end
            setting.checked=true
        end
    end
    stereo.checked=true;stereo.audit=5
    report_stereo(vr)
end

local function stop(result)
    local s=trial
    if not s then return end
    s.reason=result
    if s.recovery_session then
        local engine=uevr.api:get_engine()
        if not engine then return end
        if tostring(engine:get_address())~=s.recovery_session then
            trial=nil;_G.GothicVR_shadow_trial_tick=nil;return
        end
        s.recovery_session=nil
    end
    if s.owned then
        s.phase='restore'
        local v=get_integer(rays)
        if v==nil or v==0 and not set_integer(rays,s.original) then
            status='shadow_restore';return
        end
        s.report.restored_value=get_integer(rays)
        if s.report.restored_value==nil then return end
        if s.report.restored_value~=s.original then result='changed_externally' end
        if json.dump_file(cvar_file,{},0)~=true then return end
        s.owned=false
    end
    s.report.result=result
    pcall(json.dump_file,report_file,s.report,2)
    status=result=='completed' and 'shadow_done' or 'shadow_stopped'
    status_reason=result
    _G.GothicVR_shadow_trial_tick=nil
    trial=nil
end

local function conditions()
    local vr=uevr.params.vr
    if not vr.is_runtime_ready() or not vr.is_hmd_active() then return end
    local pawn=uevr.api:get_local_pawn(0)
    if not pawn or not UEVR_UObjectHook.exists(pawn) then return end
    local level=pawn:get_outer()
    local world=level and level:get_outer()
    if world then return pawn,world end
end

local function stats(rows)
    table.sort(rows)
    if #rows==0 then return {frames=0} end
    local total=0
    for _,ms in ipairs(rows) do total=total+ms end
    return {frames=#rows,mean_ms=total/#rows,p95_ms=rows[math.ceil(#rows*.95)],p99_ms=rows[math.ceil(#rows*.99)]}
end

local function step(dt)
    local s=trial
    if not s then return end
    if s.phase=='restore' or s.cancel then stop(s.reason or 'cancelled');return end
    local pawn,world=conditions()
    if not world or s.world and s.world~=world then stop('headset_or_world_changed');return end
    if not s.world then
        -- Let the comparison start from the player's actual soft-shadow setting.
        release_setting(local_light)
        if local_light.original then stop('pending_restore');return end
        stereo.checked=false;stereo.delay=0
        s.world=world
        s.session=tostring(uevr.api:get_engine():get_address())
        local previous=journal(cvar_file)
        if previous.session==s.session then stop('pending_restore');return end
        s.original=get_integer(rays)
        local loc=pawn:K2_GetActorLocation()
        local vr=uevr.params.vr
        s.report={cvar=rays,original=s.original,one_pass=get_integer(projection),vsm=get_integer('r.Shadow.Virtual.Enable'),
            rendering_method=vr:get_mod_value('VR_RenderingMethod'),native_stereo_fix=vr:get_mod_value('VR_NativeStereoFix'),
            world=world:get_full_name(),position_cm={x=loc.X,y=loc.Y,z=loc.Z},time_source='UEVR engine tick dt'}
        if s.report.vsm~=1 or type(s.original)~='number' or s.original<=0 then stop('soft_local_vsm_unavailable');return end
        s.phase='baseline'
        status='shadow_normal'
        return
    end
    if dt<=0 then return end
    s.elapsed=s.elapsed+dt
    s.rows[#s.rows+1]=dt*1000
    if s.phase=='baseline' and s.elapsed>=6 then
        s.report.baseline=stats(s.rows)
        if get_integer(rays)~=s.original then stop('changed_externally');return end
        if json.dump_file(cvar_file,{session=s.session,kind='local_smrt',original=s.original,applied=0},0)~=true then
            stop('cannot_save_restore_record');return
        end
        s.owned=true
        if not set_integer(rays,0) then stop('unverified_write');return end
        s.report.applied=get_integer(rays)
        s.phase='hard';s.elapsed=0;s.rows={}
        status='shadow_hard'
    elseif s.phase=='hard' and s.elapsed>=12 then
        s.report.hard=stats(s.rows)
        s.report.end_value=get_integer(rays)
        stop(s.report.end_value==0 and 'completed' or 'changed_externally')
    end
end

local function arm()
    _G.GothicVR_shadow_trial_tick=function(dt)
        local ok=pcall(step,dt)
        if not ok and trial then
            trial.reason='runtime_error';trial.phase='restore'
            pcall(stop,trial.reason)
        end
    end
    if not reset_registered then
        uevr.sdk.callbacks.on_script_reset(function()
            if trial then pcall(stop,'script_reset') end
        end)
        reset_registered=true
    end
end

function M.draw()
    if not trial then
        if imgui.button(I.text('shadow_test')) then
            trial={report={},rows={},elapsed=0};arm()
        end
    elseif imgui.button(I.text('shadow_stop')) then trial.cancel=true end
    if status then
        local caption=I.text(status)
        if status=='shadow_stopped' and status_reason then caption=caption..' ('..status_reason..')' end
        imgui.text(caption)
    end
end

local function restore_projection()
    local cm=uevr.api:get_console_manager()
    if not cm or not cm:find_variable(projection) then return end
    local library=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local function value()
        local n=library:GetConsoleVariableIntValue(projection)
        return library:GetConsoleVariableFloatValue(projection)==n and n or nil
    end
    if value()==0 then
        local pc=uevr.api:get_player_controller(0)
        if not pc then return end
        library:ExecuteConsoleCommand(pc,projection..' 1',pc)
    end
    if value()==1 then json.dump_file(cvar_file,{},0) end
end

local function restore_radii(row)
    local pawn=uevr.api:get_local_pawn(0)
    if not pawn or not UEVR_UObjectHook.exists(pawn) then return end
    local world=pawn:get_outer():get_outer()
    if not world or row.world~=tostring(world:get_address())..'|'..world:get_full_name() then return end
    local changed=false
    for key,original in pairs(row.values) do
        local ok,done=pcall(function()
            if type(key)~='string' or type(original)~='number' or not (original>0 and original<math.huge) then return end
            local address,name=key:match('^(%d+)|(PointLightComponent .+)$')
            if not name then return end
            local light=uevr.api:find_uobject(name)
            if not light or not UEVR_UObjectHook.exists(light) or tostring(light:get_address())~=address or
                light:get_full_name()~=name then return end
            local fire=light:GetOwner()
            if not fire or not UEVR_UObjectHook.exists(fire) or fire:get_outer():get_outer()~=world or
                fire.PointLight_Fire~=light then return end
            if light.SourceRadius~=0 then return true end -- another owner changed it
            light:SetSourceRadius(original)
            return light.SourceRadius==original
        end)
        if ok and done then row.values[key]=nil;changed=true end
    end
    if changed then json.dump_file(radius_file,next(row.values) and row or {},0) end
end

function M.install()
    if not json or type(json.load_file)~='function' then return end
    local c,r=journal(cvar_file),journal(radius_file)
    local cv=type(c.session)=='string' and c.kind==nil and c.original==1 and c.applied==0
    local recover=type(c.session)=='string' and c.kind=='local_smrt' and type(c.original)=='number' and c.original>0 and c.applied==0
    local radii=type(r.session)=='string' and type(r.world)=='string' and type(r.values)=='table' and next(r.values)~=nil
    if not cv and not radii and not recover then return end
    local engine=uevr.api:get_engine()
    local session=engine and tostring(engine:get_address())
    if cv and c.session==session then pcall(restore_projection) end
    if recover and (not engine or c.session==session) then
        trial={phase='restore',owned=true,recovery_session=c.session,original=c.original,
            report={cvar=rays,original=c.original},reason='reload_recovery'}
        arm()
        pcall(stop,'reload_recovery')
    end
    if radii and r.session==session then pcall(restore_radii,r) end
end

return M
