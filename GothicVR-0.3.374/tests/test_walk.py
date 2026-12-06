from pathlib import Path
from lupa import LuaRuntime
import math
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True);core=lua.execute(s);lua.globals().Core=core
for yaw in (0,90,180,-90):
    a=math.radians(yaw)
    for x,y,side,forward in [(0,32767,0,1),(32767,0,1,0),(0,-32767,0,-1),(-32767,0,-1,0)]:
        r=core.walk_axes(x,y,yaw)
        assert abs(r.x-(forward*math.cos(a)-side*math.sin(a)))<1e-6
        assert abs(r.y-(forward*math.sin(a)+side*math.cos(a)))<1e-6
        assert r.amount==1
assert core.walk_axes(1000,1000,0).amount==0
assert 0<core.walk_axes(0,16000,0).amount<1
assert core.walk_axes(32767,32767,0).amount==1
block=s[s.index('local function restore_walk()'):s.index('local function update_stable_body(pawn,dt)')]
lua.execute("dialogue_input={active=false}")
lua.execute("""
local walk_input={x=0,y=0,age=1};local cfg={vr_walk=true,enabled=true};local state={hmd_active=true,ticks=1}
local stable_body={ready=false};local vr={is_using_controllers=function() return true end}
local function live(o) return o~=nil end
local function engine_vec(x,y,z) return {x=x,y=y,z=z} end
local json={dump_file=function() end}
local movement={bOrientRotationToMovement=true,bUseControllerDesiredRotation=false,MaxWalkSpeed=600}
local calls=0
local pawn={CharacterMovement=movement,bUseControllerRotationYaw=false,get_class=function() return {find_function=function() return true end} end,
 AddMovementInput=function(self,v,amount,force) calls=calls+1;assert(v.x>0 and not force) end}
local controller={GetControlRotation=function() return {Yaw=0} end,IsMoveInputIgnored=function() return false end}
"""+block+"""
update_walk(pawn,controller,.01)
assert(walk_input.active and not movement.bOrientRotationToMovement)
walk_input.y=32767;walk_input.age=0;update_walk(pawn,controller,.01);assert(calls==1)
update_walk(pawn,controller,.2);assert(calls==1)
state.native_interaction_pawn=pawn;walk_input.y=32767;walk_input.age=0
update_walk(pawn,controller,.01)
assert(calls==1 and not walk_input.active and movement.bOrientRotationToMovement and not pawn.bUseControllerRotationYaw)
state.native_interaction_pawn=nil;update_walk(pawn,controller,.01)
assert(walk_input.active and calls==1,'approach must not replay old movement when control returns')
cfg.vr_walk=false;update_walk(pawn,controller,.01)
assert(not walk_input.active and movement.bOrientRotationToMovement and not movement.bUseControllerDesiredRotation and not pawn.bUseControllerRotationYaw)
""")
print('PASS: four directions, headings, analog strength, diagonal normalization, stale input stop and original settings restoration.')
