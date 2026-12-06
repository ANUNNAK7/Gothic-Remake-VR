from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf8')
lua=LuaRuntime();lua.execute(s)
lua.execute("""wheel={perf={enabled=false}};pickup={climb_enabled=true};cfg={hx=45,right_hand=true,enabled=true};direct_trial={enabled=true,ordinary=true,series=true}
json={dump_file=function(_,d) saved=d;writes=(writes or 0)+1 end, load_file=function()return saved end}""")
lua.execute(s[s.index('pickup.settings_file='):s.index('cb.on_script_reset(function()')])
lua.execute("""pickup.player_settings(true);pickup.player_settings(true);assert(writes==1)
cfg.hx=0;cfg.enabled=false;cfg.right_hand=false;pickup.climb_enabled=false;direct_trial={}
pickup.player_settings(false);assert(cfg.hx==45 and cfg.enabled and cfg.right_hand and pickup.climb_enabled and direct_trial.armed==false)
saved.hx='bad';cfg.hx=10;pickup.player_settings(false);assert(cfg.hx==10)""")
