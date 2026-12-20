"""Replay Quest packets through the actual callback, menu router and movement tick."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
source = (scripts / 'gothic_vr.lua').read_text('utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.globals().Core.actions = lua.execute((scripts/'gothic_action_controls.lua').read_text('utf-8'))
lua.execute("uevr={params={vr={}}};json={dump_file=function() end}")
lua.globals().menu_pointer = lua.execute((scripts/'gothic_menu_pointer.lua').read_text('utf-8'))
lua.execute("""
cb={on_xinput_get_state=function(f) poll=f end}
cfg={enabled=true,vr_walk=true,smooth_turn=true,control_scheme=2}
state={hmd_active=true,crossbow_input={},ticks=1}
dialogue_input={};wheel={};walk_input={active=true,yaw=0};smooth_turn={}
rig={}
pickup={l={},r={},bow={}}
attack_trial={};trial_packet=function() end
now=0;Core.profile_clock=function() return now end
function engine_vec(x,y,z) return {x=x,y=y,z=z} end
function live(obj) return obj~=nil end
hero={}
events={}
pickup.runtime_pawn=hero
trained=true;queries=0
pickup.runtime={
    VRCanRoll=function() queries=queries+1;return trained end,
    QueueVRRoll=function(_,axis) table.insert(events,{axis=axis,roll=true}) end,
    QueueVRSprint=function(_,on) table.insert(events,{sprint=on}) end
}
function packet(t,b,x,y)
    now=t
    local g={wButtons=b or 0,sThumbLX=x or 0,sThumbLY=y or 0,sThumbRX=0,sThumbRY=0,
             bLeftTrigger=0,bRightTrigger=0}
    local p={Gamepad=g,dwPacketNumber=10}
    poll(nil,0,p)
    pad=g
    return g.wButtons,p.dwPacketNumber
end
function step(t,b,x,y)
    state.ticks=state.ticks+1
    local buttons=packet(t,b,x,y)
    if state.motion then watch();pickup.motion_tick(hero,0) end
    return buttons
end
""")
for start,end in [('if cb.on_xinput_get_state then','local function sample_game_keys('),
                  ('function pickup.motion_tick(','function pickup.magic_item(')]:
    i=source.index(start)
    lua.execute(source[i:source.index(end,i)])
i=source.index('local motion=state.motion')
lua.execute('function watch()\n'+source[i:source.index('        state.combat_window=pickup.runtime.CombatVoiceWindow',i)]+'\nend')
lua.execute("""
local X,B,Y=8192,16384,32768
local w={}
local function tilt(x,y)
    local g={sThumbLX=x,sThumbLY=y}
    Core.actions.steer(g,w)
    return math.sqrt(g.sThumbLX^2+g.sThumbLY^2)/32767
end
assert(tilt(3000,3000)==0 and tilt(5000,0)>0 and tilt(20000,0)<.7)
assert(tilt(21000,0)>.7 and tilt(18500,0)>.7 and tilt(17500,0)<.7)
assert(math.abs(tilt(32767,32767)-1)<.0001)
walk_input.cos=0;walk_input.sin=1
step(-.1,0,0,32767)
assert(pad.sThumbLX==32767 and pad.sThumbLY==0)
step(-.08,0,-32768,0)
assert(pad.sThumbLX==0 and pad.sThumbLY==32767)
state.vr_rolling=true;step(-.06,0,0,32767)
assert(pad.sThumbLX==0 and pad.sThumbLY==0)
state.vr_rolling=false;walk_input.cos=1;walk_input.sin=0
assert(Core.walk_axes(5000,0,0).amount==0)
local L,R=256,512
local count=0
pickup.runtime.QueueVRWeaponCommand=function(_,command)
    assert(command==4)
    count=count+1
