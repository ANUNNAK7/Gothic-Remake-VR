from pathlib import Path

from lupa.lua54 import LuaRuntime


root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
# Execute the real entry to Tick before it requests the player/world or exits
# for the frontend, Sequencer or the death screen.
tick = src.split("cb.on_post_engine_tick(function(_,dt)", 1)[1]
vm.execute("function tick()" + tick.split("if rig.grip_display", 1)[0] + "end")
vm.execute("""
state={};cfg={enabled=true,player_view=true};pickup={bow={}}
local ready,current,reads=false,1,0
local writes={}
vr={is_runtime_ready=function()return ready end,
    get_aim_method=function()reads=reads+1;return current end,
    set_aim_method=function(value)current=value;writes[#writes+1]=value end}
tick();assert(current==1 and reads==0)
ready=true
tick();assert(current==0 and #writes==1)
for _,context in ipairs({'loading','cinema','menu_active','death_menu'}) do
    state[context]=true;for i=1,120 do tick() end;state[context]=nil
end
assert(current==0 and reads==1 and #writes==1)
pickup.bow.aim={method=0}
cfg.enabled=false;tick();assert(current==0)
pickup.bow.aim=nil;tick();assert(current==1 and #writes==2)
cfg.enabled=true;tick();assert(current==0)
current=2;cfg.player_view=false;tick();assert(current==2) -- changed externally
for _,initial in ipairs({0,2,3}) do
    current=initial;cfg.player_view=true;local n=#writes
    tick();cfg.player_view=false;tick();assert(current==initial and #writes==n)
end
""")
print("PASS: free head yaw through frontend, cutscenes, menus, disable and aim restoration")
