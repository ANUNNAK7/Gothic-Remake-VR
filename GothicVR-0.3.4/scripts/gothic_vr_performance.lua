-- Independent runtime companion; no INI/DLL changes.
local P={version='1.0.15',auto_enable=false}
local pool_name='r.Streaming.PoolSize'
local profile_pool=3072
P.settings={
    -- Retain the previously tested texture floor, not a fraction of total VRAM.
    {'r.Streaming.UseFixedPoolSize',1,'max'},
    {pool_name,profile_pool,'pool'},
    {'r.Streaming.FramesForFullUpdate',8,'max'},
    {'r.Shadow.MaxResolution',1024,'min'},
    {'r.Shadow.MaxCSMResolution',2048,'min'},
    {'r.Shadow.Virtual.ResolutionLodBiasDirectional',1,'max'},
    {'r.Shadow.Virtual.ResolutionLodBiasLocal',1.5,'max'},
    {'r.VolumetricFog.GridPixelSize',16,'max'},
    {'r.VolumetricFog.GridSizeZ',64,'min'},
    {'r.Lumen.ScreenProbeGather.DownsampleFactor',32,'max'},
    {'r.Lumen.Reflections.DownsampleFactor',2,'max'},
    {'r.MotionBlurQuality',0,'min'},
    {'r.DepthOfFieldQuality',0,'min'},
    {'r.SceneColorFringeQuality',0,'min'},
    {'r.LensFlareQuality',1,'max'},
    {'r.BloomQuality',3,'max'},
    {'r.LightShaftQuality',1,'max'},
    {'r.LightFunctionQuality',1,'max'},
    {'r.VolumetricFog',1,'max'},
    {'r.MaxAnisotropy',16,'max'},
    {'r.Tonemapper.Sharpen',.35,'max'},
    {'t.MaxFPS',0,'stock_cap'},
}
local allowed={}
for _,row in ipairs(P.settings) do allowed[row[1]]=row end
local quality_rows={
    {'r.Shadow.MaxResolution',2048,'max'}, {'r.Shadow.MaxCSMResolution',2048,'max'},
    {'r.Shadow.Virtual.ResolutionLodBiasDirectional',.5,'min'}, {'r.Shadow.Virtual.ResolutionLodBiasLocal',1,'min'},
    {'r.VolumetricFog.GridPixelSize',12,'min'}, {'r.VolumetricFog.GridSizeZ',80,'max'},
    {'r.ViewDistanceScale',1.25,'max'},
    {'r.BloomQuality',4,'max'}, {'r.ScreenPercentage',66.667,'fixed'},
}
P.quality_settings={}
local quality_override={}
for _,row in ipairs(quality_rows) do quality_override[row[1]]=row end
for _,row in ipairs(P.settings) do P.quality_settings[#P.quality_settings+1]=quality_override[row[1]] or row end
for _,row in ipairs(quality_rows) do
    if not allowed[row[1]] then P.quality_settings[#P.quality_settings+1]=row;allowed[row[1]]=row end
end
-- 385/386 may have exited while owning stock quality groups. Those names
-- are only eligible for recovery from the old ownership journal.
local restore_names={}
local retired_names={}
for _,row in ipairs(P.quality_settings) do restore_names[#restore_names+1]=row[1] end
for _,name in ipairs({
    'sg.ResolutionQuality','sg.ViewDistanceQuality','sg.AntiAliasingQuality','sg.ShadowQuality',
    'sg.GlobalIlluminationQuality','sg.ReflectionQuality','sg.PostProcessQuality','sg.TextureQuality',
    'sg.EffectsQuality','sg.FoliageQuality','sg.ShadingQuality','sg.LandscapeQuality',
    'r.NGX.DLSS.Enable','r.FidelityFX.FSR3.Enabled','r.XeSS.Enabled','r.Streamline.DLSSG.Enable',
    'r.FidelityFX.FI.Enabled','r.DynamicRes.OperationMode',
}) do
    restore_names[#restore_names+1]=name
    retired_names[name]=true
end
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function same(a,b) return finite(a) and finite(b) and math.abs(a-b)<.001 end
function P.target(row,old)
    if not finite(old) then return nil end
    if row[3]=='stock_cap' then return same(old,120) and 0 or old end
    if row[3]=='fixed' then return row[2] end
    if row[3]=='pool' then return old>0 and math.max(old,row[2]) or old end
    if row[3]=='max' then return math.max(old,row[2]) end
    return math.min(old,row[2])
end
-- Injectable adapter allows testing actual apply/restore/recovery without Unreal.
function P.new(io)
    local self={io=io,owned={},values={},errors={},conflicts={},enabled=false}
    function self:save() assert(self.io.save(self.owned)~=false,'Не сохранены исходные настройки') end
    function self:restore()
        self.errors={};self.conflicts={}
        -- Reverse application order: restore pool size before UseFixedPoolSize.
        for index=#restore_names,1,-1 do
            local name=restore_names[index]
            local entry=self.owned[name]
            if entry then
            local ok,err=pcall(function()
                local current=self.io.read(name)
                if same(current,entry.applied) or same(current,entry.route_pool) or same(current,entry.prior_applied) then
                    self.io.write(name,entry.before)
                    assert(same(self.io.read(name),entry.before),'Не восстановлен '..name)
                elseif not same(current,entry.before) then
                    self.conflicts[name]='Изменено игрой/пользователем; сохранено текущее значение'
                end
                self.owned[name]=nil
                self:save()
            end)
            if not ok then self.errors[name]=tostring(err) end
            end
        end
        self.enabled=false;self.quality=false;self.scale_locked=false;self.good=0;self.slow=0
    end
    function self:recover(saved)
        if type(saved)=='table' then
            for name,e in pairs(saved) do
                if (allowed[name] or retired_names[name]) and type(e)=='table' and finite(e.before) and finite(e.applied) then
                    self.owned[name]={before=e.before,applied=e.applied}
                    if name=='r.ScreenPercentage' and finite(e.prior_applied) and e.prior_applied>=25 and e.prior_applied<=200 then
                        self.owned[name].prior_applied=e.prior_applied
                    end
                    -- The 349 journal used 2048 as its regular pool and 3072 for a route.
                    if name==pool_name and e.before==400 and
                        ((e.applied==2048 and e.route_pool==3072) or (e.applied==profile_pool and e.route_pool==2048)) then
                        self.owned[name].route_pool=e.route_pool
                    end
                end
            end
        end
        self:restore()
    end
    function self:apply(quality)
        -- Never overwrite an unresolved restoration journal.
        if next(self.owned) then self:restore() end
        if next(self.owned) then return false end
        self.errors={};self.values={};self.conflicts={}
        self.quality=quality==true;self.scale_locked=false;self.good=0;self.slow=0
        for _,row in ipairs(self.quality and P.quality_settings or P.settings) do
            local name=row[1]
            local ok,err=pcall(function()
                local old=self.io.read(name)
                if not finite(old) then self.values[name]='unavailable';return end
                if name=='r.Streaming.UseFixedPoolSize' then
                    local pool=self.io.read('r.Streaming.PoolSize')
                    if not finite(pool) or pool<=0 then self.values[name]='skipped: automatic/unlimited pool';return end
                end
                local target=P.target(row,old)
                if row[3]=='stock_cap' and target~=old and not (self.io.uncap and self.io.uncap()) then target=old end
                if name=='r.Streaming.PoolSize' and target~=old and self.io.read('r.Streaming.UseFixedPoolSize')~=1 then
                    self.values[name]='skipped: runtime pool resize unavailable';return
                end
                self.values[name]={before=old,target=target}
                if not same(old,target) then
                    self.owned[name]={before=old,applied=target}
                    -- Write-ahead backup. If saving fails, do not issue the command.
                    self:save()
                    self.io.write(name,target)
                    local actual=self.io.read(name)
                    self.values[name].actual=actual
                    assert(same(actual,target),'CVar не принята: '..name)
                else self.values[name].actual=old end
            end)
            if not ok then self.errors[name]=tostring(err) end
        end
        self.enabled=true
        return true
    end
    -- Completed ten-second gameplay windows only. A single hitch, a loading
    -- screen or the synthetic output rate must never lower the render scale.
    function self:budget(row)
        if not self.quality then return end
        if row.timing_mismatch then
            row.scale_hold='timing_mismatch';self.slow=0;self.good=0;return
        end
        local name='r.ScreenPercentage'
        local v=self.values[name]
        if type(v)~='table' or not finite(v.actual) then return end
        local actual=self.io.read(name)
        if finite(actual) then row.render_scale=actual end
        if self.scale_locked then return end
        local observed=row.values
        if observed and (not same(observed['r.DynamicRes.OperationMode'],0) or not same(observed['r.NGX.DLSS.Enable'],1)) then
            row.scale_hold='external_scaler';self.slow=0;self.good=0;return
        end
        if not same(actual,v.actual) then self.scale_locked=true;return end
        -- When measured script work alone consumes the whole budget, a
        -- resolution change cannot bring the game thread inside that budget.
        local lua=row.lua_phases and row.lua_phases.ms.total
        if lua and lua.count>=20 and lua.p95>=1000/45 then
            row.scale_hold='lua_p95';self.slow=0;self.good=0;return
        end
        local over=row.frames_over_22ms/row.frames
        self.slow=(over>.12 and row.p95_ms>23.2) and self.slow+1 or 0
        self.good=(row.p95_ms<19.6 and over<.02) and self.good+1 or 0
        local next_scale
        local steps={50,58,66.667,75,83.333,100}
        if self.slow>=2 then
            for _,s in ipairs(steps) do if s<actual-.1 then next_scale=s end end
        elseif self.good>=3 then
            for _,s in ipairs(steps) do if s>actual+.1 then next_scale=s;break end end
        end
        if not next_scale then return end
        self.good=0;self.slow=0
        self.owned[name]={before=v.before,applied=next_scale,prior_applied=actual}
        self:save()
        self.io.write(name,next_scale)
        v.actual=self.io.read(name)
        if not same(v.actual,next_scale) then self.scale_locked=true;return end
        v.target=next_scale;row.next_render_scale=next_scale
    end
    return self
end
function P.stats(samples,callback_seconds)
    if #samples==0 then return nil end
    local copy,total,slow,over60={},0,0,0
    local late,long,severe=0,0,0
    for i,v in ipairs(samples) do
        copy[i]=v;total=total+v
        if v>1/45 then slow=slow+1 end
        if v>1/60 then over60=over60+1 end
        if v>1/30 then late=late+1 end
        if v>.050 then long=long+1 end
        if v>.100 then severe=severe+1 end
    end
    table.sort(copy)
    local row={fps=#copy/total,frame_ms=1000*total/#copy,
        over_30hz=late,over_50ms=long,over_100ms=severe,
        p95_ms=1000*copy[math.ceil(#copy*.95)],p99_ms=1000*copy[math.ceil(#copy*.99)],
        worst_ms=1000*copy[#copy],frames=#copy,frames_over_22ms=slow,frames_over_60hz_budget=over60,seconds=total}
    -- Keep engine dt intact. A pause or a jump of the engine clock can make it
    -- disagree with callback spacing. Neither clock measures the compositor.
    if finite(callback_seconds) and callback_seconds>0 then
        row.callback_seconds=callback_seconds
        row.callback_hz=#copy/callback_seconds
        row.timing_mismatch=math.abs(total-callback_seconds)>.15*math.max(total,callback_seconds)
    end
    return row
end
-- dt is supplied before this callback. Preserve neighbouring ticks, not just
-- the Lua work that happened after the long interval. No UObject references.
function P.new_history()
    local ring,head,seq={},0,0
    local scratch,events={},{}
    local h={enabled=true,frames=0,seconds=0,over33=0,over50=0,over100=0,
        combat_frames=0,combat_seconds=0,combat_over50=0,peaks={},generation=0}
    local function clear(t)
        for key in pairs(t) do t[key]=nil end
        return t
    end
    function h.begin()
        clear(events)
        if h.write_ms then events.optimizer_io_ms=h.write_ms;h.write_ms=nil end
        return clear(scratch)
    end
    function h.event(key,value)
        if finite(value) then events[key]=value end
    end
    function h.push(phases,dt,tick,combat,point,profile)
        if not h.enabled or not finite(dt) or dt<=0 or not finite(tick) or not point then return end
        local previous=ring[head]
        local follows_combat=previous and previous.seq==seq and previous.tick==tick-1 and previous.combat==true
        seq=seq+1
        head=head%768+1
        local f=ring[head] or {}
        ring[head]=clear(f)
        f.tick=tick;f.seq=seq;f.dt_ms=dt*1000;f.lua_ms=phases.total
        local clock=os.clock and os.clock()
        if clock and h.last_clock and previous and previous.tick==tick-1 and clock>=h.last_clock then
            f.callback_ms=(clock-h.last_clock)*1000
        end
        h.last_clock=clock
        f.combat=combat;f.weapon_ms=phases.weapon_contact
        local longest=0
        for name,cost in pairs(phases) do
            if name~='total' and name~='wheel_magic_input' and cost>longest then
                longest=cost;f.largest=name;f.cost_ms=cost
            end
        end
        for k,v in pairs(events) do f[k]=v end
        h.frames=h.frames+1;h.seconds=h.seconds+dt
        if combat then
            h.combat_frames=h.combat_frames+1;h.combat_seconds=h.combat_seconds+dt
            if dt>.05 then h.combat_over50=h.combat_over50+1 end
        end
        if dt>1/30 then
            h.over33=h.over33+1
            if dt>.05 then h.over50=h.over50+1 end
            if dt>.1 then h.over100=h.over100+1 end
            -- One strongest event per half-second burst, including the first
            -- two frames after it. Never serialize or write inside the burst.
            if not h.pending or dt>h.pending.dt then
                h.pending={seq=seq,dt=dt,tick=tick,scene=point,profile=profile,
                    unix=os.time and os.time(),clock_s=clock,callback_ms=f.callback_ms,combat=combat,after_combat=follows_combat or false}
            end
        end
        local peak=h.pending
        if peak and seq>=peak.seq+2 then
            h.pending=nil
            local last=h.peaks[#h.peaks]
            if last and last.combat==peak.combat and h.seconds-last.at<.5 and peak.seq-last.seq<768 then
                if last.dt>=peak.dt then return end
                h.peaks[#h.peaks]=nil
            end
            peak.at=h.seconds;peak.context={}
            for offset=-4,0 do
                local frame=ring[(head+offset-1)%768+1]
                if frame and frame.seq==seq+offset then
                    local c={}
                    for k,v in pairs(frame) do c[k]=v end
                    peak.context[#peak.context+1]=c
                end
            end
            h.peaks[#h.peaks+1]=peak
            if #h.peaks>12 then table.remove(h.peaks,1) end
            if not h.worst or peak.dt>h.worst.dt then h.worst=peak end
            if (peak.combat or peak.after_combat) and (not h.worst_combat or peak.dt>h.worst_combat.dt) then h.worst_combat=peak end
            h.generation=h.generation+1
        end
    end
    function h.trail()
        local trail={}
        local elapsed=0
        for i=0,767 do
            local f=ring[(head-i-1)%768+1]
            if not f or f.seq~=seq-i then break end
            elapsed=elapsed+f.dt_ms
            trail[#trail+1]={f.tick,math.floor(f.dt_ms*100+.5),math.floor((f.lua_ms or 0)*100+.5),
                math.floor((f.weapon_ms or 0)*100+.5),f.combat and 1 or 0,f.npc_queries or 0}
            if elapsed>=5000 then break end
        end
        return trail
    end
    function h.boundary()
        h.pending=nil;h.last_clock=nil;head=0;seq=seq+768
    end
    function h.report()
        return {source='HMD gameplay post-engine-tick dt (seconds), Lua os.clock (ms). Inspect preceding ticks. Combat is a proxy.',
            frames=h.frames,seconds=h.seconds,over_30hz=h.over33,over_50ms=h.over50,over_100ms=h.over100,
            combat_frames=h.combat_frames,combat_seconds=h.combat_seconds,combat_over_50ms=h.combat_over50,
            worst=h.worst,worst_combat=h.worst_combat,recent=h.peaks,
            latest_columns='newest first: tick, dt / Lua / weapon (0.01ms), combat, npc_queries',
            latest=h.trail()}
    end
    return h
end
if not uevr then return P end
local i18n=require('gothic_i18n')
i18n.bind(uevr)
local cb=uevr.sdk.callbacks
local journal='gothic_vr_optimizer_restore.json'
local legacy='gothic_vr_performance_restore_v2.json'
local cm,library
local function get_library()
    library=library or assert(uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary')):get_class_default_object()
    return library
end
local observed_pool
local function read(name)
    cm=cm or uevr.api:get_console_manager()
    if not cm:find_variable(name) then
        if name==pool_name then observed_pool=nil end
        return nil
    end
    -- Bias CVars are floating point; do not truncate 0.25 / 1.25 as the old code did elsewhere.
    local actual=get_library():GetConsoleVariableFloatValue(name)
    if name==pool_name then observed_pool=actual end
    return actual
end
local function write(name,value)
    assert((allowed[name] or retired_names[name]) and finite(value),'Недопустимая CVar')
    local pc=assert(uevr.api:get_player_controller(0),'Нет контроллера игрока')
    get_library():ExecuteConsoleCommand(pc,name..' '..string.format('%.6f',value),pc)
end
local runtime=P.new({read=read,write=write,uncap=function()
    local ok,value=pcall(function() return uevr.params.vr:get_mod_value('VR_UncapFramerate') end)
    return ok and (value==true or value=='true' or value=='1' or value==1)
end,save=function(values)
    return json.dump_file(journal,{version=P.version,values=values},0)
end})
local recovered=false
local recovery_failed=false
local vr_previous=false
local requested=false
local last_request=false
local status='Ожидание общей галочки VR'
local samples,elapsed,warmup={},0,0
local previous_callback,window_start
local reports={}
local last_gameplay={}
local phase_samples
local detailed=false
local history=P.new_history()
local last_point,last_export,export_generation=nil,-30,0
local last_combat_export=0
local history_due=false
local function export_history(force)
    history_due=false
    if history.generation==export_generation and history.combat_frames==last_combat_export then return end
    if not force and history.seconds-last_export<30 then return end
    last_export=history.seconds
    local ok,saved=pcall(json.dump_file,'gothic_vr_hitches.json',history.report(),0)
    if ok and saved~=false then export_generation=history.generation;last_combat_export=history.combat_frames end
end
_G.GothicVR_perf_begin=history.begin
_G.GothicVR_perf_event=history.event
local scene,scene_due,position_stable,view_stable
local gpu_window
local record_route=false
local route
local route_anchor,route_poll,route_still=nil,0,0
local function reset_sample(delay)
    if delay~=0 then history.boundary();last_point=nil end
    samples={};elapsed=0;warmup=delay or 2
    phase_samples={}
    gpu_window=nil
    route=nil
    scene=nil;scene_due=0;position_stable=true;view_stable=true
end
reset_sample()
_G.GothicVR_record_tick_phases=function(phases,dt,tick,combat,context)
    if tick and history.enabled then
        if context=='hmd_gameplay' and last_point and last_point.context==context and warmup<=0 then
            history.push(phases,dt,tick,combat,last_point,runtime.quality and 'vd_ofxr_45' or runtime.enabled and 'optimizer' or 'baseline')
        elseif last_point then
            if context~='hmd_gameplay' and last_point.context=='hmd_gameplay' then export_history(false) end
            history.boundary();last_point=nil
        end
        -- Keep the original one-in-seven series comparable to earlier builds.
        if context~='hmd_gameplay' or tick%7~=1 then return end
    end
    if not scene or scene.context~='hmd_gameplay' or warmup>0 then return end
    for name,ms in pairs(phases) do
        local values=phase_samples[name]
        if not values then values={};phase_samples[name]=values end
        values[#values+1]=ms
    end
end
local function capture_scene(pc)
    local pawn=uevr.api:get_local_pawn(0)
    if not pawn or not UEVR_UObjectHook.exists(pawn) then return end
    local level=pawn:get_outer()
    if not level or not UEVR_UObjectHook.exists(level) then return end
    local position=pawn:K2_GetActorLocation()
    local view=pc:GetControlRotation()
    local context=_G.GothicVR_performance_context
    return {level=level:get_full_name(),x=position.X,y=position.Y,z=position.Z,yaw=view.Yaw,pitch=view.Pitch,
        context=type(context)=='function' and context() or 'unknown'}
end
local function near_position(a,b)
    return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2<=50^2
end
local function near_view(a,b)
    local function angle(x,y) return math.abs((x-y+180)%360-180) end
    return angle(a.yaw,b.yaw)<=10 and angle(a.pitch,b.pitch)<=10
end
local function matching_pair()
    local a,b=reports.baseline,reports.optimizer
    return a and b and a.stationary and b.stationary and a.scene.level==b.scene.level and a.scene.context==b.scene.context
        and near_position(a.scene,b.scene) and near_view(a.scene,b.scene) or false
end
-- The injector checks these two renderer overrides independently on HMD updates.
local modes={
    HZB={cvar='r.HZBOcclusion',flag='VR_DisableHZBOcclusion'},
    instances={cvar='r.InstanceCulling.OcclusionCull',flag='VR_DisableInstanceCulling'}}
local restore_file='gothic_vr_occlusion_restore.json'
local trial_file='gothic_vr_occlusion_ab.json'
local trial,pending,undo,restore_checked,stop_requested
_G.GothicVR_record_monitor_sample=function(m)
    local w=gpu_window
    if not w or type(m)~='table' or m.gothic_scene~=true then return end
    local stamp,pre,post=m.timestamp,m.scene_pre_gpu_ms,m.scene_post_gpu_ms
    -- Monitor timestamps are truncated Unix seconds. Discard the ambiguous opening second.
    if not finite(stamp) or stamp<=w.last_stamp or not finite(pre) or not finite(post)
        or pre<0 or post<0 or pre+post<=0 then return end
    local now=os.time()
    if stamp>now or now-stamp>2 or _G.GothicVR_performance_context()~='hmd_gameplay' then return end
    w.last_stamp=stamp
    w.first_stamp=w.first_stamp or stamp
    w.count=w.count+1
    w.pre=w.pre+pre
    w.post=w.post+post
    if finite(m.hmd_hz) and m.hmd_hz>0 then
        w.hz_min=math.min(w.hz_min or m.hmd_hz,m.hmd_hz)
        w.hz_max=math.max(w.hz_max or m.hmd_hz,m.hmd_hz)
    end
end
local trial_status='A/B/A: стой на одном месте, проверь оба глаза у края стены.'
local function flag(key)
    local value=uevr.params.vr:get_mod_value(key)
    if value=='true' or value=='1' then return true end
    if value=='false' or value=='0' then return false end
    error('Не удалось прочитать '..key)
end
local function set_flag(key,value)
    uevr.params.vr.set_mod_value(key,value and 'true' or 'false')
    assert(flag(key)==value,'UEVR не принял '..key)
end
-- Use Gothic's reflected Kismet getters. UEVR's raw GetInt returned 177707632
-- for the boolean r.AllowOcclusionQueries in the 252 headset session.
local function culling_value(name,max_value,boolean)
    local proof={}
    local ok,err=pcall(function()
        assert(uevr.api:get_console_manager():find_variable(name),'CVar не найдена')
        local lib=get_library()
        proof.int=lib:GetConsoleVariableIntValue(name)
        proof.float=lib:GetConsoleVariableFloatValue(name)
        assert(finite(proof.int) and proof.int%1==0 and proof.int>=0 and proof.int<=max_value
            and proof.float==proof.int,'Недостоверное целое значение')
        if boolean then
            proof.boolean=lib:GetConsoleVariableBoolValue(name)
            assert(type(proof.boolean)=='boolean' and proof.boolean==(proof.int==1),'Показания Bool и Int расходятся')
        end
    end)
    if not ok then
        for k,v in pairs(proof) do
            if type(v)=='number' and not finite(v) then proof[k]=tostring(v) end
        end
        proof.error=tostring(err)
        return 'unknown',proof
    end
    return proof.int,proof
end
local function write_culling(mode,value)
    local pc=assert(uevr.api:get_player_controller(0),'Ожидание игрового контроллера')
    get_library():ExecuteConsoleCommand(pc,mode.cvar..' '..tostring(value),pc)
    assert(culling_value(mode.cvar,mode==modes.HZB and 2 or 1)==value,'Игра не подтвердила '..mode.cvar)
end
local function read_culling()
    local hz,hz_read=culling_value(modes.HZB.cvar,2)
    local instances,inst_read=culling_value(modes.instances.cvar,1)
    local queries,query_read=culling_value('r.AllowOcclusionQueries',1,true)
    return {hz=hz,instances=instances,queries=queries,
        kismet={hz=hz_read,instances=inst_read,queries=query_read},
        disable_hzb=flag(modes.HZB.flag),disable_instances=flag(modes.instances.flag)}
end
local function restore_culling()
    if not undo then return end
    local mode=assert(modes[undo.mode])
    assert(undo.value==0 and type(undo.disabled)=='boolean','Недопустимая копия настроек')
    local ok,err=pcall(function()
        local current=culling_value(mode.cvar,mode==modes.HZB and 2 or 1)
        assert(current~='unknown','Не удалось проверить '..mode.cvar)
        if current==1 then write_culling(mode,undo.value) end
    end)
    if undo.disabled and not flag(mode.flag) then set_flag(mode.flag,true) end
    assert(ok,err)
    assert(json.dump_file(restore_file,{},0)~=false,'Не закрыт журнал восстановления')
    undo=nil
end
local function finish_trial(reason)
    pending=nil;stop_requested=false
    if trial then
        trial.status=reason
        local ok,err=pcall(restore_culling)
        if not ok then trial.status=reason..'; восстановление ожидается: '..tostring(err) end
        trial_status=trial.status
        pcall(json.dump_file,trial_file,trial,0)
        trial=nil;reset_sample()
    end
end
local function start_trial(mode,point)
    assert(point and point.context=='hmd_gameplay','Нужна активная игровая сцена в шлеме')
    local values=read_culling()
    assert(values.hz~='unknown' and values.instances~='unknown','Не удалось проверить текущие параметры окклюзии')
    assert((mode=='HZB' and values.hz or values.instances)==0,'Исходная CVar должна быть 0')
    if mode=='HZB' then assert(values.queries==1,'r.AllowOcclusionQueries должна быть 1 для изолированного теста HZB') end
    trial={mode=mode,phase='A1',origin=point,initial=values,profile=runtime.enabled,windows={},
        query_read_incomplete=values.queries=='unknown',
        gpu={},source='post_engine_tick dt; SteamVR latest Gothic scene frame sampled by the monitor'}
    trial_status='A1: исходные настройки';reset_sample()
end
local function trial_values()
    local v=read_culling()
    local expected=trial.initial
    for _,key in ipairs({'hz','instances','disable_hzb','disable_instances'}) do
        local before=expected[key]
        local target=before
        if trial.phase=='B' then
            if key==(trial.mode=='HZB' and 'hz' or 'instances') then target=1 end
            if key==(trial.mode=='HZB' and 'disable_hzb' or 'disable_instances') then target=false end
        end
        assert(v[key]==target,'Настройка изменилась во время окна: '..key)
    end
    if trial.mode=='HZB' then
        assert(v.queries==1,'HZB: нет подтверждения r.AllowOcclusionQueries=1')
    elseif v.queries=='unknown' then
        trial.query_read_incomplete=true
    else
        local baseline=trial.verified_queries
        if baseline==nil and expected.queries~='unknown' then baseline=expected.queries end
        assert(baseline==nil or baseline==v.queries,'Изменилась r.AllowOcclusionQueries')
        trial.verified_queries=v.queries
    end
    return v
end
local function advance_trial(row)
    assert(row.stationary and row.scene.level==trial.origin.level and near_position(row.scene,trial.origin)
        and near_view(row.scene,trial.origin),'Изменились позиция или направление')
    row.occlusion=trial_values()
    row.steamvr_samples=trial.gpu
    if #trial.gpu>0 then
        local pre,post=0,0
        for _,sample in ipairs(trial.gpu) do pre=pre+sample.pre_ms;post=post+sample.post_ms end
        row.steamvr_mean={count=#trial.gpu,pre_ms=pre/#trial.gpu,post_ms=post/#trial.gpu}
    end
    trial.gpu={}
    if trial.windows.A1 then
        for key,v in pairs(trial.windows.A1.values) do assert(row.values[key]==v,'Изменилась настройка '..key) end
    end
    trial.windows[trial.phase]=row
    if trial.phase=='A1' then
        local mode=modes[trial.mode]
        local saved={mode=trial.mode,value=0,disabled=flag(mode.flag)}
        assert(json.dump_file(restore_file,saved,0)~=false,'Не удалось сохранить исходные настройки')
        undo=saved
        if saved.disabled then set_flag(mode.flag,false) end
        write_culling(mode,1)
        trial.phase='B';trial_values()
        trial_status='B: '..mode.cvar..'=1. Сравни вид обоих глаз.'
    elseif trial.phase=='B' then
        restore_culling();trial.phase='A2';trial_values();trial_status='A2: исходные настройки восстановлены'
    else
        local rows={}
        for _,phase in ipairs({'A1','B','A2'}) do
            local w=trial.windows[phase]
            local gpu=w.steamvr_mean and string.format('%.1f',w.steamvr_mean.pre_ms) or '--'
            rows[#rows+1]=string.format('%s: P95 %.1f ms, GPU (pre) %s ms',phase,w.p95_ms,gpu)
        end
        finish_trial(table.concat(rows,'\n'));return
    end
    reset_sample()
end
local function vr_enabled()
    local fn=_G.GothicVR_optimizer_vr_enabled
    if type(fn)~='function' then return false end
    local ok,on=pcall(fn)
    return ok and on==true
end
local function recover()
    local ok,saved=pcall(json.load_file,journal)
    runtime:recover(ok and type(saved)=='table' and saved.values or nil)
    assert(not next(runtime.owned),'Не завершено восстановление Optimizer')
    -- Migrate only known settings still equal to profile-2's applied values.
    local old_ok,old=pcall(json.load_file,legacy)
    if old_ok and type(old)=='table' and type(old.values)=='table' then
        local legacy_targets={['r.Streaming.PoolSize']=2048,['r.Shadow.MaxResolution']=1024,
            ['r.Shadow.MaxCSMResolution']=2048,['r.Shadow.Virtual.ResolutionLodBiasDirectional']=.5,
            ['r.Shadow.Virtual.ResolutionLodBiasLocal']=1,['r.VolumetricFog.GridPixelSize']=16,
            ['r.VolumetricFog.GridSizeZ']=64}
        local entries={}
        for name,target in pairs(legacy_targets) do
            local before=old.values[name]
            if finite(before) then
                local row=allowed[name]
                entries[name]={before=before,applied=P.target({name,target,row[3]},before)}
            end
        end
        runtime:recover(entries)
        assert(not next(runtime.owned),'Не завершено восстановление старого профиля')
        assert(json.dump_file(legacy,{values={}},0)~=false,'Не обновлён старый журнал')
    end
    recovered=true
end
local bridge,bridge_id,next_poll=nil,nil,0
local bridge_seconds,bridge_warmup,bridge_poll=30,8,30
local bridge_file='gothic_vr_bridge_benchmark.json'
local scale_file='gothic_vr_scale_restore.json'
local scale_preference_file='gothic_vr_manual_scale.json'
local preferred_scale -- nil keeps the original temporary controls; 0 means off for this profile
local profile_cmd,profile_error,preferred_optimizer
local profile_scales={0,0,58,50,0}
local preferred_quality,quality=false,false
local scale_name='r.ScreenPercentage'
local scale_owner,scale_loaded,manual_scale,manual_cmd,scale_retry
local next_manual_check=0
local scale_status='Исходный масштаб'
local cheeky_state
if cb.on_lua_event then
    cb.on_lua_event(function(event,value)
        if event=='cheeky.foveated_dlss.load_state.v1' then cheeky_state=value end
    end)
end
local function save_scale(entry)
    assert(json.dump_file(scale_file,entry or {},0)~=false,'Не сохранён журнал масштаба')
end
local function remember_scale(value)
    if preferred_scale==nil or preferred_scale==value then return end
    assert(json.dump_file(scale_preference_file,{percent=value,optimizer=preferred_optimizer},0)~=false,'Не сохранён выбор масштаба')
    preferred_scale=value
end
local function scale_write(value)
    local pc=assert(uevr.api:get_player_controller(0),'Нет игрового контроллера')
    get_library():ExecuteConsoleCommand(pc,scale_name..' '..string.format('%.6f',value),pc)
    assert(same(read(scale_name),value),'Игра отклонила масштаб')
end
local function restore_scale()
    if not scale_owner then return true end
    local actual=read(scale_name)
    assert(finite(actual),'Масштаб пока недоступен')
    local conflict=not same(actual,scale_owner.applied) and not same(actual,scale_owner.before)
    if same(actual,scale_owner.applied) then scale_write(scale_owner.before) end
    save_scale(nil);scale_owner=nil;manual_scale=nil
    scale_status=conflict and 'Масштаб изменён другим владельцем; оставлен его выбор' or 'Исходный масштаб восстановлен'
    return not conflict
end
local function set_scale(value)
    assert(not scale_owner and (value==50 or value==58),'Недопустимый масштаб')
    local before=read(scale_name)
    assert(finite(before) and before>=25 and before<=200 and not same(before,value),'Исходный масштаб недоступен или уже равен цели')
    local entry={before=before,applied=value}
    save_scale(entry);scale_owner=entry;scale_write(value)
end
local function scale_environment(isolated)
    if isolated then
        local ok,config=pcall(fs.read,'cheeky.txt')
        local opted_in=ok and type(config)=='string' and config:match('^%s*disableMod%s*=%s*([01])%s*$')=='0'
        assert(not opted_in,'Для изолированного замера отключи Cheeky')
        assert(cheeky_state==nil or cheeky_state=='disabled','Загрузчик Cheeky не подтвердил отключение')
    end
    assert(same(read('r.NGX.DLSS.Enable'),1) and same(read('r.DynamicRes.OperationMode'),0),'Требуется активный DLSS и фиксированный масштаб')
end
local bridge_observe={'r.ScreenPercentage','r.SecondaryScreenPercentage.GameViewport','sg.ViewDistanceQuality',
    'sg.EffectsQuality','sg.FoliageQuality','sg.TextureQuality','sg.ShadowQuality','r.AntiAliasingMethod',
    'r.NGX.DLSS.Enable','r.NGX.DLSS.Quality','r.Streamline.DLSSG.Enable','r.FidelityFX.FI.Enabled',
    'r.DynamicRes.OperationMode','r.HZBOcclusion','r.InstanceCulling.OcclusionCull','r.AllowOcclusionQueries',
    'r.VSync','t.MaxFPS','r.ShadowQuality','r.Shadow.Virtual.Enable','r.VolumetricFog','r.Streaming.LimitPoolSizeToVRAM'}
local function bridge_settings()
    local v={}
    for _,row in ipairs(P.settings) do v[row[1]]=read(row[1]) or 'unavailable' end
    for _,name in ipairs(bridge_observe) do v[name]=read(name) or 'unavailable' end
    for _,key in ipairs({'VR_RenderingMethod','VR_NativeStereoFix','VR_DisableHZBOcclusion','VR_DisableInstanceCulling'}) do
        local value=uevr.params.vr:get_mod_value(key)
        v[key]=value and value~='' and value or 'unavailable'
    end
    if uevr.params.vr.get_hmd_width and uevr.params.vr.get_hmd_height then
        v.hmd_width=uevr.params.vr.get_hmd_width()
        v.hmd_height=uevr.params.vr.get_hmd_height()
    end
    return v
end
local function save_bridge()
    assert(json.dump_file(bridge_file,bridge,0)~=false,'Не записан замер у моста')
end
local function end_bridge(reason)
    if not bridge then return end
    local original=bridge.original_profile
    bridge.status=reason
    local restored_scale=true
    if bridge.scale_percent and scale_owner then
        local ok,result=pcall(restore_scale)
        restored_scale=ok and result
        if not ok then scale_status=tostring(result) end
    end
    if runtime.enabled~=original then
        if original then runtime:apply() else runtime:restore() end
    end
    bridge.restored=restored_scale and runtime.enabled==original and not next(runtime.errors) and not next(runtime.conflicts)
    requested=original;last_request=original
    save_bridge();bridge=nil;reset_sample()
end
local function bridge_phase()
    local enabled=bridge.order[bridge.index]=='on'
    if runtime.enabled~=enabled then
        if enabled then assert(runtime:apply(),'Не включён профиль') else runtime:restore() end
    end
    assert(runtime.enabled==enabled and not next(runtime.errors) and not next(runtime.conflicts),'Профиль применён частично')
    if bridge.scale_percent then
        scale_environment(true)
        if bridge.index==1 then
            assert(not manual_scale and not scale_owner,'Сначала верни ручной масштаб к исходному')
            bridge.original_scale=read(scale_name)
            assert(finite(bridge.original_scale) and not same(bridge.original_scale,bridge.scale_percent),'Нет различия масштаба A и B')
        elseif bridge.index==2 then set_scale(bridge.scale_percent)
        else assert(restore_scale(),'Масштаб изменён извне') end
    end
    requested=enabled;last_request=enabled
    bridge.status='warmup';save_bridge();reset_sample(bridge_warmup)
end
local function bridge_playing(pc)
    return pc and uevr.params.vr.is_hmd_active() and _G.GothicVR_performance_context()=='hmd_gameplay'
        and not uevr.params.functions.is_drawing_ui() and not pc:IsMoveInputIgnored()
end
local function bridge_point(pc)
    if not bridge_playing(pc) then return end
    local p=capture_scene(pc)
    if not p or not p.level:find('/Game/Maps/MainMap/MainMap.MainMap.',1,true) then return end
    local adapter=_G.GothicVR_hero_bench_adapter
    local view=adapter and adapter.view and adapter.view()
    if not view then return end
    for _,key in ipairs({'x','y','z','yaw','pitch'}) do if not finite(view[key]) then return end end
    p.controller_yaw=p.yaw;p.controller_pitch=p.pitch
    p.yaw=view.yaw;p.pitch=view.pitch;p.tracked_view=view
    return p
end
-- Route samples are optional. Read the actual settings at the two ends of the window.
local function route_settings()
    local vr=uevr.params.vr
    return {optimizer=runtime.enabled,scale=read(scale_name),cheeky_loader=cheeky_state or 'unknown',
        texture_pool=read('r.Streaming.PoolSize'),fixed_pool=read('r.Streaming.UseFixedPoolSize'),
        streaming_frames=read('r.Streaming.FramesForFullUpdate'),
        width=vr.get_hmd_width(),height=vr.get_hmd_height(),stereo=vr:get_mod_value('VR_RenderingMethod'),
        stereo_fix=vr:get_mod_value('VR_NativeStereoFix'),aa=read('r.AntiAliasingMethod'),
        dlss=read('r.NGX.DLSS.Enable'),dynamic=read('r.DynamicRes.OperationMode'),
        game_fg=read('r.Streamline.DLSSG.Enable'),fsr_fg=read('r.FidelityFX.FI.Enabled'),
        shadow=read('r.ShadowQuality'),virtual_shadow=read('r.Shadow.Virtual.Enable')}
end
-- A route can borrow the original pool or the previous profile's pool for one window.
local pool_test={}
local function journal_pool(entry,value)
    local old=entry.route_pool
    entry.route_pool=value
    local ok,message=pcall(runtime.save,runtime)
    if not ok then entry.route_pool=old;error(message) end
end
local function restart_route()
    route_anchor,route_poll,route_still=nil,0,0
    reset_sample(8)
end
local function begin_pool_test(pc,target)
    local entry=runtime.owned[pool_name]
    assert(record_route and requested and runtime.enabled and not (runtime.quality or bridge or trial or pending),'Сначала включи запись маршрута и Optimizer')
    assert(uevr.params.vr.is_hmd_active() and _G.GothicVR_performance_context()=='hmd_gameplay','Загрузи сохранение в шлеме')
    assert(entry and entry.before==400 and entry.applied==profile_pool and same(read(pool_name),profile_pool)
        and same(read('r.Streaming.UseFixedPoolSize'),1) and same(read('r.Streaming.FramesForFullUpdate'),8),
        'Для контроля нужен действующий профиль 400 → 3072 МБ с фиксированным пулом и интервалом 8')
    assert(target==400 or target==2048,'Неизвестный размер пула')
    if target~=entry.before then journal_pool(entry,target) end
    pool_test.target=target;pool_test.controller=pc
    pool_test.until_time=os.time()+120
    pool_test.check_at=0
    write(pool_name,target)
    assert(same(read(pool_name),target),'Игра отклонила размер пула')
    pool_test.message=string.format('Пул %d МБ до конца прохода или двух минут',target)
    restart_route()
end
local function finish_pool_test()
    local entry=runtime.owned[pool_name]
    if requested and runtime.enabled and entry and entry.applied==profile_pool then
        local actual=read(pool_name)
        assert(finite(actual),'Ожидание доступа к пулу текстур')
        if same(actual,pool_test.target) then
            write(pool_name,profile_pool)
            actual=read(pool_name)
            assert(same(actual,profile_pool),'Ожидание восстановления пула Optimizer')
        end
        if entry.route_pool then journal_pool(entry,nil) end
        pool_test.message=string.format('Контроль окончен. Пул %.0f МБ',actual)
    else
        pool_test.message='Контроль окончен'
    end
    pool_test.controller=nil;pool_test.until_time=nil;pool_test.stop=nil
    restart_route()
end
-- Align the first window of a walk to leaving a stationary point. Ordinary
-- ten-second reports keep running while the player is waiting at the start.
local function align_route(pc,dt)
    if route then return end
    route_poll=route_poll+dt
    if route_poll<.1 then return end
    local span=route_poll;route_poll=0
    if span>.4 or not bridge_playing(pc) then route_anchor=nil;route_still=0;return end
    local p=capture_scene(pc)
    if not p or not p.level:find('/Game/Maps/MainMap/MainMap.',1,true) then route_anchor=nil;route_still=0;return end
    if route_anchor and route_anchor.level==p.level then
        local dx,dy,dz=p.x-route_anchor.x,p.y-route_anchor.y,p.z-route_anchor.z
        if dx*dx+dy*dy+dz*dz<=12^2 then
            route_still=route_still+span
            return
        end
        if route_still>=1 then
            reset_sample(0)
            route={start_unix=os.time(),open=route_settings(),points={}}
        end
    end
    route_anchor=p;route_still=0
end
local function route_point(pc,point,dt,finishing)
    if not bridge_playing(pc) or not point.level:find('/Game/Maps/MainMap/MainMap.MainMap.',1,true) then
        route=nil
        return
    end
    local adapter=_G.GothicVR_hero_bench_adapter
    local view=adapter and adapter.view and adapter.view()
    if not view or not finite(view.yaw) or not finite(view.pitch) then route=nil;return end
    if not route then return end
    route.points[#route.points+1]={t=finishing and elapsed+dt or elapsed,x=point.x,y=point.y,z=point.z,
        yaw=view.yaw,pitch=view.pitch}
    if finishing then route.close=route_settings();route.end_unix=os.time() end
end
local function poll_bridge(pc)
    local now=os.time and os.time()
    if not finite(now) or trial or pending or now<next_poll then return end
    next_poll=now+bridge_poll
    local ok,c=pcall(json.load_file,'gothic_vr_bridge_benchmark_command.json')
    if not ok or type(c)~='table' or type(c.id)~='string' or c.id=='' or c.id==bridge_id then return end
    if not bridge_id then
        local found,previous=pcall(json.load_file,bridge_file)
        if found and type(previous)=='table' then bridge_id=previous.id end
        if c.id==bridge_id then return end
    end
    if c.profile~='aba' and c.profile~='on' and c.profile~='off' and c.profile~='scale_aba' then return end
    if c.profile=='scale_aba' and c.scale_percent~=nil and c.scale_percent~=50 and c.scale_percent~=58 then return end
    if not finite(c.expires_unix) or now>=c.expires_unix then return end
    if not finite(c.x) or not finite(c.y) or not finite(c.z) or not finite(c.hmd_hz) or c.hmd_hz<30 or c.hmd_hz>240 then return end
    local p=bridge_point(pc)
    if not p or (p.x-c.x)^2+(p.y-c.y)^2+(p.z-c.z)^2>800^2 then return end
    bridge_id=c.id
    if manual_scale then
        assert(json.dump_file(bridge_file,{id=c.id,status='rejected: manual scale active',restored=true},0)~=false)
        return
    end
    bridge={id=c.id,label=c.label,profile=c.profile,expected_hz=c.hmd_hz,original_profile=runtime.enabled,
        origin=p,requested_site={x=c.x,y=c.y,z=c.z},index=1,windows={},accepted_unix=now,expires_unix=c.expires_unix,
        warmup_seconds=bridge_warmup,window_seconds=bridge_seconds,
        scale_percent=c.profile=='scale_aba' and (c.scale_percent or 50) or nil,
        order=c.profile=='scale_aba' and {'off','off','off'} or (c.profile=='aba' and {'off','on','off'} or {c.profile})}
    bridge_phase()
end
local function check_bridge_view(p)
    assert(p and p.level==bridge.origin.level and near_position(p,bridge.origin) and
        near_position(p.tracked_view,bridge.origin.tracked_view) and near_view(p,bridge.origin),
        'Утрачен шлем, MainMap или исходный ракурс у моста')
end
local function store_bridge_window(row)
    assert(row.stationary and row.scene.context=='hmd_gameplay' and row.seconds>=bridge_seconds,'Неполное окно')
    row.frame_intervals_ms={}
    row.over_hmd_budget=0
    for i,dt in ipairs(samples) do
        row.frame_intervals_ms[i]=dt*1000
        if dt>1/bridge.expected_hz then row.over_hmd_budget=row.over_hmd_budget+1 end
    end
    row.start_unix=bridge.window_start;row.end_unix=os.time()
    assert(row.end_unix>=row.start_unix and math.abs(row.end_unix-row.start_unix-row.seconds)<=2,
        'Время ОС и игрового окна расходятся')
    row.values=bridge_settings()
    if bridge.scale_percent then
        scale_environment(true)
        row.scale_target=bridge.index==2 and bridge.scale_percent or bridge.original_scale
        assert(same(row.values[scale_name],row.scale_target),'Игра перезаписала масштаб')
        row.scale_actual=row.values[scale_name]
    end
    for key,v in pairs(bridge.open_values) do assert(row.values[key]==v,'CVar изменилась в окне: '..key) end
    bridge.open_values=nil
    row.cpu_gpu_source='post-engine-tick delta; CPU/GPU split and actual headset Hz require external capture'
    bridge.windows[bridge.index]=row
    local first=bridge.windows[1]
    for name,value in pairs(first.values) do
        local target=value
        if bridge.scale_percent and name==scale_name then target=row.scale_target end
        if row.profile~=first.profile and allowed[name] and finite(value) then
            local setting=runtime.values[name]
            if type(setting)=='table' then target=setting.target end
        end
        assert(row.values[name]==target,'Изменилось исходное состояние '..name)
    end
    if bridge.profile=='aba' and row.profile=='optimizer' then assert(next(row.changed),'Профиль не изменил ни одной CVar') end
    if bridge.index==#bridge.order then end_bridge('complete');return end
    bridge.index=bridge.index+1;bridge.window_start=nil;bridge_phase()
end
cb.on_post_engine_tick(function(_,dt)
    local previous,now_clock=previous_callback,os.clock()
    previous_callback=now_clock
    local ok,err=pcall(function()
        -- Avoid serializing the five-second trail and the ten-second report on
        -- the same tick. The reset handler still flushes the latest trace.
        if history_due then
            local began=os.clock()
            export_history(false)
            history.write_ms=(history.write_ms or 0)+(os.clock()-began)*1000
        end
        if not restore_checked then
            local loaded,data=pcall(json.load_file,restore_file)
            if loaded and type(data)=='table' and data.mode then undo=data end
            restore_checked=true
        end
        if undo and not trial then
            local now=os.clock()
            if now<(undo.retry_time or 0) then return end
            undo.retry_time=now+1
            restore_culling()
        end
        -- No game mutations until there is a player controller.
        local pc=uevr.api:get_player_controller(0)
        if not scale_loaded then
            local pref_ok,pref=pcall(json.load_file,scale_preference_file)
            if pref_ok and type(pref)=='table' and pref.profile==6 then
                pref={percent=0,optimizer=false,profile=1}
                assert(json.dump_file(scale_preference_file,pref,0)~=false,'Не сохранён выбор профиля')
            end
            if pref_ok and type(pref)=='table' and (pref.percent==0 or pref.percent==50 or pref.percent==58) then
                preferred_scale=pref.percent
                if type(pref.optimizer)=='boolean' then preferred_optimizer=pref.optimizer end
                preferred_quality=pref.profile==5 and preferred_optimizer==true and pref.percent==0
            end
            local loaded,data=pcall(json.load_file,scale_file)
            if loaded and type(data)=='table' and finite(data.before) and data.before>=25 and data.before<=200
                and (data.applied==50 or data.applied==58) then scale_owner=data end
            scale_loaded=true
        end
        if scale_owner and not (bridge or manual_scale) and pc and (not scale_retry or os.clock()>=scale_retry) then
            scale_retry=os.clock()+1
            restore_scale()
        end
        if not pc then
            pool_test.start=nil
            if pool_test.until_time then pool_test.stop=true end
            manual_scale=nil -- pending ownership journal is retried when a controller returns
            if bridge then end_bridge('lost_player_controller') end
            if trial then finish_trial('Изменился игровой мир') end
            pending=nil
            if scene or next(reports) then reports={};reset_sample() end
            return
        end
        if recovery_failed then return end
        if not recovered then
            local success,message=pcall(recover)
            if not success then recovery_failed=true;error(message) end
        end
        local on=vr_enabled()
        if on~=vr_previous then
            requested=on and (preferred_optimizer==true or preferred_optimizer==nil and P.auto_enable);vr_previous=on
            quality=on and preferred_quality
            reports={};reset_sample()
        end
        if not on then requested=false end
        if pool_test.start then
            local target=pool_test.start
            pool_test.start=nil
            local accepted,message=pcall(begin_pool_test,pc,target)
            if not accepted then
                pool_test.message=tostring(message)
                if pool_test.until_time then pool_test.stop=true end
            end
        end
        if pool_test.until_time and os.time()>=pool_test.check_at then
            local now=os.time()
            pool_test.check_at=now+1
            if pool_test.stop or not (requested and record_route and on) or pending or manual_cmd
                or now>=pool_test.until_time or pc~=pool_test.controller or not uevr.params.vr.is_hmd_active()
                or _G.GothicVR_performance_context()~='hmd_gameplay' or not same(read(pool_name),pool_test.target) then
                pool_test.stop=true
                finish_pool_test()
            end
        end
        if manual_scale and (not on or os.clock()>=next_manual_check) then
            next_manual_check=os.clock()+1
            local actual=read(scale_name)
            if not on then manual_scale=nil;restore_scale()
            elseif finite(actual) and not same(actual,manual_scale) then
                remember_scale(0);manual_scale=nil;restore_scale()
            end
        end
        if preferred_scale and preferred_scale>0 and not (manual_cmd or manual_scale or scale_owner or bridge or trial or pending)
            and on and os.clock()>=next_manual_check then
            next_manual_check=os.clock()+1
            if bridge_playing(pc) then manual_cmd=preferred_scale end
        end
        local selection=profile_cmd
        if selection then
            profile_cmd=nil
            if runtime.quality and selection~=5 then
                runtime:restore();last_request=false
                if next(runtime.errors) then profile_error=true;selection=nil end
            end
            if selection==5 and not pcall(scale_environment,false) then
                selection=nil;profile_error=true
            end
            if selection==1 and next(runtime.errors) then
                runtime:restore()
                if next(runtime.errors) then selection=nil;profile_error=true end
            end
            if selection then manual_cmd=profile_scales[selection] end
        end
        if manual_cmd then
            local value=manual_cmd;manual_cmd=nil
            local accepted,message=pcall(function()
                assert(not bridge and not trial and not pending,'Сначала заверши замер')
                if value==0 then assert(restore_scale(),'Масштаб изменён другим владельцем');manual_scale=nil;if not selection then remember_scale(0) end
                else
                    assert(on,'Сначала включи VR')
                    scale_environment(false)
                    if manual_scale then manual_scale=nil;assert(restore_scale(),'Масштаб изменён другим владельцем') end
                    if not same(read(scale_name),value) then set_scale(value) end
                    if not selection then remember_scale(value) end;manual_scale=value
                    scale_status=string.format('Масштаб %.1f%%',read(scale_name))
                end
            end)
            if not accepted then
                scale_status=tostring(message)
                if selection then profile_error=true;selection=nil end
            elseif selection then requested=selection~=1;quality=selection==5 end
        end
        if not quality and not bridge and not pool_test.until_time and requested==last_request and on and (not scale_owner or manual_scale) then poll_bridge(pc) end
        if bridge then
            if bridge.scale_percent then assert(cheeky_state==nil or cheeky_state=='disabled','Изменён загрузчик Cheeky') end
            assert(not pending and not trial and requested==last_request,'Изменён профиль или запущена другая проверка')
            assert(on and bridge_playing(pc),'Утрачена игровая сцена в шлеме')
        end
        if trial and (stop_requested or not on or requested~=last_request or _G.GothicVR_performance_context()~='hmd_gameplay'
            or os.clock()-trial.started>75) then finish_trial('Проверка остановлена') end
        if pending then
            local mode=pending;pending=nil
            assert(on,'Включи общий VR')
            start_trial(mode,capture_scene(pc));trial.started=os.clock()
        end
        if requested~=last_request or (requested and runtime.quality~=quality) then
            last_request=requested -- failures never cause a command storm each frame
            if requested then
                if quality==true and not pcall(scale_environment,false) then quality=false;profile_error=true;selection=nil end
                runtime:apply(quality)
            else runtime:restore() end
            status=runtime.enabled and 'Оптимизация включена' or 'Исходные настройки восстановлены'
            if next(runtime.errors) then status=status..' — есть ошибки, см. отчёт' end
            reset_sample()
        end
        if selection then
            if runtime.enabled==requested and not next(runtime.errors) then
                local scale=profile_scales[selection]
                local saved=json.dump_file(scale_preference_file,{percent=scale,optimizer=requested,profile=selection},0)
                if saved~=false then preferred_scale=scale;preferred_optimizer=requested;preferred_quality=quality end
                profile_error=saved==false
            else profile_error=true end
        end
        if not on or not finite(dt) or dt<=0 then return end
        if warmup>0 then warmup=warmup-dt;return end
        if record_route and not bridge and not trial then
            local aligned=pcall(align_route,pc,dt)
            if not aligned then route=nil;route_anchor=nil;route_still=0 end
        end
        if bridge and bridge.skip_interval then
            bridge.skip_interval=nil;bridge.window_start=os.time();return
        end
        if bridge and not bridge.window_start then
            check_bridge_view(bridge_point(pc))
            bridge.open_values=bridge_settings();bridge.status='sampling';save_bridge()
            bridge.window_start=false;bridge.skip_interval=true
            return
        end
        local duration=bridge and bridge_seconds or 10
        if elapsed>=scene_due or elapsed+dt>=duration then
            if bridge and bridge.scale_percent then
                local expected=bridge.index==2 and bridge.scale_percent or bridge.original_scale
                assert(same(read(scale_name),expected),'Масштаб изменился во время окна')
            end
            local captured,point=pcall(bridge and bridge_point or capture_scene,pc)
            if not captured or not point then
                if bridge then end_bridge('lost_scene');return end
                if trial then finish_trial('Не удалось получить игровую сцену') end
                reports={};reset_sample()
                return
            end
            if bridge then check_bridge_view(point) end
            if trial then
                assert(point.level==trial.origin.level and near_position(point,trial.origin) and near_view(point,trial.origin),
                    'Изменились позиция или направление')
                if elapsed>=(trial.next_gpu or 0) then
                    trial.next_gpu=elapsed+1
                    trial_values()
                    local loaded,m=pcall(json.load_file,'gothic_vr_metrics.json')
                    local now=os.time and os.time()
                    if finite(now) and loaded and type(m)=='table' and m.gothic_scene and finite(m.timestamp)
                        and m.timestamp~=trial.last_stamp and now-m.timestamp>=0 and now-m.timestamp<=2
                        and finite(m.scene_pre_gpu_ms) and finite(m.scene_post_gpu_ms) then
                        if finite(m.hmd_hz) then
                            trial.hmd_hz=trial.hmd_hz or m.hmd_hz
                            assert(math.abs(m.hmd_hz-trial.hmd_hz)<1,'Изменилась частота шлема')
                        end
                        trial.last_stamp=m.timestamp
                        trial.gpu[#trial.gpu+1]={timestamp=m.timestamp,pre_ms=m.scene_pre_gpu_ms,post_ms=m.scene_post_gpu_ms,
                            hz=m.hmd_hz,client_interval_ms=m.client_interval_ms}
                    end
                end
            end
            if scene and scene.level~=point.level then reports={};reset_sample();return end
            if scene and scene.context~=point.context then reset_sample();return end
            if route then
                local ok=pcall(route_point,pc,point,dt,elapsed+dt>=duration)
                if not ok then route=nil end
            end
            if not scene and not trial and point.context=='hmd_gameplay' and os.time then
                gpu_window={last_stamp=os.time(),count=0,pre=0,post=0}
            end
            last_point=point
            scene=scene or point
            position_stable=position_stable and near_position(scene,point)
            view_stable=view_stable and near_view(scene,point)
            scene_due=elapsed+.5
        end
        if #samples==0 then window_start=previous end
        samples[#samples+1]=dt;elapsed=elapsed+dt
        if elapsed<duration and (bridge or #samples<4096) then return end
        local row=P.stats(samples,window_start and now_clock-window_start)
        row.profile=runtime.quality and 'vd_ofxr_45' or (runtime.enabled and 'optimizer' or 'baseline')
        row.scene=scene
        row.stationary=position_stable and view_stable
        if route and route.close then row.route=route end
        if phase_samples.total then
            row.lua_phases={source='os.clock around GothicVR post-engine-tick callback; one in seven ticks',count=#phase_samples.total,ms={}}
            for name,values in pairs(phase_samples) do
                local sum=0
                for _,v in ipairs(values) do sum=sum+v end
                table.sort(values)
                row.lua_phases.ms[name]={avg=sum/#values,p95=values[math.ceil(.95*#values)],max_ms=values[#values],count=#values}
            end
        end
        local errors={};for k,v in pairs(runtime.errors) do errors[k]=v end
        local current={}
        for _,setting in ipairs(runtime.quality and P.quality_settings or P.settings) do current[setting[1]]=read(setting[1]) or 'unavailable' end
        -- Also observe the actual shadow and primary-resolution values.
        for _,name in ipairs({'r.ShadowQuality','r.Shadow.Virtual.Enable','r.VolumetricFog','r.Streaming.LimitPoolSizeToVRAM',scale_name,
            'r.VSync','rhi.SyncInterval'}) do
            current[name]=read(name) or 'unavailable'
        end
        row.values=current
        row.changed={}
        if runtime.enabled then
            for name,entry in pairs(runtime.values) do
                if type(entry)=='table' and finite(current[name]) and not same(current[name],entry.before) then
                    row.changed[name]={before=entry.before,actual=current[name]}
                end
            end
        end
        if trial then
            trial.next_gpu=0
            advance_trial(row)
            return
        end
        local ok_culling,culling=pcall(read_culling)
        if ok_culling then row.occlusion=culling end
        if gpu_window and gpu_window.count>0 then
            local w=gpu_window
            row.steamvr_mean={source='SteamVR GetFrameTiming, Gothic scene, sparse unique monitor timestamps',
                count=w.count,pre_ms=w.pre/w.count,post_ms=w.post/w.count,
                first_timestamp=w.first_stamp,last_timestamp=w.last_stamp,
                hmd_hz_min=w.hz_min,hmd_hz_max=w.hz_max}
        end
        if bridge then store_bridge_window(row);return end
        row.ended_unix=os.time and os.time()
        if scene.context=='hmd_gameplay' then
            local vr=uevr.params and uevr.params.vr
            if vr then
                pcall(function()
                    row.xr={api=vr.is_openxr and vr.is_openxr() and 'OpenXR' or vr.is_openvr and vr.is_openvr() and 'OpenVR' or 'unknown',
                        width=vr.get_hmd_width and vr.get_hmd_width(),height=vr.get_hmd_height and vr.get_hmd_height(),
                        stereo=vr.get_mod_value and vr:get_mod_value('VR_RenderingMethod')}
                    if vr.get_mod_value then
                        row.xr.uncap=vr:get_mod_value('VR_UncapFramerate')
                        row.xr.sync_mode=vr:get_mod_value('VR_SynchronizationMode')
                    end
                end)
            end
            for _,key in ipairs({'r.NGX.DLSS.Enable','r.Streamline.DLSSG.Enable','r.FidelityFX.FI.Enabled','r.DynamicRes.OperationMode'}) do
                local ok,v=pcall(read,key)
                current[key]=ok and v or 'unavailable'
            end
        end
        if runtime.quality and scene.context=='hmd_gameplay' and not pool_test.until_time then runtime:budget(row) end
        reports[row.profile]=row
        if scene.context=='hmd_gameplay' then last_gameplay[row.profile]=row end
        local write_start=os.clock()
        json.dump_file('gothic_vr_optimizer_sample.json',{version=P.version,status=status,
            requested=requested,enabled=runtime.enabled,samples=reports,values=current,
            last_hmd_gameplay=last_gameplay,
            changes=row.changed,errors=errors,conflicts=runtime.conflicts,
            same_stationary_view=matching_pair(),
            note='Post-engine-tick dt. callback_hz uses Lua os.clock between callbacks. A timing_mismatch flags more than 15% disagreement. Scene sampled every 0.5 s using pawn position (50 cm) and controller rotation (10 degrees). Optional steamvr_mean uses sparse application GPU samples. Dynamic scene contents are unmeasured.'},0)
        history_due=history.enabled and history.seconds-last_export>=30
        history.write_ms=(os.clock()-write_start)*1000
        if pool_test.until_time and row.route and not row.stationary then
            pool_test.stop=true;pool_test.check_at=0
        end
        reset_sample(0)
    end)
    if not ok then
        if not bridge and scale_owner and not manual_scale then scale_status=tostring(err) end
        if bridge then pcall(end_bridge,'aborted: '..tostring(err)) end
        if trial then finish_trial(tostring(err)) else trial_status=tostring(err) end
        status='Optimizer: '..tostring(err)
    end
end)
_G.GothicVR_graphics_profiles={
    get=function()
        if profile_cmd then return profile_cmd,'pending' end
        if requested and runtime.quality then return 5,profile_error and 'error' or 'ready' end
        local scale=manual_cmd or manual_scale or preferred_scale or 0
        local id
        if requested then
            if scale==0 then id=2 elseif scale==58 then id=3 elseif scale==50 then id=4 end
        elseif scale==0 then id=1 end
        return id,profile_error and 'error' or 'ready'
    end,
    select=function(id)
        if not profile_scales[id] or not vr_enabled() or bridge or trial or pending or pool_test.until_time then
            profile_error=true;return false
        end
        profile_cmd=id;profile_error=false;return true
    end
}
-- The saved reports keep their historical messages. Localize the displayed
-- statuses, including retained errors, against the currently selected language.
local phrases={}
for key,row in pairs(require('gothic_ui_strings')) do
    if key:sub(1,4)=='opt_' then phrases[#phrases+1]={key=key,ru=row.ru} end
end
table.sort(phrases,function(a,b)return #a.ru>#b.ru end)
local status_cache={}
local function display_status(message,lang)
    if lang=='ru' then return message end
    local entry=status_cache[message]
    if entry and entry.lang==lang then return entry.text end
    local text=message
    for _,phrase in ipairs(phrases) do
        local source=phrase.ru
        if source:find('%%') then
            -- Lua pattern escaping is simpler with the numeric field split out.
            local first,last=source:find('%%%.?%d*[df]')
            if first then
                local function escape(s)return (s:gsub('(%W)','%%%1'))end
                local pattern=escape(source:sub(1,first-1))..'([%d%.]+)'..escape((source:sub(last+1):gsub('%%%%','%%')))
                text=text:gsub(pattern,function(n)return string.format(i18n.text(phrase.key,lang),tonumber(n)) end)
            end
        else
            local first,last=text:find(source,1,true)
            if first then text=text:sub(1,first-1)..i18n.text(phrase.key,lang)..text:sub(last+1) end
        end
    end
    if #message<2048 then
        if not entry and (status_cache.count or 0)>=32 then status_cache={} end
        if not entry then status_cache.count=(status_cache.count or 0)+1 end
        status_cache[message]={lang=lang,text=text}
    end
    return text
end
_G.GothicVR_draw_graphics_profile=function()
    local lang=i18n.language()
    local changed,value=imgui.checkbox(i18n.text('opt_profile_label',lang),requested)
    if changed then
        if runtime.quality then profile_cmd=value and 2 or 1
        elseif vr_enabled() then requested=value else status='Сначала включи общую галочку VR' end
    end
    if runtime.enabled and finite(observed_pool) then
        imgui.text(string.format(i18n.text('opt_pool_display',lang),observed_pool))
    end
    for _,value in ipairs({58,50}) do
        local label=preferred_scale~=nil and i18n.text('opt_scale_saved',lang) or i18n.text('opt_scale_temp',lang)
        local selected,active=imgui.checkbox(i18n.text('opt_dlss_scale',lang)..value..label,manual_scale==value or preferred_scale==value)
        if selected then
            if runtime.quality then profile_cmd=active and (value==58 and 3 or 4) or 2
            else manual_cmd=active and value or 0 end
        end
    end
    imgui.text(display_status(scale_status,lang))
end
local function draw_optimizer()
    local lang=i18n.language()
    imgui.text('GothicVR Optimizer '..P.version..i18n.text('opt_default_off',lang))
    imgui.text(display_status(status,lang))
    local c,v=imgui.checkbox(i18n.text('opt_details',lang),detailed);if c then detailed=v end
    if not detailed then return end
    local change_trace,trace=imgui.checkbox(i18n.text('opt_trace_hitches',lang),history.enabled)
    if change_trace then
        history.enabled=trace;history.boundary()
        _G.GothicVR_perf_begin=trace and history.begin or nil
        _G.GothicVR_perf_event=trace and history.event or nil
    end
    imgui.text(string.format('>33.3 / 50 / 100 ms   %d / %d / %d',history.over33,history.over50,history.over100))
    local route_changed,route_value=imgui.checkbox(i18n.text('opt_record_route',lang),record_route)
    if route_changed then
        record_route=route_value
        route=nil;route_anchor=nil;route_poll=0;route_still=0
    end
    if imgui.button then
        if pool_test.until_time then
            if imgui.button(i18n.text('opt_end_pool',lang)) then pool_test.stop=true end
        elseif record_route and runtime.enabled and not (runtime.quality or bridge or trial or pending) then
            if imgui.button(i18n.text('opt_pool_400',lang)) then pool_test.start=400 end
            if imgui.button(i18n.text('opt_pool_2048',lang)) then pool_test.start=2048 end
        end
        if pool_test.message then imgui.text(display_status(pool_test.message,lang)) end
        if trial then
            if imgui.button(i18n.text('opt_stop_occlusion',lang)) then stop_requested=true end
        elseif not pool_test.until_time and not runtime.quality then
            if imgui.button(i18n.text('opt_hzb',lang)) then pending='HZB' end
            if imgui.button(i18n.text('opt_instance_occlusion',lang)) then pending='instances' end
        end
        imgui.text(display_status(trial_status,lang))
    end
    imgui.text(i18n.text('opt_shadows',lang))
    imgui.text(i18n.text('opt_compare_hint',lang))
    for _,mode in ipairs({'baseline','optimizer'}) do
        local row=reports[mode]
        if row then imgui.text(string.format('%s: %.1f FPS / %.1f ms (P95 %.1f ms)',mode=='baseline' and i18n.text('game_settings',lang) or 'Optimizer',row.fps,row.frame_ms,row.p95_ms)) end
    end
    local vd=reports.vd_ofxr_45
    if vd then imgui.text(string.format('VD / OFXR   %.1f FPS   P95 %.1f ms   %.1f%%',vd.fps,vd.p95_ms,vd.render_scale or 0)) end
    if reports.baseline and reports.optimizer then
        imgui.text(matching_pair() and i18n.text('opt_pose_matched',lang) or i18n.text('opt_stand_still',lang))
    end
    for name,err in pairs(runtime.errors) do imgui.text(name..': '..display_status(tostring(err),lang)) end
end
local optimizer_font
cb.on_draw_ui(function()
    if optimizer_font==nil and imgui.load_font then
        local ok,font=pcall(imgui.load_font,'gothicvr-arial.ttf',20,i18n.glyphs)
        optimizer_font=ok and font or false
    end
    if optimizer_font then imgui.push_font(optimizer_font) end
    local ok,err=pcall(draw_optimizer)
    if optimizer_font then imgui.pop_font() end
    if not ok then error(err) end
end)
cb.on_script_reset(function()
    export_history(true)
    _G.GothicVR_perf_begin=nil
    _G.GothicVR_perf_event=nil
    if bridge then pcall(end_bridge,'reset_scripts') end
    manual_scale=nil;pcall(restore_scale)
    requested=false
    finish_trial('Reset scripts')
    pcall(restore_culling)
    pcall(function() runtime:restore() end)
    _G.GothicVR_graphics_profiles=nil
    _G.GothicVR_draw_graphics_profile=nil
    _G.GothicVR_record_tick_phases=nil
    _G.GothicVR_record_monitor_sample=nil
end)
return P
