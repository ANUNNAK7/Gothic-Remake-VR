from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("""
local function p(x,z) return {x=x,y=0,z=z} end
local hip,knee,ankle,toe=p(0,85),p(7,40),p(1,-5),p(14,-6)
local floor,up,forward=p(0,0),p(0,1),p(1,0)
local sol=assert(Core.swim_foot_target(hip,knee,ankle,toe,floor,up,forward))
assert(sol.wrist.z>=7-.001)
assert(math.abs(Core.distance(hip,sol.elbow)-Core.distance(hip,knee))<.001)
assert(math.abs(Core.distance(sol.elbow,sol.wrist)-Core.distance(knee,ankle))<.001)
assert(not Core.swim_foot_target(hip,knee,ankle,toe,p(0,-70),up,forward))
assert(not Core.swim_foot_target(hip,knee,ankle,toe,floor,p(1,.3),forward))
assert(not Core.swim_foot_target(hip,knee,ankle,toe,p(150,0),up,forward))
local slope=Core.swim_foot_target(hip,knee,ankle,toe,floor,p(-.6,.8),forward)
assert(slope.wrist.z>sol.wrist.z)
""")
lua.execute('pickup={};state={swim_pose=true};cfg={enabled=true};dialogue_input={};wheel={};pawn={}')
lua.execute(source[source.index('function pickup.vertical_tick('):source.index('function pickup.magic_item(')])
lua.execute("""
Core.profile_clock=function() return 1 end
pickup.water={pawn=pawn}
state.vertical_action=1;pickup.vertical_tick(pawn);assert(not pickup.water.kick_until)
state.swim_floor={};state.vertical_action=1;pickup.vertical_tick(pawn)
assert(pickup.water.kick_until==1.32 and not state.vertical_action)
Core.profile_clock=function() return 1.1 end
state.vertical_action=1;pickup.vertical_tick(pawn);assert(pickup.water.kick_until==1.32)
""")
print('PASS: sole clearance on flat and sloped bottoms, bone lengths, steep/distant/deep rejection, one push per stick edge near bottom')
