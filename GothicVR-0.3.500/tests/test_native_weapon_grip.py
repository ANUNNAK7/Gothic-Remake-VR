from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.globals().Core=l.execute(s)
l.execute('''
live=function(v) return type(v)=='table' end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
StructObject={new=function() return {} end};json={dump_file=function() end}
km={InverseTransformLocation=function(_,_,p) return p end,InverseTransformRotation=function(_,_,r) return r end,
Quat_Rotator=function() return {Pitch=1,Yaw=2,Roll=3} end,TransformLocation=function(_,_,p) return p end,
TransformRotation=function(_,_,r) return r end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
finger={to_string=function() return 'index_01_r' end}
pose={X=.1,Y=.2,Z=.3,W=.9};montage=nil
native={SkeletalMesh={get_full_name=function() return 'hero-mesh' end},
GetAnimInstance=function() return {GetCurrentActiveMontage=function() return montage end} end,
GetSocketTransform=function() return {Rotation=pose} end}
hand={GetSocketTransform=function() return {} end}
source={K2_GetComponentToWorld=function() return {Translation={X=3,Y=4,Z=5},Rotation={}} end}
rig={right_driver={obj=hand,source=native,wrist='hand_r',fingers={{bone=finger}}},
weapon={K2_SetRelativeLocation=function(self,p) self.p=p;self.fits=(self.fits or 0)+1 end,K2_SetRelativeRotation=function(self,r) self.r=r end}}
rig.anchors={[hand]={K2_GetComponentToWorld=function() return {} end},[rig.weapon]={}}
bind_visual=function() return {set_location_offset=function() end} end
vec=engine_vec;rotate_motion=function() end
pickup={};state={ticks=0}
''')
l.execute(s[s.index('function pickup.native_weapon_grip'):s.index('local function update_weapon')])
l.execute('cfg={right_hand=true,rhx=-31,rhy=-88,rhz=-21};rig.right_driver.source=nil;rig.right_driver.due=100')
l.execute(s[s.index('local function update_right_hand'):s.index('local function update_blade_markers')]+'\nupdate_right_hand({},native)')
l.execute('assert(rig.right_driver.source==native)')
l.execute('''
pickup.native_weapon_grip({},source,'sword1',false);assert(not rig.weapon_grip)
state.ticks=20;montage={};pickup.native_weapon_grip({},source,'sword1',false);assert(not rig.weapon_grip)
montage=nil;pickup.native_weapon_grip({},source,'sword1',false)
assert(rig.weapon.p.X==3 and rig.weapon.r.Yaw==2 and rig.weapon_grip.fingers.index_01_r.x==.1)
pose.X=.8;montage={};pickup.native_weapon_grip({},source,'sword1',false)
assert(rig.weapon_grip.fingers.index_01_r.x==.1 and rig.weapon.fits==2)
montage=nil;pickup.native_weapon_grip({},source,'sword2',false)
assert(rig.weapon_grip.item=='sword2' and rig.weapon_grip.fingers.index_01_r.x==.8 and rig.weapon.fits==3)
local left={GetSocketTransform=hand.GetSocketTransform}
rig.clone=left;rig.hand_driver={source=native,wrist='hand_l',fingers={{bone={to_string=function() return 'index_01_l' end}}}}
rig.anchors[left]=rig.anchors[hand]
cfg.hx,cfg.hy,cfg.hz=-73,-134,10
bind_visual=function(_,which) assert(which==0);return {set_location_offset=function() end} end
rotate_motion=function(_,x,y,z) assert(x==cfg.hx and y==cfg.hy and z==cfg.hz) end
local previous=rig.weapon_grip
local on_back={K2_GetComponentToWorld=function() return {Translation={X=35,Y=0,Z=0},Rotation={}} end}
pickup.native_weapon_grip({},on_back,'bow-04',true);assert(rig.weapon_grip==previous)
pickup.native_weapon_grip({},source,'bow-04',true)
assert(rig.weapon_grip.side=='l' and rig.weapon_grip.fingers.index_01_l.x==.8 and rig.weapon.fits==4)
''')
assert "or is_weapon=='melee' then" in s
assert "and 'melee' or true" in s
l.execute('''
bind_visual=function() return {set_location_offset=function() end} end
rotate_motion=function() end
rig.support_handle={-22,3}
local left=rig.hand_driver
left.palm_index='index_01_l';left.palm_pinky='pinky_01_l'
left.fingers={}
for _,f in ipairs({'index','middle','ring','pinky','thumb'}) do
    for i=1,3 do
        local name=f..'_0'..i..'_l'
        table.insert(left.fingers,{bone={to_string=function()return name end}})
    end
end
local distance=30
pickup.raw_palm=function()return engine_vec(distance,0,-12)end
local fingertip=3
native.GetSocketLocation=function(_,bone)assert(bone=='middle_03_l');return engine_vec(fingertip,1,-11) end
pickup.native_weapon_grip({},source,'sword2',false)
assert(not rig.weapon_grip.support)
distance=3;state.ticks=35;montage={}
pickup.native_weapon_grip({},source,'sword2',false)
assert(not rig.weapon_grip.support)
state.ticks=50;montage=nil
pickup.native_weapon_grip({},source,'sword2',false)
assert(not rig.weapon_grip.support)
fingertip=-1;state.ticks=65
pickup.native_weapon_grip({},source,'sword2',false)
local support=assert(rig.weapon_grip.support)
assert(support.wrist_rotation.yaw==2 and support.fingers.thumb_03_l.x==.8)
assert(support.palm_in_weapon.x==3 and support.palm_in_weapon.z==-12)
''')
print('PASS: native pose cached, tracked wrist alignment refreshed on child mesh, melee uses separate anchor')

