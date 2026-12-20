from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
assert(Core.grip_family('BP_ItFo_Apple_World_C')=='round_food')
assert(Core.grip_family('BP_ItFo_Apple_Visual_C')=='round_food')
assert(Core.grip_family('BP_ItFo_Carrot_World_C')=='long_food')
assert(Core.grip_family('BP_ItFo_Soup_Visual_C')=='bowl')
assert(Core.grip_family('BP_ItMi_Joint_01_Visual_C')=='cigarette')
assert(Core.grip_family('BP_ItFo_SeaforestBrew_Visual_C')=='bottle')
assert(Core.grip_family('BP_UnknownThing_C')=='unclassified')
assert(Core.grip_family('BP_ItWr_Map_World_Visual_C')=='book_paper')
assert(Core.grip_family('BP_ItWr_Map_World_World_C')=='book_paper')
for id,kind in pairs({ItMi_Stuff_Plate_01='bowl',ItMi_Stuff_Mug_01='cup',
 ItMi_Stuff_Cup_01='cup',ItMi_Stuff_Cup_02='cup',ItFo_Cheese='wide_food',ItFo_Loaf='wide_food',
 ItMi_Alchemy_Flask='bottle',ItMi_Inscription_Parchment='book_paper',ItFo_Potato='round_food',
 ItMi_Stuff_Brush='tool'}) do
 for _,suffix in ipairs({'_World_C','_Visual_C'}) do assert(Core.grip_family('BP_'..id..suffix)==kind) end
end
pickup={};state={};live=function(x) return type(x)=='table' end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
StructObject={new=function() return {} end};json={dump_file=function() end}
actor={position={X=200,Y=-100,Z=30},RootComponent={}}
function actor:get_class() return {get_full_name=function() return 'BP_ItFo_Apple_Visual_C' end} end
function actor:K2_GetComponentsByClass() return {mesh} end
function actor:K2_SetActorRotation(r) self.rotation=r end
function actor:K2_GetActorLocation() return self.position end
function actor:K2_SetActorLocation(p) self.position=p end
function actor:GetActorBounds() error('must not use actor interaction bounds') end
mesh={StaticMesh={GetBounds=function() return {Origin={X=3,Y=0,Z=0},BoxExtent={X=3,Y=3,Z=4}} end,
get_full_name=function() return 'apple_mesh' end},K2_GetComponentToWorld=function() return actor.position end}
actor.RootComponent.K2_GetComponentToWorld=function() return {Rotation={X=0,Y=0,Z=0,W=1}} end
obj={GetSocketLocation=function(_,bone)
 if bone=='wrist' then return {X=0,Y=0,Z=0} end
 if bone=='index' then return {X=10,Y=2,Z=0} end
 return {X=10,Y=-2,Z=0}
end,GetSocketTransform=function() return {Rotation={X=0,Y=0,Z=0,W=1}} end}
km={Quat_Rotator=function(_,q) return q end,TransformDirection=function(_,tr,v) return v end,
TransformLocation=function(_,tr,v) return {X=tr.X+v.X,Y=tr.Y+v.Y,Z=tr.Z+v.Z} end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
driver={wrist='wrist',palm_index='index',palm_pinky='pinky'}
''')
l.execute(s[s.index('pickup.grips={'):s.index('function pickup.flip_joint(')])
l.execute('''
assert(pickup.item_grip(actor,obj,driver,'r'))
local a={X=actor.position.X,Y=actor.position.Y,Z=actor.position.Z}
actor.position={X=-500,Y=300,Z=400}
assert(pickup.item_grip(actor,obj,driver,'r'))
assert(math.abs(actor.position.X-a.X)<.0001 and math.abs(actor.position.Z-a.Z)<.0001)
assert(state.item_grip_r==pickup.grips.round_food)
assert(pickup.grips.bowl.index<pickup.grips.bottle.index)
-- Off-centre belt pivot, local -X axis pointing upward at the original belt.
-- During this translation test TransformLocation is identity + actor translation.
local worn={}
local source={K2_GetComponentToWorld=function() return worn end}
mesh.StaticMesh.GetBounds=function() return {Origin={X=61,Y=-20,Z=32},BoxExtent={X=10,Y=14,Z=4}} end
km.TransformDirection=function(_,tr,v)
 if tr==worn then return {X=v.Y,Y=v.Z,Z=-v.X} end
 return v
end
for _,side in ipairs({'r','l'}) do
 assert(pickup.item_grip(actor,obj,driver,side,source))
 local pos=actor.position
 assert(math.abs(pos.X+61-6.5-7.8)<.00001)
 assert(math.abs(pos.Y-20)<.00001 and math.abs(math.abs(pos.Z+32)-1.5)<.00001)
 assert(state['item_grip_'..side]==pickup.grips.belt_pouch)
end
''')
print('PASS: exact visual/world family mapping, potion exception, geometry-only placement, repeatability, distinct finger profiles')