end
assert(step(0,X,0,24000)==0 and state.weapon_toggle==4)
assert(packet(.001,X)==0 and count==0)
pickup.vertical_tick(hero)
step(.005,X);pickup.vertical_tick(hero);assert(count==1)
step(.01);step(.14,X,0,24000);step(.3);pickup.vertical_tick(hero)
assert(count==2 and #events==0 and queries==0 and not menu_pointer.requested)
assert(step(.31,128)==0 and not state.weapon_toggle)
step(.32);step(.33,128+L+R);assert(state.grip_l and state.grip_r and not state.weapon_toggle)
step(.34)
local paper={};pickup.l.colony_map=paper
step(.35,128);assert(paper.pen_toggle and not state.weapon_toggle)
step(.36);step(.37,X);assert(not state.weapon_toggle)
pickup.l.colony_map=nil;step(.38,X);assert(not state.weapon_toggle)
step(.39)
for _,field in ipairs({'cinema','ui_blocked','native_hands','climbing','swim_pose','vr_rolling','loading','interacting'})do
    state[field]=true;step(.4,X);state[field]=false;step(.41,X)
    assert(not state.weapon_toggle and not menu_pointer.requested,field)
    step(.42)
end
step(.43,X+B);assert(not state.weapon_toggle);state.wheel_toggle=nil;step(.44)
step(.45,X+Y);assert(not state.weapon_toggle);state.wheel_toggle=nil;step(.46)
wheel.open=true;step(.47,X);wheel.open=false;step(.48,X);assert(not state.weapon_toggle)
step(.49)
assert(step(.50,X)==0 and state.weapon_toggle==4)
menu_pointer.blocking=true;pickup.vertical_tick(hero);menu_pointer.blocking=false
assert(not state.weapon_toggle and count==2)
step(.51)
for _,hz in ipairs({30,60,72,90,120}) do
    for _,pair in ipairs({{0,24000},{0,-24000},{24000,0},{-24000,0},{19000,19000}}) do
        local x,y=pair[1],pair[2]
        local t=now+.01
        walk_input.yaw=0
        assert(step(t,L,x,y)==0 and state.grip_l and state.control_grip_l)
        for i=1,hz//2 do step(t+i/hz,L,x,y) end
        assert(#events==0 and state.grip_l)
        step(t+.51);step(t+.52,L,0,24000);step(t+.56)
        walk_input.yaw=90
        local q=queries
        packet(t+.73,L+R,x,y);packet(t+.731,L+R,x,y)
        assert(queries==q and #events==0) -- input callback cannot call the game
        walk_input.yaw=-60
        step(t+.74,L+R,x,y)
        assert(#events==1 and events[1].roll and queries==q+1)
        local a=events[1].axis
        local n=math.sqrt(x*x+y*y)
        assert(math.abs(a.x+x/n)<.00001 and math.abs(a.y-y/n)<.00001)
        assert(not state.grip_l and state.control_grip_l and state.mute_grip_l and state.grip_r)
        step(t+.75,L+R,x,y)
        assert(not state.grip_l and state.grip_r and state.control_grip_l)
        pickup.runtime.VRRolling=true;step(t+.76);assert(state.vr_rolling and not state.mute_grip_l)
        pickup.runtime.VRRolling=false;step(t+.78);assert(not state.vr_rolling)
        step(t+.86,L);assert(state.grip_l);step(t+.92);step(t+1.2)
        assert(#events==1);events={}
    end
end
trained=false;queries=0
step(31,L,0,24000);step(31.04);step(31.16,L,0,24000)
assert(#events==0 and queries==1 and state.grip_l and not state.mute_grip_l)
step(31.20);trained=true;queries=0
step(31.55,R,0,24000);step(31.60);step(31.74,R,0,24000);step(31.80)
step(32,L);step(32.04);step(32.16,L,2000,2400);step(32.2)
step(32.6,L,0,24000);step(32.7);step(32.93,L,0,24000);step(33)
assert(#events==0 and queries==0)
-- The first grip was used by a hand interaction. Releasing it must not arm a roll.
local time=33.4
for _,field in ipairs({'actor','menu_def','menu_visual','colony_map','npc','purse','loose_part','self_grab','climb','crossbow_hold','lute','support'}) do
    step(time,L,0,24000)
    if field=='support' then rig.support_hold={side='l'} else pickup.l[field]={} end
    step(time+.05)
    rig.support_hold=nil;pickup.l[field]=nil
    step(time+.15,L,0,24000);step(time+.2)
    assert(#events==0 and queries==0,field)
    time=time+.48
end
state.crossbow_active=true
step(39.2,L,0,24000);step(39.24);step(39.36,L,0,24000)
assert(state.crossbow_input.grip and #events==0 and queries==0)
state.crossbow_active=false;step(39.42)
step(40,0,0,32767);step(40.03,0,0,32000);step(40.08,0,0,12000)
step(40.12,0,0,32767);assert(#events==0)
step(40.14);step(40.18,0,0,-32768);assert(#events==0)
step(40.2);step(40.8,0,0,32000);assert(#events==0)
step(40.85);step(41,0,0,32000);step(41.04,0,0,30000)
assert(#events==0)
step(41.08,0,0,22000);step(41.13);assert(#events==0)
step(41.15,0,0,32000);step(41.21);step(41.30,0,0,32000)
step(41.39,0,0,32000);assert(#events==0)
step(41.41,0,0,31000);step(41.44,0,0,32000)
assert(#events==1 and events[1].sprint)
step(41.46,0,0,22000);assert(#events==2 and events[2].sprint==false)
step(41.48);step(41.50,0,0,32000);step(41.55);step(41.60,0,0,32000)
step(41.72,0,0,32000);assert(events[3].sprint)
now=41.92;pickup.motion_tick(hero,0);assert(#events==4 and not events[4].sprint)
events={};step(42,L,0,32000);step(42.08)
menu_pointer.blocking=true;menu_pointer.widget_menu=true;menu_pointer.menu_kind='pause'
step(42.1);assert(step(42.2,X,0,32000)==X)
menu_pointer.blocking=false;menu_pointer.widget_menu=false;menu_pointer.menu_kind=nil
assert(step(42.3,X,0,32000)==0 and not state.weapon_toggle);step(42.4);step(42.6);assert(#events==0)
state.ui_blocked=true;assert(step(43,X,32000)==0 and not menu_pointer.requested)
state.ui_blocked=false;step(43.1)
state.melee_drawn=true
assert(step(44,Y)==0 and state.wheel_toggle=='menu' and not state.pause_y)
state.wheel_toggle=nil;wheel.open=true;wheel.left=true
assert(step(44.1,Y)==0 and not state.wheel_toggle);step(44.2)
assert(step(44.3,B)==0 and state.wheel_toggle==true)
state.wheel_toggle=nil;wheel.open=false;wheel.left=nil;step(44.4)
state.wheel_command='pause'
local press,serial=packet(44.5)
assert(press==16 and packet(44.51)==16)
state.ticks=state.ticks+1
local released,after=packet(44.52);assert(released==0 and serial~=after)
state.wheel_command='inventory'
assert(packet(44.6)==32 and packet(44.61)==32 and menu_pointer.requested)
assert(step(44.62)==0 and menu_pointer.requested and not state.weapon_toggle)
menu_pointer.widget_menu=true;menu_pointer.widget_kind='inventory';menu_pointer.widget_mounted=true
assert(step(44.7,X)==X and not menu_pointer.requested and not state.weapon_toggle)
menu_pointer.widget_menu=nil;menu_pointer.menu_kind=nil;menu_pointer.blocking=nil
menu_pointer.widget_mounted=nil;menu_pointer.active=nil;menu_pointer.close_grace=0
state.melee_drawn=false;step(45)
state.furniture_pawn=hero;state.seated=true;assert(step(46,Y)==Y and not state.wheel_toggle)
step(46.1);state.furniture_pawn=nil;state.seated=nil
-- Switching contexts mid-gesture and holding a grip out of a wheel cannot roll.
local q=queries
step(46.14,L,23000,0);step(46.18)
wheel.open=true;wheel.left=true
step(46.23,L,23000,0);wheel.open=false;wheel.left=nil
step(46.26,L,23000,0);step(46.30)
assert(not state.motion.tap and not state.motion.roll and queries==q)
step(46.32,L,23000,0);step(46.35)
state.swim_pose=true;step(46.38);state.swim_pose=false
step(46.44,L,23000,0);step(46.48)
assert(queries==q and #events==0)
step(46.52,L+B,23000,0);step(46.55)
state.wheel_toggle=nil
step(46.6,L,23000,0);step(46.65)
assert(queries==q and #events==0)
step(47,L,0,32767);cfg.control_scheme=1;step(47.12)
assert(not state.motion and step(47.3,Y,0,32767)==16 and #events==0 and pad.sThumbLY==0)
step(47.32,L,0,24000);step(47.34);step(47.39,L,0,24000)
assert(state.grip_l and queries==q and #events==0)
step(47.4);assert(step(47.41,128)==0 and state.weapon_toggle==3)
state.weapon_toggle=nil;step(47.43)
assert(step(47.5,X)==32 and menu_pointer.requested and not state.weapon_toggle)
""")
print("PASS: 500 left grip, neutral/repeat, occupied hands, X draw/shelve, Classic R3, Y, held packets, both wheels, sprint, five tick rates, interrupted input, original scheme")
