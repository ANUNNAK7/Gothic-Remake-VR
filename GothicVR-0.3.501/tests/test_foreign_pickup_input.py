"""Replay the world A button as native focus and CommonUI change context."""
from pathlib import Path

from lupa.lua54 import LuaRuntime


root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text("utf-8")
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core = lua.execute(src)
# Run the shipping packet router through the first physical-A decision.
begin = src.index("if cb.on_xinput_get_state then")
end = src.index("            Core.pipe_button(g,state,", begin)
lua.execute("cb={on_xinput_get_state=function(f) poll=f end}")
lua.execute(src[begin:end] + " end end) end")
begin = src.index("        state.world_use_focus=nil;state.world_pickup_needs_hand=nil")
end = src.index("        pickup.pipe_target(", begin)
lua.execute("function authorize(world_use_pending) " + src[begin:end] + " end")
lua.execute("""
cfg={enabled=true}; state={hmd_active=true}; menu_pointer={}; wheel={}; dialogue_input={}
local red, white, nextWhite, focus={red=true},{},{},nil
pawn={}; local calls=0
live=function(actor) return actor~=nil end
pickup={runtime_pawn=pawn,runtime={
    VRWorldUseFocus=function() return focus end,
    VRItemRequiresHand=function(_,p,item) return item and item.red or false end,
    QueueVRWorldUse=function(_,p,item)
        assert(item==focus and not item.red);calls=calls+1;return true
    end
}}
local function pollA(down)
    local g={wButtons=16+512+(down and 4096 or 0)}
    poll(nil,0,{Gamepad=g})
    return g.wButtons
end
local function tick(nextFocus)
    focus=nextFocus
    local expected=state.world_use_pending
    state.world_use_pending=nil
    authorize(expected)
end
assert(pollA(true)==528);tick(white);assert(calls==0) -- no sample at startup
pollA(false)
for _,flags in ipairs({{}, {ui_blocked=true}, {interacting=true,native_hands='pickup'}}) do
    for k,v in pairs(flags) do state[k]=v end
    tick(red);assert(pollA(true)==528);tick(red)
    tick(white);assert(pollA(true)==528);tick(white)
    assert(calls==0);pollA(false)
    for k in pairs(flags) do state[k]=nil end
end
tick(white);assert(pollA(true)==528);tick(red);assert(calls==0);pollA(false)
tick(white);pollA(true);tick(nextWhite);assert(calls==0);pollA(false)
tick(white);pollA(true);white.red=true;tick(white);assert(calls==0);pollA(false);white.red=nil
tick(white);pollA(true);menu_pointer.blocking=true;tick(white);assert(calls==0)
assert(pollA(true)==528);pollA(false);assert(pollA(true)==4624);pollA(false)
menu_pointer.blocking=false
tick(white);pollA(true);tick(white);assert(calls==1 and state.trace_interact)
pollA(true);tick(white);assert(calls==1);pollA(false)
tick(red)
for _,field in ipairs({'furniture_pawn','station_session','loading','menu_active'}) do
    state[field]=true;assert(pollA(true)==4624);pollA(false);state[field]=nil
end
wheel.open=true;assert(pollA(true)==4624);pollA(false);wheel.open=false
dialogue_input.active=true;assert(pollA(true)==4624);pollA(false);dialogue_input.active=false
cfg.enabled=false;assert(pollA(true)==4624);pollA(false)
""")
assert src.index("pcall(pickup.gaze.update") < begin
assert "local world_use_pending=state.world_use_pending\n    state.world_use_pending=nil" in src
print("PASS: physical A, item ownership or focus changed before dispatch, montage, held press, public items and UI")
