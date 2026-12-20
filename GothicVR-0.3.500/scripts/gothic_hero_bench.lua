-- Opt-in render pass experiment. The main rig owns all component state.
local Bench={}
local request_file='gothic_vr_hero_request.json'
local active_file='gothic_vr_hero_active.json'
local modes={geometry={'baseline','hands','sleeves','body','all','baseline'},
    survey={'baseline','hands','sleeves','body','all','pruned','baseline'},
    compare_pruned={'baseline','pruned','baseline'}}
local function valid_id(id)
    return type(id)=='string' and #id>=1 and #id<=64 and id:match('^[%w_%-]+$')~=nil
end
local function result_file(id) return 'gothic_vr_hero_result_'..id..'.json' end
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function angle(a,b) return math.abs((a-b+180)%360-180) end
local function movement(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2),math.max(angle(a.yaw,b.yaw),angle(a.pitch,b.pitch))
end
local function stats(values)
    if #values==0 then return end
    table.sort(values)
    local sum=0
    for _,v in ipairs(values) do sum=sum+v end
    return {n=#values,mean=sum/#values,p95=values[math.ceil(#values*.95)],p99=values[math.ceil(#values*.99)],max=values[#values]}
end
local function equal(a,b)
    for key,value in pairs(a) do if b[key]~=value then return false,key end end
    for key in pairs(b) do if a[key]==nil then return false,key end end
    return true
end
local function summarize(report)
    local rows=report.windows
    local a,b=rows[1],rows[#rows]
    local middle=function(w) return (w.started_clock+w.finished_clock)/2 end
    local span=middle(b)-middle(a)
    local result={method='Baseline means interpolated in time between first and last window; positive saved_ms means lower cost.',
        baseline_game_drift_ms=b.game_ms.mean-a.game_ms.mean,saved_ms={},excluded={},local_baseline_pairs={}}
    if a.gpu_pre_ms and b.gpu_pre_ms then result.baseline_pre_gpu_drift_ms=b.gpu_pre_ms.mean-a.gpu_pre_ms.mean end
    for i=2,#rows-1 do
        local w=rows[i]
        local t=span>0 and (middle(w)-middle(a))/span or (i-1)/(#rows-1)
        local function saving(left,right,measured) return left+(right-left)*t-measured end
        local change={game_mean=saving(a.game_ms.mean,b.game_ms.mean,w.game_ms.mean)}
        if a.gpu_pre_ms and b.gpu_pre_ms and w.gpu_pre_ms then
            change.gpu_pre_mean=saving(a.gpu_pre_ms.mean,b.gpu_pre_ms.mean,w.gpu_pre_ms.mean)
            change.gpu_post_mean=saving(a.gpu_post_ms.mean,b.gpu_post_ms.mean,w.gpu_post_ms.mean)
        end
        if w.comparable and a.comparable and b.comparable then
            result.saved_ms[w.mode]=change
        else
            result.excluded[w.mode]=not w.comparable and 'window moved from reference' or 'baseline moved from reference'
            -- A locally matched baseline is a separate, one-sided estimate.
            -- Bound all sampled poses using the two window centres and both excursions.
            local nearest,gap
            for _,ref in ipairs({a,b}) do
                local cm,deg=movement(w.local_origin,ref.local_origin)
                local dt=math.abs(middle(w)-middle(ref))
                if cm+w.local_max_cm+ref.local_max_cm<=50 and deg+w.local_max_deg+ref.local_max_deg<=10
                    and (not gap or dt<gap) then nearest,gap=ref,dt end
            end
            if nearest then
                local pair={baseline_index=nearest.index,seconds_apart=gap,game_mean=nearest.game_ms.mean-w.game_ms.mean}
                if nearest.gpu_pre_ms and w.gpu_pre_ms then
                    pair.gpu_pre_mean=nearest.gpu_pre_ms.mean-w.gpu_pre_ms.mean
                    pair.gpu_post_mean=nearest.gpu_post_ms.mean-w.gpu_post_ms.mean
                end
                result.local_baseline_pairs[w.mode]=pair
            end
        end
    end
    return result
end
function Bench.new(io)
    local self={}
    local report,adapter,phase,window,last_id,last_gpu,ending,stable
    local recover=true
    local poll_at,next_restore=0,0
    local function save() io.write(result_file(report.id),report) end
    local function stop(status,reason)
        if not report then return end
        ending={status=status,reason=reason};next_restore=0
    end
    local function restore(now)
        if now<next_restore then return end
        next_restore=now+1
        local ok,accepted,why=true,true
        if report.touched then
            adapter=adapter or io.adapter()
            if adapter then ok,accepted,why=pcall(adapter.restore) else accepted=false;why='adapter unavailable' end
        end
        if not ok or accepted~=true then
            report.status='restoring';report.restore_error=tostring(why or accepted);save();return
        end
        report.status=ending.status;report.reason=ending.reason;report.restore_error=nil
        report.restored=true;report.finished_unix=io.wall()
        save()
        io.write(active_file,{})
        last_id=report.id;report=nil;adapter=nil;window=nil;ending=nil
    end
    local function start_phase()
        local mode=report.sequence[phase]
        if not mode then report.comparison=summarize(report);stop('complete');return end
        report.status='running';report.phase=phase;report.mode=mode;report.touched=true
        save() -- Persist intent before touching the rig.
        local called,ok,why=pcall(adapter.apply,mode)
        if not called or ok~=true then
            local reason=tostring((called and why or ok) or ('cannot apply '..mode))
            if report.test=='survey' and mode=='pruned' then
                local restored,err=adapter.restore()
                assert(restored==true,err or 'failed to restore optional mask')
                report.skipped_pruned=reason
                report.sequence=modes.geometry
                return start_phase()
            end
            error(reason)
        end
        window={warm=0,seconds=0,dt={},gpu={},over=0,check=0,gpu_due=1,max_cm=0,max_angle=0,local_cm=0,local_deg=0}
    end
    local function check_scene()
        local p=assert(io.scene(adapter),'scene unavailable')
        local reference=report.scene
        assert(p.level==reference.level and p.source==reference.source,'scene changed')
        local cm,degrees=movement(reference,p)
        window.max_cm=math.max(window.max_cm,cm);window.max_angle=math.max(window.max_angle,degrees)
        window.local_origin=window.local_origin or p
        local local_cm,local_deg=movement(window.local_origin,p)
        window.local_cm=math.max(window.local_cm,local_cm);window.local_deg=math.max(window.local_deg,local_deg)
        if report.test=='survey' then assert(cm<=250,'left survey area')
        else assert(cm<=50 and degrees<=10,'position or view changed') end
        local ok,why=adapter.valid(report.mode)
        assert(ok==true,why or ('rig changed in '..report.mode))
        return p
    end
    local function check_settings()
        local actual=assert(io.settings(),'render settings unavailable')
        local same,key=equal(report.settings,actual)
        assert(same,'render setting changed: '..tostring(key))
        return actual
    end
    local function measure(dt,now)
        if adapter~=io.adapter() then error('rig adapter changed') end
        assert(adapter.context()=='hmd_gameplay','gameplay interrupted')
        assert(now-report.started_clock<140,'measurement timed out')
        if not finite(dt) or dt<=0 then return end
        window.check=window.check-dt
        if window.check<=0 then check_scene();window.check=.5 end
        local target=report.timing
        if window.warm<target.warmup_s then
            window.warm=window.warm+dt
            if window.warm>=target.warmup_s then
                window.first=check_scene();window.settings=check_settings();window.started=io.wall();window.started_clock=now
            end
            return
        end
        window.seconds=window.seconds+dt
        window.dt[#window.dt+1]=dt*1000
        if dt>1/60 then window.over=window.over+1 end
        if window.seconds>=window.gpu_due then
            window.gpu_due=window.seconds+1
            local g=io.read('gothic_vr_metrics.json')
            local wall=io.wall()
            if type(g)=='table' and g.gothic_scene==true and finite(g.timestamp) and finite(wall)
                and window.started and g.timestamp>window.started and wall>=g.timestamp and wall-g.timestamp<=2
                and g.timestamp~=last_gpu and finite(g.scene_pre_gpu_ms) and finite(g.scene_post_gpu_ms)
                and g.scene_pre_gpu_ms>=0 and g.scene_post_gpu_ms>=0 and g.scene_pre_gpu_ms+g.scene_post_gpu_ms>0 then
                last_gpu=g.timestamp
                if finite(g.hmd_hz) then
                    report.hmd_hz=report.hmd_hz or g.hmd_hz
                    assert(math.abs(g.hmd_hz-report.hmd_hz)<1,'headset refresh rate changed')
                end
                window.gpu[#window.gpu+1]={timestamp=g.timestamp,pre_ms=g.scene_pre_gpu_ms,post_ms=g.scene_post_gpu_ms,
                    client_interval_ms=g.client_interval_ms,hmd_hz=g.hmd_hz,presents=g.presents}
            end
        end
        if window.seconds<target.window_s then return end
        local final_scene=check_scene()
        check_settings()
        local pre,post={},{}
        for i,g in ipairs(window.gpu) do pre[i]=g.pre_ms;post[i]=g.post_ms end
        local data={mode=report.mode,index=phase,started_unix=window.started,finished_unix=io.wall(),
            started_clock=window.started_clock,finished_clock=now,elapsed_clock_s=now-window.started_clock,
            scene=window.first,scene_end=final_scene,context='hmd_gameplay',settings=window.settings,
            max_cm=window.max_cm,max_angle_deg=window.max_angle,game_seconds=window.seconds,warmup_seconds=window.warm,
            fps=#window.dt/window.seconds,game_ms=stats(window.dt),frames_over_60hz_budget=window.over,
            gpu_samples=window.gpu,gpu_pre_ms=stats(pre),gpu_post_ms=stats(post)}
        data.local_origin=window.local_origin;data.local_max_cm=window.local_cm;data.local_max_deg=window.local_deg
        data.comparable=window.max_cm<=50 and window.max_angle<=10
        if adapter.details then
            local ok,details=pcall(adapter.details,report.mode)
            if ok then data.mask_details=details else data.mask_details_error=tostring(details) end
        end
        report.windows[#report.windows+1]=data
        phase=phase+1;start_phase()
    end
    function self.tick(dt)
        local now=io.clock()
        if recover then
            local previous=io.read(active_file)
            if type(previous)=='table' and valid_id(previous.id) then
                report=io.read(result_file(previous.id))
                if type(report)~='table' or report.id~=previous.id then
                    report={id=previous.id,touched=true,windows={}}
                end
                if report.restored then last_id=report.id;report=nil;io.write(active_file,{})
                else stop('aborted','script restarted during request') end
            end
            recover=false
        end
        if ending then restore(now);return end
        if now>=poll_at then
            poll_at=now+1
            local req=io.read(request_file)
            if type(req)=='table' and valid_id(req.id) then
                if report and req.id==report.id and req.cancel==true then stop('aborted','cancelled')
                elseif not report and req.id~=last_id and not req.cancel and modes[req.test] then
                    last_id=req.id
                    if not io.read(result_file(req.id)) then
                        local candidate={id=req.id,test=req.test,status='waiting',received_unix=io.wall(),windows={},
                            source='UEVR post-engine-tick dt; SteamVR monitor samples of pre/post-submit GPU time for Gothic',
                            scope='Hero copies only. Shadow policy, physical queries and gameplay stay active. Window deltas include coupled engine/GPU costs.'}
                        io.write(active_file,{id=req.id});io.write(result_file(req.id),candidate)
                        report=candidate;stable=nil
                    end
                end
            end
        end
        if not report then return end
        local ok,err=pcall(function()
            if ending then return end
            if report.status=='waiting' then
                adapter=io.adapter()
                if not adapter or adapter.context()~='hmd_gameplay' then stable=nil;return end
                local survey=report.test=='survey'
                local point
                if survey then
                    if stable and now<stable.next then return end
                    point=io.scene(adapter)
                    if not point or point.source~='tracked_hmd' then stable=nil;return end
                    local cm,deg=0,0
                    if stable then cm,deg=movement(stable.origin,point) end
                    if not stable or stable.origin.level~=point.level or cm>10 or deg>5 or now-stable.last>.7 then
                        stable={origin=point,since=now}
                    end
                    stable.last=now;stable.next=now+.25
                    if now-stable.since<2.5 then return end
                end
                if report.test=='compare_pruned' then assert(adapter.can_prune and adapter.can_prune(),'section pruning unavailable') end
                report.sequence=modes[report.test]
                if survey then
                    local ok,available=pcall(function() return adapter.can_prune and adapter.can_prune() end)
                    if not ok or not available then
                        report.sequence=modes.geometry;report.skipped_pruned=ok and 'section pilot unavailable' or tostring(available)
                    end
                end
                report.timing={warmup_s=survey and 1.5 or 2,window_s=survey and 6 or 8,
                    window_clock='sum of post-engine-tick dt; first complete interval after warmup',
                    elapsed_clock='os.clock seconds on this Windows Lua runtime',pose_sample_s=.5,gpu_poll_s=1,
                    fps_source='sample count / accumulated game seconds',percentiles='nearest rank over recorded intervals',
                    gpu_source='unique fresh monitor timestamps for Gothic; pre/post-submit samples, not every displayed frame',
                    stable_wait_s=survey and 2.5 or 0,reference_cm=50,reference_deg=10,
                    settle_pose_sample_s=survey and .25 or nil,settle_cm=survey and 10 or nil,
                    settle_deg=survey and 5 or nil,exit_cm=survey and 250 or nil}
                report.scene=point or assert(io.scene(adapter),'scene unavailable')
                report.settings=assert(io.settings(),'render settings unavailable')
                report.started_clock=now;report.started_unix=io.wall();phase=1;last_gpu=nil;start_phase();return
            end
            measure(dt,now)
        end)
        if not ok then stop('aborted',tostring(err)) end
        if ending then restore(now) end
    end
    function self.reset()
        if report then stop('aborted','Reset scripts');restore(io.clock()) end
    end
    return self
end
if not uevr then return Bench end
local native=uevr.api
local system_library
local settings_names={
    'r.ScreenPercentage','r.SecondaryScreenPercentage.GameViewport','r.DynamicRes.OperationMode',
    'r.AntiAliasingMethod','r.NGX.DLSS.Enable','r.NGX.DLSS.Quality',
    'r.ShadowQuality','r.Shadow.Virtual.Enable','r.Shadow.MaxResolution','r.Shadow.MaxCSMResolution',
    'r.Shadow.Virtual.ResolutionLodBiasDirectional','r.Shadow.Virtual.ResolutionLodBiasLocal',
    'r.Lumen.ScreenProbeGather.DownsampleFactor','r.Lumen.Reflections.DownsampleFactor',
    'r.VolumetricFog','r.VolumetricFog.GridPixelSize','r.VolumetricFog.GridSizeZ','r.HZBOcclusion',
    'r.InstanceCulling.OcclusionCull','r.AllowOcclusionQueries','r.Streaming.PoolSize',
    'r.Streaming.UseFixedPoolSize','r.Streaming.FramesForFullUpdate','r.MotionBlurQuality',
    'r.DepthOfFieldQuality','r.LensFlareQuality','r.SceneColorFringeQuality'}
local function scene(adapter)
    local pawn=native:get_local_pawn(0)
    if not pawn or not UEVR_UObjectHook.exists(pawn) then return end
    local level=pawn:get_outer()
    if not level or not UEVR_UObjectHook.exists(level) then return end
    local v=adapter.view and adapter.view()
    if v then
        v={x=v.x,y=v.y,z=v.z,yaw=v.yaw,pitch=v.pitch,source='tracked_hmd'}
    else
        local pc=native:get_player_controller(0)
        if not pc or not UEVR_UObjectHook.exists(pc) then return end
        local p,r=pawn:K2_GetActorLocation(),pc:GetControlRotation()
        v={x=p.X,y=p.Y,z=p.Z,yaw=r.Yaw,pitch=r.Pitch,source='pawn_controller'}
    end
    for _,key in ipairs({'x','y','z','yaw','pitch'}) do assert(finite(v[key]),'invalid scene coordinate') end
    v.level=level:get_full_name()
    return v
end
local function settings()
    local cm=native:get_console_manager()
    system_library=system_library or native:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local out={}
    for _,name in ipairs(settings_names) do
        local found=cm:find_variable(name)
        local value=found and system_library:GetConsoleVariableFloatValue(name)
        out[name]=finite(value) and value or 'unavailable'
    end
    for _,key in ipairs({'VR_RenderingMethod','VR_DisableHZBOcclusion','VR_DisableInstanceCulling'}) do
        local value=uevr.params.vr:get_mod_value(key)
        out[key]=value and value~='' and value or 'unavailable'
    end
    return out
end
local runner=Bench.new({
    clock=os.clock,wall=os.time,
    read=function(path) local ok,v=pcall(json.load_file,path);if ok then return v end end,
    write=function(path,v) assert(json.dump_file(path,v,0)~=false,'could not write '..path) end,
    adapter=function() return _G.GothicVR_hero_bench_adapter end,scene=scene,settings=settings})
uevr.sdk.callbacks.on_post_engine_tick(function(_,dt) runner.tick(dt) end)
uevr.sdk.callbacks.on_script_reset(runner.reset)
return Bench
