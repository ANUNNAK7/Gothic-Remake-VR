"""Play a full rotation through the shipped camera and movement callbacks."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
source = (scripts/'gothic_vr.lua').read_text('utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.globals().Core.actions = vm.execute((scripts/'gothic_action_controls.lua').read_text('utf8'))
vm.execute("""
local cfg={enabled=true,control_scheme=2,vr_walk=true,roll_camera=false,height=0}
local state={hmd_active=true,ticks=1}
local walk_input={age=1,x=0,y=0}
local dialogue_input={}
local function live(v) return v~=nil end
local function engine_vec(x,y,z) return {x=x,y=y,z=z} end
local function diagnostic_vec(v) return v end
local pitch=true
local vr={is_using_controllers=function() return true end,
    is_decoupled_pitch_enabled=function() return pitch end,
    set_mod_value=function(k,v) assert(k=='VR_DecoupledPitch');pitch=v=='true' end}
local movement={bOrientRotationToMovement=true,bUseControllerDesiredRotation=false,IsFalling=function() return false end}
local calls=0
local pawn={CharacterMovement=movement,bUseControllerRotationYaw=false,
    CapsuleComponent={GetScaledCapsuleHalfHeight=function() return 90 end},
    get_class=function() return {find_function=function() return true end} end,
    K2_GetActorLocation=function() return {x=0,y=0,z=90} end,
    GetVelocity=function() return {X=440,Y=0} end,
    AddMovementInput=function() calls=calls+1 end}
local controller={GetControlRotation=function() return {Yaw=0} end,IsMoveInputIgnored=function() return false end}
local angle,height,reads=0,0,0
local clip={get_full_name=function() return 'A_Man_NWpn_Roll_F_Montage' end}
local source={VisibilityBasedAnimTickOption=3,
    GetAnimInstance=function() return {GetCurrentActiveMontage=function() return clip end} end,
    GetSocketTransform=function()
        reads=reads+1
        return {Rotation={X=0,Y=math.sin(angle/2),Z=0,W=math.cos(angle/2)}}
    end}
local stable_body={ready=true,source=source,head_bone='head',head_eye_local={},capsule_half=90,
    bed_basis={x=0,y=0,z=0,w=1},mathlib={TransformLocation=function() return {X=10,Y=0,Z=height} end}}
local snapshot
""" + source[source.index('local function restore_walk()'):source.index('function Core.pose_swim_feet(')] + """
local function frame(dt)
    state.ticks=state.ticks+1
    snapshot={x=0,y=0,z=155,yaw=0}
    update_context_camera(pawn,controller,dt)
    assert(not state.native_hands and not state.interacting)
    walk_input.x=32767;walk_input.age=0;update_walk(pawn,controller,dt)
end
frame(.015);frame(.015);assert(calls==0 and walk_input.yaw==0 and pawn.bUseControllerRotationYaw)
state.vr_rolling=true;state.ui_blocked=false
calls=0
frame(.015)
assert(reads==0 and stable_body.context_active and snapshot.z==155 and not snapshot.pitch and pawn.bUseControllerRotationYaw)
assert(movement.bUseControllerDesiredRotation and calls==0 and source.VisibilityBasedAnimTickOption==0)
cfg.roll_camera=true
for _,hz in ipairs({30,60,90,120}) do
    local last,travel=0,0
    state.vr_rolling=true;state.ui_blocked=false
    for i=0,hz do
        angle=2*math.pi*i/hz
        height=76+80*math.cos(angle)
        frame(1/hz)
        local b=stable_body.bed_turn
        local a=2*math.deg(math.atan(b.y,b.w))
        local delta=Core.wrap_angle(a-last)
        travel=travel+delta;last=a
        assert(snapshot.z>=12 and math.abs(snapshot.z-math.max(12,height))<1e-4)
        assert(math.abs(delta)<18 and not pitch and calls==0)
    end
    assert(travel>335 and travel<=360)
    state.vr_rolling=false;state.ui_blocked=true
    for _=1,hz do frame(1/hz) end
    assert(not stable_body.bed_turn and not stable_body.context_active and snapshot.z==155)
    assert(source.VisibilityBasedAnimTickOption==3)
    Core.bed_pitch_mode(state,vr,false);assert(pitch)
end
state.ui_blocked=false;frame(.015)
assert(calls==0 and movement.bUseControllerDesiredRotation and pawn.bUseControllerRotationYaw)
restore_walk()
assert(not pawn.bUseControllerRotationYaw and movement.bOrientRotationToMovement)
""")
print("PASS: roll legs, free wrists, neutral/rotating views, floor, input and pitch restoration")
