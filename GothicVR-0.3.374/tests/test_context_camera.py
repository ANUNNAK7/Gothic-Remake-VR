from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
c=lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
assert c.context_pose('/Game/InteractiveObjects/Bed/Sleep',0,0,0)
assert c.context_pose('KnockDown_Montage',0,0,0)
assert c.context_pose('',45,0,0)
assert c.context_pose('',0,65,0)
assert not c.context_pose('Jog',8,15,150)
assert not c.context_pose('Sprint',8,45,500)
lua.execute('''
local vr={}
follow='true'
vr.set_mod_value=function(key,value) if key=='UI_FollowView' then follow=value end end
vr.get_mod_value=function(self,key)
 assert(self==vr,'get_mod_value requires self')
 return ({UI_FollowView='false',UI_OverlayType='0',UI_Distance='2',UI_Size='2',UI_X_Offset='0',UI_Y_Offset='0'})[key]
end
vr.is_runtime_ready=function() return true end;vr.is_hmd_active=vr.is_runtime_ready
vr.get_right_controller_index=function() return 1 end
vr.get_hmd_index=function() return 0 end
vr.get_pose=function(i,p,q) p.x=0;p.y=0;p.z=-.1;q.x=0;q.y=0;q.z=0;q.w=1 end
vr.get_standing_origin=function(p) p.x=0;p.y=0;p.z=0 end
vr.get_rotation_offset=function(q) q.x=0;q.y=0;q.z=0;q.w=1 end
vr.get_ui_width=function() return 1920 end;vr.get_ui_height=function() return 1080 end
local pc={bShowMouseCursor=true,IsMoveInputIgnored=function() return false end}
uevr={params={vr=vr,functions={is_drawing_ui=function() return false end}},api={get_player_controller=function() return pc end}}
UEVR_Vector3f={new=function() return {} end};UEVR_Quaternionf=UEVR_Vector3f
json={dump_file=function(name,data) if name=='gothic_vr_mouse.json' then packet=data end end}
''')
lua.globals().M=lua.execute((root/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute('''M.update(.03,true,false);assert(not M.active) -- stale cursor alone is not a menu
M.input({wButtons=8192},true,false);M.update(.03,true,false);assert(packet.active and packet.u==.5 and packet.v==.5);assert(follow=='false')
follow='true';M.trigger=0;M.requested=true;M.update(.03,true,false)
assert(follow=='false');M.trigger=200;M.update(.03,true,false);assert(packet.down)
M.stop();assert(not packet.active)
assert(uevr.api:get_player_controller(0).bShowMouseCursor==false)
M.requested=false;M.update(.03,true,false);assert(not M.active)
''')
print('PASS: contextual poses vs running; actual self-bound panel API, cursor packet, trigger and release')

assert not c.context_pose('Crouch',65,80,25)
assert not c.context_pose('Sprint',50,90,500)


assert c.context_pose('',140,25,0,False)
assert c.context_pose('',140,25,200,False,True)
assert not c.context_pose('',140,25,200,False,False)
assert not c.context_pose('',65,80,25,True)
assert not c.context_pose('',50,90,500,False)
assert c.context_pose('KnockDown',140,0,200,True)

# A moving capsule can momentarily slow to a stop on stairs while the stick is held.
assert not c.context_pose('',35,48,0,False,False,True,False)
assert not c.context_pose('',35,48,12,False,False,False,False)
# The native furniture action persists across montage sections and overrides root motion.
assert c.context_pose('',0,0,120,False,False,True,True)
assert not c.context_pose('',50,70,0,False,False,False,False,True)
assert c.context_pose('GetUp',50,70,0,False,False,False,False,True)
assert c.grounded_height(170,170.7,1/90)==170
assert c.grounded_height(170,171.1,1/90)>170
assert c.grounded_height(170,240,1/90)==240
step=c.walk_camera_z(170,180,1/90)
assert 170 < step < 172
for _ in range(90):
    step=c.walk_camera_z(step,180,1/90)
assert abs(step-180)<.001
assert c.walk_camera_z(170,350,1/90)==350
assert c.walk_camera_z(170,180,.5)==180
print('PASS: standing step smoothing, slow walk, furniture action during root motion, teleport reset')

# Execute the actual context camera update against an already-placed lying pose.
source=(root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
context=source[source.index('local function update_context_camera('):source.index('local function update_stable_body(')]
lua.globals().Core=c
lua.execute('''
state={furniture_pawn={},ticks=1}
pawn=state.furniture_pawn
walk_input={age=0,x=1,y=0}
live=function(value) return value~=nil end
diagnostic_vec=function(value) return value end
local socket={}
local mesh={
  GetSocketTransform=function(_,bone,space) assert(bone=='head' and space==0);return socket end,
  GetSocketLocation=function() return {x=76,y=30,z=42} end,
  GetAnimInstance=function() return nil end
}
local mathlib={TransformLocation=function(_,transform,local_eye)
    assert(transform==socket and local_eye.x==8)
    return {X=76,Y=35,Z=50} -- The bed rotated the calibrated local eye vector.
end}
uevr.api.find_uobject=function() return {get_class_default_object=function() return mathlib end} end
pawn.K2_GetActorLocation=function() return {x=0,y=0,z=50} end
pawn.GetVelocity=function() return {X=120,Y=0} end
pawn.CharacterMovement={IsFalling=function() return false end}
cfg={height=5}
snapshot={x=0,y=0,z=130,yaw=22}
stable_body={ready=true,source=mesh,head_bone='head',head_offset={z=80},
             head_eye_local={x=8},calibration_height=5}
'''+context+'''
update_context_camera(pawn,{},.011)
assert(stable_body.context_active and stable_body.context_blend==1)
assert(snapshot.x==76 and snapshot.y==35 and snapshot.z==50 and snapshot.yaw==22)
state.furniture_pawn=nil
snapshot={x=0,y=0,z=130,yaw=22}
update_context_camera(pawn,{},.011)
assert(not stable_body.context_active and stable_body.context_blend==0)
assert(snapshot.x==0 and snapshot.y==0 and snapshot.z==130)
-- At a bench a standing player's room-scale offset is captured once; subsequent head motion survives.
mesh.VisibilityBasedAnimTickOption=3
rendered_base={x=10,y=10,z=100,yaw=22}
local tracker={x=30,y=10,z=115}
stable_body.tracker={K2_GetComponentLocation=function() return tracker end}
state.furniture_pawn=pawn
update_context_camera(pawn,{},.011)
assert(math.abs(snapshot.x-56)<.001 and math.abs(snapshot.y-35)<.001 and snapshot.z==35)
assert(mesh.VisibilityBasedAnimTickOption==0)
tracker.x=40
update_context_camera(pawn,{},.011)
assert(math.abs(snapshot.x-56)<.001,'seated user should be able to lean')
state.furniture_pawn=nil
update_context_camera(pawn,{},.011)
assert(not stable_body.entry_tracking and mesh.VisibilityBasedAnimTickOption==3)
-- The standing ground pickup bends forward as well as down. Follow Gothic's
-- animated eyes in every dimension, even with the movement stick displaced.
local montage="AnimMontage /Game/AnimLibrary/Humanoid/Man/Actions/Pick/A_Man_N_PickUp_Down_L_Montage"
mesh.GetAnimInstance=function() return {GetCurrentActiveMontage=function()
    return {get_full_name=function() return montage end}
end} end
tracker.x=30;snapshot={x=0,y=0,z=130,yaw=22}
update_context_camera(pawn,{},.011)
assert(stable_body.pick_side=='l' and stable_body.context_active and state.interacting)
assert(math.abs(snapshot.x-56)<.001 and math.abs(snapshot.y-35)<.001 and snapshot.z==35 and snapshot.yaw==22)
montage='A_Man_Bow_STL_PickUp_Front_R_Montage'
update_context_camera(pawn,{},.011);assert(stable_body.pick_side=='r')
-- GAS owns both hands throughout the approach, animation and gap between sections.
montage='';state.action_pawn=pawn
for _,kind in ipairs({'pickup','chest','cooking'}) do
    state.hand_action=kind
    for i=1,8 do
        snapshot={x=0,y=0,z=130,yaw=22}
        update_context_camera(pawn,{},.011)
        assert(stable_body.context_active and stable_body.context_blend==1 and state.native_hands==kind)
        assert(math.abs(snapshot.x-56)<.001 and snapshot.z==35 and snapshot.yaw==22)
    end
end
state.action_pawn=nil;state.hand_action=nil
montage='A_Man_Telekinesis_Launch_PickUp_End_Montage'
update_context_camera(pawn,{},.011)
assert(not stable_body.pick_side and not state.interacting and not stable_body.context_active)
assert(not state.native_hands)
assert(mesh.VisibilityBasedAnimTickOption==3)
-- Simulate a delayed capsule rise on a bank, a brief wet frame, then walking.
state.swim_pose=true;state.swim_eye_z=65;state.ticks=2
snapshot={x=0,y=0,z=130,yaw=22};update_context_camera(pawn,{},1/90)
assert(snapshot.z==65)
state.swim_pose=false;state.ticks=3;snapshot={x=1,y=2,z=65,yaw=25}
update_context_camera(pawn,{},1/90)
state.ticks=4;snapshot={x=2,y=3,z=135,yaw=26}
update_context_camera(pawn,{},1/90)
assert(snapshot.z>65 and snapshot.z<=65+200/90 and snapshot.x==2 and snapshot.y==3 and snapshot.yaw==26)
state.ticks=5;state.swim_pose=true;local prior=snapshot.z
update_context_camera(pawn,{},1/90)
assert(snapshot.z>65 and snapshot.z<prior)
state.swim_pose=false
for i=6,160 do
    state.ticks=i;snapshot={x=i,y=3,z=135,yaw=26};update_context_camera(pawn,{},1/90)
end
assert(not stable_body.shore_camera and snapshot.z==135)
-- A load or teleport must never interpolate from the previous bank.
state.ticks=161;state.swim_pose=true;update_context_camera(pawn,{},1/90)
state.ticks=170;state.swim_pose=false;snapshot={x=600,y=3,z=400,yaw=80}
update_context_camera(pawn,{},1/90);assert(snapshot.z==400 and not stable_body.shore_camera)
-- Release a climbing grip into a falling pose with a deeply bent native head.
-- The tracked origin must survive repeated airborne frames and landing.
state.swim_pose=false;montage='';walk_input.age=1;pawn.GetVelocity=function()return {X=0,Y=0} end
mesh.GetSocketLocation=function()return {x=62,y=35,z=25} end
state.climb_exit_pawn=pawn;pawn.CharacterMovement.IsFalling=function()return true end
for i=1,20 do
    state.ticks=171+i;snapshot={x=11,y=13,z=130,yaw=22}
    update_context_camera(pawn,{},1/60)
    assert(not stable_body.context_active and snapshot.x==11 and snapshot.y==13 and snapshot.z==130)
end
pawn.CharacterMovement.IsFalling=function()return false end
update_context_camera(pawn,{},1/60);assert(not state.climb_exit_pawn)
pawn.CharacterMovement.IsFalling=function()return true end
update_context_camera(pawn,{},1/60);assert(stable_body.context_active) -- independent fall
''')

