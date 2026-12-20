"""Exercise the existing tracked-pose submission and the optional two-hand feedback."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

build = Path(__file__).resolve().parents[1]
src = (build/'scripts/gothic_vr.lua').read_text('utf8')
vm=LuaRuntime()
vm.globals().Core=vm.execute(src)
vm.execute(src[src.index('function pickup.forearm_guard('):src.index('function pickup.segment_collider(')].replace('function pickup.forearm_guard(', 'pickup={}\nfunction pickup.forearm_guard(', 1))
vm.execute("""
cfg={enabled=true};state={ticks=18};dialogue_input={};wheel={}
function live(v)return v~=nil end
function engine_vec(x,y,z)return {x=x,y=y,z=z} end
local function hand()
    return {box_active=true,box_tick=18,box_wrist={x=2,y=3,z=4},box_center={x=7,y=3,z=4},box_hand={}}
end
local hero={}
pickup.l=hand();pickup.r=hand()
pickup.runtime_pawn=hero
local signal=0
local submissions=0
pickup.runtime={SubmitVRForearmGuard=function(_, ...)
    submissions=submissions+1
    assert(select('#',...)==15)
    local args={...}
    if not state.menu_active then assert(args[7] and args[13]==pickup.l.box_hand) end
    return signal
end}
for _,mode in ipairs({'openvr','openxr'})do
    local left,right=mode..'/l',mode..'/r'
    local pulses={}
    vr={get_left_joystick_source=function()return left end,get_right_joystick_source=function()return right end,
        trigger_haptic_vibration=function(wait,secs,hz,amount,which)
            assert(wait==0 and secs>0 and secs<=.04 and hz>0 and amount>.01 and amount<.3)
            pulses[#pulses+1]=which
        end}
    signal=nil;pickup.forearm_guard(hero)
    signal=0;for i=1,200 do pickup.forearm_guard(hero) end
    assert(#pulses==0)
    signal=1;pickup.forearm_guard(hero);assert(#pulses==1 and pulses[1]==left)
    signal=2;pickup.forearm_guard(hero);assert(#pulses==2 and pulses[2]==right)
    signal=3;pickup.forearm_guard(hero);assert(#pulses==4 and pulses[3]==left and pulses[4]==right)
    pickup.r.box_active=false;pickup.forearm_guard(hero);assert(#pulses==5 and pulses[5]==left)
    pickup.r.box_active=true
    state.menu_active=true;pickup.forearm_guard(hero);assert(#pulses==5)
    state.menu_active=false;vr.trigger_haptic_vibration=nil;pickup.forearm_guard(hero);assert(#pulses==5)
end
assert(submissions==414)
""")
print('PASS: 414 existing hand submissions, optional L/R pulses, old return, menu, tracking loss, no haptics')
