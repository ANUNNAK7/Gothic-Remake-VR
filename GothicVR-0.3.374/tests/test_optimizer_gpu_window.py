from pathlib import Path
from os.path import relpath

from lupa import LuaRuntime


def test_optimizer_gpu_window():
    lua = LuaRuntime()
    lua.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
    lua.execute("package.path=test_scripts..';'..package.path")
    lua.execute("""
        now=100
        os.time=function() return now end
        level={get_full_name=function() return 'MainMap' end}
        pawn={get_outer=function() return level end,
              K2_GetActorLocation=function() return {X=1,Y=2,Z=3} end}
        pc={GetControlRotation=function() return {Yaw=0,Pitch=0} end}
        UEVR_UObjectHook={exists=function(o) return o~=nil end}
        uevr={api={get_player_controller=function() return pc end,
                   get_local_pawn=function() return pawn end,
                   get_console_manager=function() return {find_variable=function() end} end},
              sdk={callbacks={on_post_engine_tick=function(f) tick=f end,
                              on_script_reset=function(f) reset=f end,
                              on_draw_ui=function() end}}}
        disk={}
        metric_reads=0
        json={load_file=function(name)
                  if name=='gothic_vr_metrics.json' then metric_reads=metric_reads+1 end
              end,
              dump_file=function(name,value) disk[name]=value; return true end}
        context='hmd_gameplay'
        GothicVR_performance_context=function() return context end
        GothicVR_optimizer_vr_enabled=function() return true end
        function push(stamp,pre,post,gothic,hz)
            GothicVR_record_monitor_sample({timestamp=stamp,scene_pre_gpu_ms=pre,
                scene_post_gpu_ms=post,gothic_scene=gothic,hmd_hz=hz,compositor=200})
        end
        function step(n)
            for i=1,n do tick(nil,1); now=now+1 end
        end
        function last() return disk['gothic_vr_optimizer_sample.json'].samples.baseline end
    """)
    source = Path(__file__).resolve().parents[1] / "scripts/gothic_vr_performance.lua"
    lua.execute(source.read_text(encoding="utf-8"))
    lua.execute("""
        step(2) -- warmup
        push(101,999,999,true,90)
        step(1) -- window starts at wall second 102
        push(101,999,999,true,90); push(102,999,999,true,90)
        push(103,4,0,true,120); push(103,999,999,true,90)
        step(3)
        push(107,999,999,true,90); push(106,999,999,false,90)
        push(106,0,0,true,90); push(106,0/0,999,true,90); push(106,2,nil,true,90)
        context='hmd_inactive'; push(106,999,999,true,90); context='hmd_gameplay'
        step(2)
        push(104,999,999,true,90) -- older than two seconds
        push(107,8,2,true,120)
        step(4)
        local r=last()
        assert(r.steamvr_mean.count==2 and r.steamvr_mean.pre_ms==6 and r.steamvr_mean.post_ms==1)
        assert(r.steamvr_mean.first_timestamp==103 and r.steamvr_mean.last_timestamp==107)
        assert(r.steamvr_mean.hmd_hz_min==120 and r.steamvr_mean.hmd_hz_max==120)
        assert(r.frame_ms==1000 and r.frames==10)
        push(111,999,999,true,90); step(10)
        assert(last().steamvr_mean==nil)
        step(2); push(now,30,1,true,120)
        context='hmd_inactive'; step(15)
        assert(last().scene.context=='hmd_inactive' and last().steamvr_mean==nil)
        context='hmd_gameplay'; step(16)
        assert(last().scene.context=='hmd_gameplay' and last().steamvr_mean==nil)
        assert(metric_reads==0)
        reset(); assert(GothicVR_record_monitor_sample==nil)
    """)


if __name__ == "__main__":
    test_optimizer_gpu_window()
    print("PASS: SteamVR GPU samples are scoped to gameplay windows")
