from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
cfg={enabled=false};wheel={};pickup={};enabled=0;ticks=0;state={};dialogue_input={}
live=function(v)return type(v)=='table'end
bridge={GetVRBridgeVersion=function()return 285 end,EnableVRBowls=function()enabled=enabled+1 end,TickVRFinishingHits=function()error('external native tick is forbidden')end}
pickup.finishing_bridge=bridge
player={};pickup.runtime_pawn=player
pickup.runtime={SubmitHeartbeat=function(_,p,active,w)assert(p==player);ticks=ticks+1;last_active=active;in_wheel=w end}
uevr={api={get_local_pawn=function()return player end}}
''')
l.execute(s[s.index('function pickup.finishing_tick('):s.index('cb.on_post_engine_tick(function(_,dt)')])
l.execute('''
pickup.finishing_tick(.016);assert(enabled==0 and ticks==1)
cfg.enabled=true;pickup.finishing_tick(.016)
assert(enabled==1 and wheel.bowls_enabled) -- no inventory or wheel needs opening first
for i=1,20 do pickup.finishing_tick(.016)end
assert(enabled==1 and ticks==22)
state.menu_active=true;pickup.finishing_tick(.016);assert(not last_active)
state.menu_active=false;dialogue_input.active=true;pickup.finishing_tick(.016);assert(not last_active)
dialogue_input.active=false;pickup.finishing_tick(.016);assert(last_active)
wheel.open=true;pickup.finishing_tick(.016);assert(last_active and in_wheel)
state.menu_active=true;pickup.finishing_tick(.016);assert(not last_active)
state.menu_active=false;wheel.open=false;pickup.finishing_tick(.016);assert(last_active and not in_wheel)
pickup.runtime_version_checked=nil;bridge.GetVRBridgeVersion=function()return 272 end
pickup.finishing_tick(.016);assert(not last_active and not pickup.runtime_version_checked)
''')
print('PASS: bowl quick slots enabled once on VR startup without opening the wheel')
