"""Lifecycle tests; mocks do not prove Unreal reflection/VR rendering compatibility."""
from test_prototype import lua, source

lua.execute('''
callbacks.reset()
created={}; actors={}; motions={}; broken=false
StructObject={new=function() return {unreal_vector=true} end}
local function mesh(asset)
 return {StaticMesh=asset,bOwnerNoSee=false,bHiddenInGame=false,bVisible=true,
 SetOwnerNoSee=function(s,v) s.bOwnerNoSee=v end,
 SetHiddenInGame=function(s,v) s.bHiddenInGame=v end,
 SetVisibility=function(s,v) s.bVisible=v end,
 SetMobility=function() end,
 SetCollisionEnabled=function(s,v) s.collision=v end,
 SetGenerateOverlapEvents=function(s,v) s.overlap=v end,
 SetStaticMesh=function(s,v) if broken then error('injected failure') end;s.StaticMesh=v;return true end,
 CopyPoseFromSkeletalComponent=function(s,src) assert(src==test_mesh);s.copies=(s.copies or 0)+1 end,
 SetSkinnedAssetAndUpdate=function(s,v,reinit) assert(reinit==true);s.SkeletalMesh=v end,
 SetComponentTickEnabled=function(s,v) s.tick=v end,
 K2_SetWorldTransform=function(s,t,sweep,hit,teleport)
  assert(sweep==false and hit and teleport==true)
  s.placement=t.location end,
 SetWorldScale3D=function(s,v) assert(v.unreal_vector,'Expected Unreal FVector');s.scale=v end,
 K2_GetComponentScale=function() return {X=1,Y=1,Z=1,unreal_vector=true} end,
 GetNumMaterials=function() return 1 end,GetMaterial=function() return 'material' end,
 SetMaterial=function(s,i,v) s.material=v end,
 K2_DestroyComponent=function(s) s.dead=true end}
end
weapon1=mesh({}); weapon2=mesh({}); selected=weapon1; ambiguous=false
weapon1.is_a=function(_,cls) return cls:find('StaticMeshComponent',1,true)~=nil end
weapon2.is_a=weapon1.is_a
local visual={K2_GetComponentsByClass=function(_,cls)
 if cls:match('%.MeshComponent$') or cls:find('StaticMeshComponent',1,true) then
   if ambiguous then return {weapon1,weapon2} end
   return {selected}
 end
 return {} end}
local pawn=uevr.api:get_local_pawn(0)
pawn.K2_GetActorRotation=function() return {Pitch=0,Yaw=0,Roll=0} end
pawn.GetCarryComponent=function() return {GetItemVisual=function() if selected then return visual end end} end
pawn.K2_GetComponentsByClass=function()
 local result={test_mesh};for _,obj in ipairs(created) do if not obj.dead then result[#result+1]=obj end end
 return result end
local km={MakeTransform=function(_,loc,rot,scale) assert(scale.unreal_vector);return {location=loc} end}
local statics={BeginDeferredActorSpawnFromClass=function(_,context,cls,transform,collision,owner)
 assert(context==pawn and owner==nil)
 local actor={SetActorHiddenInGame=function(s,v) s.hidden=v end,
 SetActorEnableCollision=function(s,v) s.collision=v end,
 K2_DestroyActor=function(s)
  s.dead=true;for _,component in ipairs(created) do if component.owner==s then component.dead=true end end
 end}
 actors[#actors+1]=actor;return actor end,
 FinishSpawningActor=function(_,actor) return actor end}
uevr.api.find_uobject=function(_,name)
 if name=='Class /Script/Engine.GameplayStatics' then return {get_class_default_object=function() return statics end} end
 if name=='Class /Script/Engine.KismetMathLibrary' then return {get_class_default_object=function() return km end} end
 return name end
uevr.api.add_component_by_class=function(_,owner)
 assert(owner~=pawn and owner.hidden==false and owner.collision==false)
 local obj=mesh();obj.owner=owner
 if owner.RootComponent then obj.AttachParent=owner.RootComponent else owner.RootComponent=obj end
 created[#created+1]=obj;return obj end
UEVR_UObjectHook.exists=function(obj) return not obj.dead end
UEVR_UObjectHook.get_or_add_motion_controller_state=function(obj)
 if not motions[obj] then motions[obj]={
 set_hand=function(s,v) s.hand=v end,set_permanent=function(s,v) s.permanent=v end,
 set_location_offset=function(s,v) s.offset=v end,set_rotation_offset=function(s,v) s.rotation=v end} end
 return motions[obj] end
function toggle(label,value)
 imgui.checkbox=function(name,current) return name==label, name==label and value or current end
 -- false values need an explicit branch, not Lua's and/or idiom.
 imgui.checkbox=function(name,current) if name==label then return true,value end;return false,current end
 callbacks.ui()
 imgui.checkbox=function(_,current) return false,current end
end
function live_count() local n=0;for _,v in ipairs(created) do if not v.dead then n=n+1 end end;return n end
''')
lua.execute(source)
lua.execute("local old=imgui.button;imgui.button=function(label) return label==\'Дополнительные настройки и диагностика\' end;callbacks.ui();imgui.button=old")
lua.execute('''
toggle('Вид от первого лица (экспериментальный)',true)
toggle('Проверочные кисти на контроллерах',true)
toggle('Визуальная привязка предмета к VR-руке',true)
callbacks.tick(nil,0.6)
assert(live_count()==3)
assert(motions[created[1]].hand==0 and motions[created[2]].hand==1)
assert(weapon1.bHiddenInGame and not created[3].bHiddenInGame)
for _,obj in ipairs(created) do
 assert(not obj.bOwnerNoSee and not obj.bHiddenInGame and obj.collision==0 and obj.overlap==false)
end
assert(test_mesh.bHiddenInGame) -- body hidden, copies excluded
assert(created[3].material=='material')
local q=motions[created[3]].rotation
local pitch=math.deg(math.asin(2*(q.w*q.y-q.z*q.x)))
local roll=math.deg(math.atan(2*(q.w*q.x+q.y*q.z),1-2*(q.x*q.x+q.y*q.y)))
local yaw=math.deg(math.atan(2*(q.w*q.z+q.x*q.y),1-2*(q.y*q.y+q.z*q.z)))
assert(math.abs(roll-18.125)<0.001 and math.abs(pitch+6.750)<0.001 and math.abs(yaw-18)<0.001)
toggle('Предмет в левой руке',true);callbacks.tick(nil,0.01)
assert(motions[created[3]].hand==0)
selected=weapon2;callbacks.tick(nil,0.01)
assert(created[3].dead and not weapon1.bHiddenInGame and weapon2.bHiddenInGame)
assert(live_count()==3)
selected=nil;callbacks.tick(nil,0.01)
assert(not weapon2.bHiddenInGame and live_count()==2)
selected=weapon1;ambiguous=true;callbacks.tick(nil,0.01)
assert(live_count()==2 and not weapon1.bHiddenInGame)
ambiguous=false;callbacks.tick(nil,0.01);assert(live_count()==3)
active=false;callbacks.tick(nil,0.01)
assert(live_count()==0 and not weapon1.bHiddenInGame)
for _,actor in ipairs(actors) do assert(actor.dead) end -- independent actors cleaned too
active=true;callbacks.tick(nil,0.01);assert(live_count()==3)
available=false;callbacks.tick(nil,0.01);assert(live_count()==3) -- engine owns the unloading world
available=true;callbacks.tick(nil,0.01);assert(live_count()==3)
toggle('Проверочные кисти на контроллерах',false);callbacks.tick(nil,0.6)
assert(live_count()==1)
toggle('Визуальная привязка предмета к VR-руке',false);callbacks.tick(nil,0.01)
assert(live_count()==0 and not weapon1.bHiddenInGame)
broken=true;toggle('Проверочные кисти на контроллерах',true);callbacks.tick(nil,0.01)
assert(live_count()==0)
local count=#created;callbacks.tick(nil,0.01);assert(#created==count) -- no retry storm
local p={};local r={};callbacks.view(nil,0,100,p,r);assert(p.z==369) -- rig error preserves camera
broken=false;toggle('Проверочные кисти на контроллерах',true);callbacks.tick(nil,0.01)
assert(live_count()==2)
callbacks.reset();assert(live_count()==0 and not test_mesh.bHiddenInGame)
test_mesh.GetNumBones=function() return 1 end
local head={to_string=function() return 'Head' end}
test_mesh.GetBoneName=function() return head end
test_mesh.IsBoneHiddenByName=function(s) return s.head_hidden or false end
test_mesh.HideBoneByName=function(s,b,physics) assert(physics==0);s.head_hidden=true end
test_mesh.UnHideBoneByName=function(s) s.head_hidden=false end
toggle('Вид от первого лица (экспериментальный)',true)
toggle('Проверочные кисти на контроллерах',false)
toggle('Показывать тело, скрывать только голову',true)
callbacks.tick(nil,0.6)
assert(test_mesh.head_hidden and not test_mesh.bHiddenInGame and not test_mesh.bOwnerNoSee)
toggle('Показывать тело, скрывать только голову',false);callbacks.tick(nil,0.6)
assert(not test_mesh.head_hidden and test_mesh.bHiddenInGame)
toggle('Показывать тело, скрывать только голову',true);callbacks.tick(nil,0.6)
callbacks.reset();assert(not test_mesh.head_hidden and not test_mesh.bHiddenInGame)
test_mesh.head_hidden=true
toggle('Вид от первого лица (экспериментальный)',true);callbacks.tick(nil,0.6)
callbacks.reset();assert(test_mesh.head_hidden) -- pre-existing hidden bone stays hidden
''')
print('PASS: rig lifecycle, visibility isolation, controller binding, weapon switch/holster, ambiguity, failure cleanup, camera isolation, reset.')
lua.execute('''
local names={'Root','hand_l','hand_r'}
test_mesh.GetNumBones=function() return 3 end
test_mesh.GetBoneName=function(_,i) return {to_string=function() return names[i+1] end} end
test_mesh.SkeletalMesh={}
test_mesh.GetNumMaterials=function() return 1 end
test_mesh.GetMaterial=function() return 'body-material' end
test_mesh.K2_GetComponentScale=function() return {X=1,Y=1,Z=1,unreal_vector=true} end
toggle('Вид от первого лица (экспериментальный)',true)
toggle('Тест: обычная копия скелета без VR-привязки',true)
callbacks.tick(nil,0.01)
assert(live_count()==1)
local clone=created[#created]
assert(clone.SkeletalMesh==test_mesh.SkeletalMesh and clone.tick==false)
assert(clone.placement and clone.placement.X==220 and clone.placement.Y==290 and clone.placement.Z==300)
assert(motions[clone]==nil and clone.bVisible and not clone.bHiddenInGame)
callbacks.tick(nil,0.01);assert(live_count()==1)
toggle('Тестовая копия: Poseable без обработки костей',true)
callbacks.tick(nil,0.01)
assert(clone.dead and live_count()==2) -- scene root + poseable mesh
local pose_clone=created[#created]
assert(pose_clone.SkeletalMesh==test_mesh.SkeletalMesh and pose_clone.tick==false)
assert(pose_clone.AttachParent==pose_clone.owner.RootComponent)
assert(pose_clone.AttachParent.placement.X==220)
assert(motions[pose_clone]==nil and motions[pose_clone.AttachParent]==nil)
toggle('Тестовая копия: следовать за левой рукой (масштаб 25%)',true)
callbacks.tick(nil,0.01)
assert(pose_clone.dead and live_count()==2)
local moving_clone=created[#created]
assert(moving_clone.scale.X==0.25 and moving_clone.scale.Y==0.25 and moving_clone.scale.Z==0.25)
assert(motions[moving_clone]==nil and motions[moving_clone.AttachParent].hand==0)
assert(moving_clone.copies==nil)
toggle('Тест: скопировать позу на движущуюся фигурку',true)
callbacks.tick(nil,0.01);callbacks.tick(nil,0.01)
local posed=created[#created]
assert(moving_clone.dead and posed.copies==1 and motions[posed.AttachParent].hand==0)
toggle('Тест: совместить левое запястье с контроллером',true)
toggle('Тест: масштаб героя 1:1 при совмещении запястья',true)
callbacks.tick(nil,0.01)
local full=created[#created]
assert(posed.dead and full.scale.X==1 and full.scale.Y==1 and full.scale.Z==1)
assert(motions[full.AttachParent].hand==0)
toggle('Тест: оставить только левую кисть 1:1',true)
callbacks.tick(nil,0.01)
local isolated=created[#created]
assert(full.dead and isolated.scale.X==0.001 and isolated.BoundsScale==1000)
assert(motions[isolated.AttachParent].hand==0)
toggle('Правая кисть 1:1',true)
callbacks.tick(nil,0.01)
local right=created[#created]
assert(not isolated.dead and right~=isolated and motions[right.AttachParent].hand==1)
assert(right.SkeletalMesh==test_mesh.SkeletalMesh and right.copies==1)
selected=weapon1
toggle('Предмет в левой руке',false)
toggle('Визуальная привязка предмета к VR-руке',true)
callbacks.tick(nil,0.01)
local blade=created[#created]
assert(blade~=right and motions[blade].hand==1 and weapon1.bHiddenInGame)
selected=nil
callbacks.tick(nil,0.01)
assert(blade.dead and not weapon1.bHiddenInGame and not right.dead and not isolated.dead)
selected=weapon1;broken=true
callbacks.tick(nil,0.01);callbacks.tick(nil,0.01)
assert(not right.dead and not isolated.dead and live_count()==4 and not weapon1.bHiddenInGame)
broken=false
toggle('Визуальная привязка предмета к VR-руке',false)
toggle('Правая кисть 1:1',false)
callbacks.tick(nil,0.01)
assert(right.dead and not isolated.dead and live_count()==2)
toggle('Тест: обычная копия скелета без VR-привязки',false)
callbacks.tick(nil,0.01);assert(live_count()==0)
local previous_find=uevr.api.find_uobject
uevr.api.find_uobject=function(api,name)
 if name=='Function /Script/Engine.SkinnedMeshComponent.SetSkinnedAssetAndUpdate' then return nil end
 return previous_find(api,name) end
local before=#actors
toggle('Тест: обычная копия скелета без VR-привязки',true)
callbacks.tick(nil,0.01)
assert(#actors==before and live_count()==0) -- preflight rejects before creating any actor
uevr.api.find_uobject=previous_find
callbacks.reset()
''')
print('PASS: confirmed mesh setter, isolated clone lifecycle, no controller binding, missing API aborts before spawn.')
