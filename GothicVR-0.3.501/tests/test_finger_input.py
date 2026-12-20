from pathlib import Path
from test_finger_frame_cost import hand_fixture

scripts = Path(__file__).resolve().parents[1] / 'scripts'
vm = hand_fixture(scripts / 'gothic_vr.lua', True)
vm.globals().module = vm.execute((scripts / 'gothic_finger_input.lua').read_text(encoding='utf-8'))
vm.execute("""
local now = 10
state.read_fingers=module.new({on_lua_event=function(fn) emit=fn end},function()return now end)
assert(state.read_fingers('l')==nil)
local name='gothicvr_finger_curls'
emit(name,'200ff804020'..'3ff0180abcd')
local l,w=state.read_fingers('l')
local r=state.read_fingers('r')
assert(w==1 and l.thumb==0 and l.index==1 and l.middle==128/255 and l.pinky==32/255)
assert(r.thumb==1 and r.index==1/255 and r.ring==171/255)
assert(l.level=='estimated' and r.level=='partial')
run(1)
local tracked=checks[1][4]
state.menu_active=true
run(1)
local menu=checks[1][4]
assert(menu~=tracked)
state.menu_active=false
now=10.18
emit(name,'invalid')
local _,fade=state.read_fingers('r')
assert(math.abs(fade-.5)<1e-9)
now=10.25
emit(name,'1ffffffffff'..'00000000000')
assert(state.read_fingers('r')==nil and state.read_fingers('l').pinky==1)
run(1)
assert(checks[1][4]==menu)
-- Touch Plus: a stationary touch bends the index slightly, then travel is analog.
local trigger='gothicvr_index_trigger'
state.grip_r=false;state.grip_l=false
emit(name,'20000000000'..'20000000000')
local function index_rotation(packet)
    emit(trigger,packet);run(1)
    local hand=state.read_fingers('r')
    return Core.controller_index(hand,0),checks[1][4]
end
local a,open=index_rotation('100')
local b,touch=index_rotation('200')
local c,quarter=index_rotation('240')
local d,half=index_rotation('280')
local e,full=index_rotation('2ff')
assert(a==0 and b==.16 and b<c and c<d and d<e and e==1)
assert(open==nil and touch>quarter and quarter>half and half>full) -- the fixture passes rest rotators through
emit(trigger,'000');assert(Core.controller_index(state.read_fingers('r'),0)==0)
emit(trigger,'2ff');now=now+.25;emit(name,'20000000000'..'20000000000')
assert(Core.controller_index(state.read_fingers('r'),0)==0)
-- The mirrored thumb root has an independent spread rotation only on the free hand.
local function thumb_rotation(value)
    emit(name,'2'..value..'00000000'..'2'..value..'00000000')
    run(1);return checks[13][4]
end
local spread=thumb_rotation('00')
state.menu_active=true;local menu_thumb=thumb_rotation('00')
assert(spread and spread~=menu_thumb and thumb_rotation('ff')==menu_thumb)
state.menu_active=false;local pressed=thumb_rotation('cc');assert(pressed~=spread)
-- Loss of a known hand is explicit in both APIs. A packet for its partner
-- must not prolong old contact, including when a new session starts immediately.
emit(trigger,'2ff')
emit(name,'00000000000'..'20000ffffff')
assert(state.read_fingers('l')==nil and state.read_fingers('r').trigger_pull==1)
emit(name,'20000000000'..'00000000000')
assert(state.read_fingers('l') and state.read_fingers('r')==nil)
emit(name,'20000000000'..'20000000000')
assert(state.read_fingers('r').trigger_pull==nil)
""")
