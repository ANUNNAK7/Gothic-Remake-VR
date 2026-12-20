from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.execute("Core={}")
vm.execute(src[src.index("function Core.pipe_button("):src.index("function Core.world_pickup_button(")])
vm.execute("""
local actor, other={}, {}
local s={pipe_focus=actor}
local function sample(down, t, active)
    local g={wButtons=16+(down and 4096 or 0)}
    Core.pipe_button(g,s,active~=false,t)
    return g.wButtons
end
assert(sample(true,0)==16 and not s.pipe_command)
assert(sample(false,.20)==16 and s.pipe_command.actor==actor and not s.pipe_command.hold)
s.pipe_command=nil
assert(sample(true,1)==16 and sample(true,1.64)==16 and not s.pipe_command)
assert(sample(true,1.66)==16 and s.pipe_command.actor==actor and s.pipe_command.hold)
s.pipe_command=nil
assert(sample(true,3)==16 and sample(false,4)==16 and not s.pipe_command)
assert(sample(true,5)==16)
s.pipe_focus=other
assert(sample(true,5.1)==16 and sample(false,6)==16 and not s.pipe_command)
s.pipe_focus=nil
assert(sample(true,7)==4112)
s.pipe_focus=actor
assert(sample(true,8)==4112 and sample(false,9)==16 and not s.pipe_command)
assert(sample(true,10)==16 and sample(true,10.2,false)==16)
assert(sample(false,10.4)==16 and not s.pipe_command)
assert(sample(true,11)==16 and sample(false,12)==16 and s.pipe_command.hold)
""")
assert "pcall(pickup.target_label.tick,pawn,controller,pickup.runtime,pickup.gaze,dt,state.pipe_focus)" in src
vm.execute("pickup={};state={};wheel={};stable_body={};json={dump_file=function()end}")
start = src.index("function pickup.pipe_target(")
end = src.index("\nfunction ", src.index("function pickup.menu_step(", start) + 10)
vm.execute(src[start:end])
vm.execute("""
local actor={get_full_name=function()return 'Interactive_WaterPipe_C Map.Pipe1' end}
local door={get_full_name=function()return 'Interactive_Door_C Map.Door' end}
local target=actor
local pawn={GetInventory=function()return {} end,K2_GetActorLocation=function()return {X=5,Y=4,Z=8} end}
function live(x)return type(x)=='table' end
pickup.gaze={focus=function()return target end}
local uses,collections=0,0
pickup.runtime={
  GetVRPipeFocus=function(_,player)assert(player==pawn);if target~=door then return target end end,
  QueueVRCollectPipe=function(_,player,item)assert(player==pawn and item==actor);collections=collections+1 end,
  QueueVRUsePipe=function(_,player,item)assert(player==pawn and item==actor);uses=uses+1 end}
pickup.pipe_target(pawn,true,.016)
assert(state.pipe_focus==actor)
Core.pipe_button({wButtons=4096},state,true,0)
Core.pipe_button({wButtons=0},state,true,.2)
pickup.pipe_target(pawn,true,.016)
assert(uses==1 and collections==0)
Core.pipe_button({wButtons=4096},state,true,1)
Core.pipe_button({wButtons=4096},state,true,1.8)
target=door
pickup.pipe_target(pawn,true,.016)
assert(uses==1 and collections==0 and not state.pipe_focus)
Core.pipe_button({wButtons=0},state,true,2)
target=actor
pickup.pipe_target(pawn,true,.11)
Core.pipe_button({wButtons=4096},state,true,3)
Core.pipe_button({wButtons=4096},state,true,3.8)
pickup.pipe_target(pawn,true,.02)
pickup.pipe_target(pawn,true,.02)
assert(uses==1 and collections==1)
stable_body.tracker={K2_GetComponentRotation=function()return {Yaw=90} end}
wheel.tracker=stable_body.tracker
wheel.target=function()return 10 end
wheel.hand_point=function()return {} end
wheel.ids={[10]='ItMi_VRWaterPipe'}
wheel.close=function()wheel.open=false end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z} end
for _,side in ipairs({'l','r'}) do
    wheel.open=true
    wheel.ids[10]=side=='l' and 'ItMi_VRWaterPipe' or 'ItMi_VRBedroll'
    assert(pickup.menu_step(pawn,{},side,{},nil,true,true))
    local request=state.pipe_place
    assert(not wheel.open and request.pawn==pawn and request.slot==7 and request.id==wheel.ids[10])
    assert(math.abs(request.point.X-5)<.001 and request.point.Y==104 and request.point.Z==8)
    state.pipe_place=nil
end
""")
print("PASS: tap, one collect per hold, late release, menu and changed focus, unrelated buttons")
