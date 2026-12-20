"""Furniture view uses neutral bone axes and leaves runtime headset tracking additive."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / 'scripts/gothic_vr.lua').read_text('utf8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("""
local function axis(x,y,z,deg)
    local half=math.rad(deg)/2
    return {x=x*math.sin(half),y=y*math.sin(half),z=z*math.sin(half),w=math.cos(half)}
end
local function inverse(q)return {x=-q.x,y=-q.y,z=-q.z,w=q.w}end
local function native(q)return {Rotation={X=q.x,Y=q.y,Z=q.z,W=q.w}}end
local neck,head,model=axis(1,0,0,50),axis(0,1,0,73),axis(0,0,1,-90)
local hero=axis(0,0,1,32)
local mesh={GetBoneIndex=function(_,s)return ({head=1,neck=0})[s] or -1 end,
    GetParentBone=function(_,s)return s=='head' and 'neck' or 'None' end,
    GetRefPoseTransform=function(_,i)return native(i==1 and head or neck)end,
    K2_GetComponentToWorld=function()return native(model)end}
local b={bed_basis=Core.bed_eye_basis(mesh,'head',32)}
local socket=Core.quat_mul(model,Core.quat_mul(neck,head))
local function settle(socket)
    local v
    for _=1,150 do
        v={yaw=32};Core.bed_camera_step(b,v,socket,1/90)
    end
    return v
end
local upright=settle(socket)
assert(math.abs(upright.yaw-32)<.001 and math.abs(upright.pitch)<.001 and math.abs(upright.roll)<.001)
local wanted=Core.quat_mul(axis(0,0,1,110),Core.quat_mul(axis(0,1,0,-64),axis(1,0,0,27)))
local bent=Core.quat_mul(wanted,Core.quat_mul(inverse(hero),socket))
local first={yaw=32};Core.bed_camera_step(b,first,bent,1/90)
assert(math.abs(first.pitch)<14 and math.abs(first.roll)<14 and first.yaw<55)
local v=settle(bent)
assert(math.abs(v.pitch-64)<.001 and math.abs(v.yaw-110)<.001 and math.abs(v.roll+27)<.001)
local headMotion=axis(0,0,1,26)
local tracked=Core.quat_mul(b.bed_turn,headMotion)
local forward=Core.rotate_by_quat(tracked,{x=1,y=0,z=0})
local still=Core.rotate_by_quat(b.bed_turn,{x=1,y=0,z=0})
local angle=math.deg(math.acos(still.x*forward.x+still.y*forward.y+still.z*forward.z))
assert(math.abs(angle-26)<.001)
assert(settle(nil).yaw==32 and b.bed_turn==nil)
local writes=0;local mode=true;local api={
    is_decoupled_pitch_enabled=function()return mode end,
    set_mod_value=function(key,value)assert(key=='VR_DecoupledPitch');writes=writes+1;mode=value=='true' end}
local s={}
local pawn={}
assert(Core.seat_head_pose({bed_pawn=pawn},pawn,''))
assert(Core.seat_head_pose({furniture_pawn=pawn,seated=true},pawn,'bench_sit'))
assert(not Core.seat_head_pose({furniture_pawn=pawn,seated=true,station_session={}},pawn,'frying'))
assert(not Core.seat_head_pose({furniture_pawn=pawn,seated=true},pawn,'man_waterpipe_pose0'))
assert(not Core.seat_head_pose({},pawn,'cast'))
for _=1,90 do Core.bed_pitch_mode(s,api,true) end
assert(not mode and writes==1)
Core.bed_pitch_mode(s,api,false);assert(mode and writes==2)
mode=false;Core.bed_pitch_mode(s,api,true);Core.bed_pitch_mode(s,api,false)
assert(not mode and writes==2)
""")
print('PASS: head axis calibration, smooth seat/lie/stand, additive headset turn and scoped UEVR pitch')
