from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute(source[source.index('Core.bow_carry_fingers='):source.index('local function update_right_hand(')] +
           '\napply=copy_hand_pose')
vm.execute("""
cfg={}; state={crossbow_active=true,crossbow_input={},ticks=1}
local hand={wrist='w',scale=1,fingers={}};rig={hand_driver=hand,right_driver={}}
local index={to_string=function()return 'index_02_l' end}
hand.fingers[1]={finger='index',segment=2,bone=index,rest={},angle=45}
hand.palm_index='i';hand.palm_pinky='p'
local mesh={SetBoneScaleByName=function()end,GetSocketTransform=function()return {} end,
    GetParentBone=function()return 'parent'end,
    GetSocketLocation=function(_,b)return ({w={X=0,Y=0,Z=0},i={X=8,Y=3,Z=0},p={X=8,Y=-3,Z=0}})[b] end,
    SetBoneRotationByName=function(_,_,r)written=r end}
diagnostic_vec=function(v)return {x=v.X,y=v.Y,z=v.Z}end
local km={TransformRotation=function(_,_,r)return r end,MakeRotator=function()return {} end,
    Conv_RotatorToQuaternion=function()return {X=0,Y=0,Z=0,W=1}end,Quat_Rotator=function(_,q)return q end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end,
    find_function=function()return true end}end}};StructObject={new=function()return {} end}
local measured=Core.contact_finger_degrees
Core.contact_finger_degrees=function(a,g,...) last=g;return measured(a,g,...)end
local function poll(lb,lt,phase)
    local packet={wButtons=lb and 256 or 0,bLeftTrigger=lt,bRightTrigger=0}
    Core.crossbow_input(state.crossbow_input,packet,true,phase)
    assert(packet.wButtons==0 and packet.bLeftTrigger==0)
    state.grip_l=false -- ordinary gameplay receives the masked packet
    state.crossbow_bolt_phase=phase;last=nil;written=nil;apply(mesh,hand,mesh)
    assert(not hand.curl_error and written)
    return last
end
assert(poll(false,0,'empty')==0)
assert(poll(true,0,'empty')==1 and state.crossbow_input.support_press)
state.crossbow_input.support_press=nil
assert(poll(true,0,'empty')==1 and not state.crossbow_input.support_press)
state.crossbow_support=true
assert(poll(true,0,'loaded')==nil and written.Z==Core.crossbow_support_grip.fingers.index_02_l.z)
assert(poll(true,230,'held')==Core.bow_carry_fingers.index)
assert(poll(true,230,'drawing')==Core.bow_draw_fingers.index)
assert(poll(false,230,'empty')==0 and not state.crossbow_input.grip)
assert(poll(false,230,'held')==Core.bow_carry_fingers.index)
assert(poll(false,0,'drawing')==0 and not state.crossbow_input.support_press)
state.crossbow_support=false
assert(poll(true,0,'drawing')==1 and not state.crossbow_input.support_press)
assert(poll(true,0,'loaded')==1 and not state.crossbow_input.support_press)
Core.crossbow_input(state.crossbow_input,{},false,'loaded')
assert(not state.crossbow_input.grip and not state.crossbow_input.support_press)
""")
print('PASS: raw side grip, free left hand, bolt pinch/draw, support pose, single support edge and trigger isolation')
