from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_hero_bench.lua').read_text(encoding='utf-8')
vm=LuaRuntime()
vm.globals().Bench=vm.execute(source)
vm.execute("""
function clone(x)
    if type(x)~='table' then return x end
    local r={};for k,v in pairs(x) do r[k]=clone(v) end;return r
end
clock=0;disk={};history={};mode='normal_pruned';context='menu';pruning=true;shader=3;x=0
adapter={context=function()return context end,can_prune=function()return pruning end,
    apply=function(m) mode=m;history[#history+1]=m;return true end,
    valid=function(m) return mode==m and not broken,'rig component changed' end,
    restore=function() if retry then return false,'busy' end;mode='normal_pruned';return true end}
io={clock=function()return clock end,wall=function()return math.floor(clock) end,
    adapter=function()return adapter end,
    scene=function()return {level='MainMap',source='test_hmd',x=x,y=0,z=170,pitch=0,yaw=0} end,
    settings=function()return {graphics=shader} end,
    read=function(f)
        if f=='gothic_vr_metrics.json' then
            return {gothic_scene=true,timestamp=math.floor(clock)-(stale and 30 or 0),scene_pre_gpu_ms=19,
                scene_post_gpu_ms=.3,hmd_hz=hz or 120}
        end
        return clone(disk[f])
    end,
    write=function(f,v) disk[f]=clone(v) end}
runner=Bench.new(io)
function req(id,t,cancel)disk['gothic_vr_hero_request.json']={id=id,test=t or 'geometry',cancel=cancel}end
function row(id)return disk['gothic_vr_hero_result_'..id..'.json']end
function run(n)for i=1,n do clock=clock+.02;runner.tick(.02) end end
req('one');run(230);assert(row('one').status=='waiting' and #history==0)
context='hmd_gameplay';run(3400)
local a=row('one');assert(a.status=='complete' and a.restored and #a.windows==6)
assert(table.concat(history,',')=='baseline,hands,sleeves,body,all,baseline')
assert(a.comparison.saved_ms.hands.gpu_pre_mean==0 and a.comparison.baseline_pre_gpu_drift_ms==0)
local previous=0;local stamps={}
for _,w in ipairs(a.windows) do
    assert(w.started_unix>=previous+1 and w.game_seconds>=8 and w.warmup_seconds>=2)
    assert(w.game_ms.p95==20 and w.game_ms.p99==20 and math.abs(w.fps-50)<.0001)
    assert(w.frames_over_60hz_budget==w.game_ms.n and w.gpu_pre_ms.n>=6 and w.gpu_pre_ms.mean==19)
    for _,g in ipairs(w.gpu_samples) do assert(not stamps[g.timestamp]);stamps[g.timestamp]=true end
    previous=w.finished_unix
end
assert(mode=='normal_pruned')
runner=Bench.new(io);run(60);assert(#history==6)
req('two','compare_pruned');stale=true;run(1700);a=row('two')
assert(a.status=='complete' and a.windows[2].mode=='pruned' and #a.windows==3)
assert(a.windows[2].gpu_pre_ms==nil and #a.windows[2].gpu_samples==0)
assert(a.comparison.saved_ms.pruned.gpu_pre_mean==nil)
req('three');run(650);context='loading';retry=true;run(2)
assert(row('three').status=='restoring' and mode=='hands')
retry=false;run(60);assert(row('three').status=='aborted' and mode=='normal_pruned')
context='hmd_gameplay';req('four');run(650);runner=Bench.new(io);run(100)
assert(row('four').status=='aborted' and mode=='normal_pruned')
req('five');run(160);broken=true;run(55);assert(row('five').status=='aborted');broken=false
req('six');run(160);shader=4;run(440);assert(row('six').status=='aborted')
req('seven');run(100);x=100;run(30);assert(row('seven').status=='aborted')
req('eight');run(140);req('eight','geometry',true);run(75);assert(row('eight').status=='aborted')
req('nine','compare_pruned');pruning=false;run(80);assert(row('nine').status=='aborted')
req('ten');run(110);runner.reset();assert(row('ten').status=='aborted' and mode=='normal_pruned')
req('one');run(120);assert(row('one').status=='complete' and mode=='normal_pruned')
-- Survey waits for a continuous settled HMD, then tolerates moderate drift without
-- mixing a changed view into the conservative savings estimates.
local yaw=0
io.scene=function()return {level='MainMap',source='tracked_hmd',x=x,y=0,z=170,pitch=0,yaw=yaw}end
local detail_calls=0
adapter.details=function() detail_calls=detail_calls+1;return {active=mode} end
local function phase_is(id,index)
    for i=1,750 do
        local r=row(id)
        if r and r.phase==index and r.status=='running' then return end
        run(1)
    end
    error('failed to reach '..tostring(index))
end
pruning=true;context='menu';req('survey1','survey');run(200)
assert(row('survey1').status=='waiting')
context='hmd_gameplay';run(85);yaw=7;run(85)
assert(row('survey1').status=='waiting')
phase_is('survey1',2);yaw=24;run(90);yaw=7
run(2400)
a=row('survey1');assert(a.status=='complete' and #a.windows==7 and a.windows[6].mode=='pruned')
assert(a.windows[2].comparable==false and a.windows[2].max_angle_deg==17)
assert(not a.comparison.saved_ms.hands and a.comparison.saved_ms.sleeves and not a.comparison.local_baseline_pairs.hands)
assert(a.windows[6].mask_details.active=='pruned' and detail_calls==7)
assert(a.timing.window_s==6 and a.windows[7].game_seconds<6.1 and a.windows[1].warmup_seconds<1.55)
pruning=false;req('survey2','survey');phase_is('survey2',2);yaw=24
run(2250);a=row('survey2')
assert(a.status=='complete' and #a.windows==6 and a.skipped_pruned and a.windows[6].mode=='baseline')
assert(not a.windows[6].comparable and not a.comparison.saved_ms.body)
assert(a.comparison.local_baseline_pairs.body.baseline_index==6)
req('survey3','survey');phase_is('survey3',1);x=x+260;run(40)
assert(row('survey3').status=='aborted' and mode=='normal_pruned')
req('survey4','survey');phase_is('survey4',1);context='menu';run(5)
assert(row('survey4').status=='aborted' and mode=='normal_pruned')
context='hmd_gameplay';pruning=true
local apply=adapter.apply
adapter.apply=function(m) if m=='pruned' then mode='partial';return false,'pilot unavailable' end;return apply(m)end
req('survey5','survey');run(2700);a=row('survey5')
assert(a.status=='complete' and a.skipped_pruned=='pilot unavailable' and #a.windows==6 and a.windows[6].mode=='baseline')
assert(mode=='normal_pruned')
""")
print('PASS: geometry, A/B/A and settled survey, optional mask, drift filtering, matched local baselines, cancellation and restoration')
