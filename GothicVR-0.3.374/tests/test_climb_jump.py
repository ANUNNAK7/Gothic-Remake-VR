from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
state={climbing=true,vertical_action=1,grip_l=true,grip_r=true}
cfg={enabled=true};dialogue_input={active=false};wheel={open=false}
pickup={l={},r={},end_climb=function() state.climbing=false;ended=true end}
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
launches=0
pawn={CharacterMovement={JumpZVelocity=420},LaunchCharacter=function(_,v,xy,z)
 assert(ended and not state.climbing and v.Z==420 and not xy and z);launches=launches+1 end}
''')
a=s.index('function pickup.vertical_tick(pawn)')
b=s.index('function pickup.magic_item',a)
l.execute(s[a:b])
l.execute('''
pickup.vertical_tick(pawn);assert(launches==1 and pickup.l.down and pickup.r.down)
pickup.vertical_tick(pawn);assert(launches==1)
state.climbing=true;state.vertical_action=-1;pickup.vertical_tick(pawn);assert(state.climbing and launches==1)
wheel.open=true;state.vertical_action=1;pickup.vertical_tick(pawn);assert(launches==1)
''')
print('PASS: climbing jump releases anchor, one launch per request, held grips require release, menu/crouch do not launch')
