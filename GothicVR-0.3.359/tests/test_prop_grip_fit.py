"""Check prop placement in the normal application method with dissimilar root/mesh pivots."""
from pathlib import Path
from lupa import LuaRuntime

scripts=Path(__file__).resolve().parents[1]/'scripts'
main=(scripts/'gothic_vr.lua').read_text('utf-8')
lua=LuaRuntime()
lua.globals().Core=lua.execute(main)
lua.globals().Fit=lua.execute((scripts/'gothic_grip_fit.lua').read_text('utf-8'))
lua.globals().catalog=lua.execute((scripts/'gothic_grip_catalog.lua').read_text('utf-8'))
lua.execute("""
local function vec(x,y,z)return {x=x,y=y,z=z}end
local function ue(p)return {X=p.x,Y=p.y,Z=p.z}end
local function uq(q)return {X=q.x,Y=q.y,Z=q.z,W=q.w}end
local function turn(deg)local a=math.rad(deg)/2;return {x=0,y=0,z=math.sin(a),w=math.cos(a)}end
local function add(a,b)return vec(a.x+b.x,a.y+b.y,a.z+b.z)end
function diagnostic_vec(p)return vec(p.X,p.Y,p.Z)end
function engine_vec(x,y,z)return ue(vec(x,y,z))end
function live(a)return type(a)=='table'end
local meshname='StaticMesh /Game/QA/Hammer.Hammer'
local palm=turn(38);local wrist=vec(13,29,7)
local left=turn(-40)
local pose={position=vec(2,-1,4),rotation=turn(62)}
local closed={index=.61,thumb=.8,middle=.91,ring=.7,pinky=.2}
local row={id='ItMi_Hammer',family='tool',fingers=closed,mesh=meshname,right=pose}
pickup={prop_fit=Fit,prop_grips=Fit.index({itmi_hammer=row}),grips={tool=closed}}
state={};StructObject={new=function()return {}end};json={dump_file=function(_,r)report=r end}
local km={Quat_Rotator=function(_,q)return q end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
function km:InverseTransformDirection(tr,v)
 local q=tr.Rotation
 return ue(Core.rotate_by_quat({x=-q.X,y=-q.Y,z=-q.Z,w=q.W},diagnostic_vec(v)))
end
function km:TransformLocation(tr,v)
 local q=tr.Rotation
 return ue(add(tr.loc,Core.rotate_by_quat({x=q.X,y=q.Y,z=q.Z,w=q.W},diagnostic_vec(v))))
end
hand={GetSocketTransform=function()return {Rotation=uq(palm)}end}
function hand:GetSocketLocation(b)
 local off=b=='i' and vec(7,2,0) or b=='p' and vec(7,-2,0) or vec(0,0,0)
 return ue(add(wrist,Core.rotate_by_quat(palm,off)))
end
driver={wrist='w',palm_index='i',palm_pinky='p'}
function actor_with_pivot(pivot,angle)
 local actor={p=vec(-38,71,2),q=turn(-56),RootComponent={}}
 local mesh={StaticMesh={
   get_full_name=function()return meshname end,
   GetBounds=function()return {Origin=ue(vec(4,0,-2)),BoxExtent=ue(vec(11,2,1))}end}}
 function mesh:K2_GetComponentScale()return ue(vec(1,1,1))end
 function mesh:K2_GetComponentLocation()return ue(add(actor.p,Core.rotate_by_quat(actor.q,pivot)))end
 function mesh:K2_GetComponentToWorld()return {loc=diagnostic_vec(mesh:K2_GetComponentLocation()),Rotation=uq(Core.quat_mul(actor.q,turn(angle)))}end
 function actor.RootComponent:K2_GetComponentToWorld()return {Rotation=uq(actor.q)}end
 function actor:K2_SetActorRotation(q)self.q={x=q.X,y=q.Y,z=q.Z,w=q.W}end
 function actor:K2_SetActorLocation(p)self.p=diagnostic_vec(p)end
 function actor:K2_GetActorLocation()return ue(self.p)end
 function actor:K2_GetComponentsByClass()return {mesh}end
 function actor:get_class()return {get_full_name=function()return 'BP_ItMi_Hammer_World_C' end}end
 return actor,mesh
end
function check()
 for _,route in ipairs({'inventory','world'}) do
  local a,m=actor_with_pivot(route=='world' and vec(-6,11,4) or vec(8,-3,2),route=='world' and 11 or -32)
  assert(pickup.apply_item_grip(a,hand,driver,'r',route=='inventory' and 'ItMi_Hammer' or nil,route))
  assert(Core.distance(diagnostic_vec(m:K2_GetComponentLocation()),add(wrist,Core.rotate_by_quat(palm,pose.position)))<.00001)
  local q=m:K2_GetComponentToWorld().Rotation;assert(math.abs(q.Z-turn(100).z)<.00001)
  assert(report.source=='observed_mesh_to_wrist' and report.route==route and state.item_grip_r==closed and state.prop_pose_r)
  assert(pickup.apply_item_grip(a,hand,driver,'l','ItMi_Hammer',route))
  assert(report.source=='profile_geometry' and report.side=='l' and report.clearance_cm>0)
 end
 local a=actor_with_pivot(vec(0,0,0),0)
 for _,id in ipairs({'ItMw_1H_Torch','ItMi_Lute','ItAr_Rune_Fire','ItAr_Scroll_Fire','ItWr_Map_World','ItMi_Joint_01'}) do
  assert(not pickup.catalog_grip(a,hand,driver,'r',id,'world'))
 end
 assert(Fit.by_mesh(Fit.index({a=row,b=row}),meshname)==false)
 local indexed=Fit.index({itmi_hammer=row,aliases={bp_special_c='itmi_hammer'}})
 assert(Fit.resolve(indexed,nil,'BlueprintGeneratedClass /Game/QA/Special.BP_Special_C')==row)
 assert(Fit.resolve(indexed,'ItMi_Other','BP_ItMi_Hammer_Visual_C')==nil)
 local ambiguous=Fit.index({protected={itai_protected=true},itmi_hammer=row,
     aliases={bp_itai_protected_world_c='itmi_hammer',bp_some_skin_c='itai_protected'}})
 local _,_,blocked=Fit.resolve(ambiguous,'ItAI_Protected','BP_ItMi_Hammer_World_C');assert(blocked)
 _,_,blocked=Fit.resolve(ambiguous,nil,'BP_ItAI_Protected_World_C');assert(blocked)
 _,_,blocked=Fit.resolve(ambiguous,nil,'BP_Some_Skin_C');assert(blocked)
 assert(not Fit.special('itwr_map_oldcamp','book_paper'))
 for _,family in ipairs({'book_paper','bowl','fold','disk','pelt'}) do
  local axis,aim,anchor,size,roll,roll_aim=Fit.geometry({family=family},vec(2,8,.2),vec(1,1,1))
  assert(aim=='normal' and roll_aim=='forward')
  for _,sign in ipairs({-1,1}) do
   local normal,forward=vec(0,0,sign),vec(0,1,0)
   local rotation=Fit.orient(Core,turn(35),axis,normal,roll,forward)
   assert(Core.distance(Core.rotate_by_quat(rotation,axis),normal)<.00001)
   assert(Core.distance(Core.rotate_by_quat(rotation,roll),forward)<.00001)
  end
 end
 assert(Fit.fingers(closed,1).middle>Fit.fingers(closed,8).middle)
 pickup.prop_grips=Fit.index(catalog)
 for _,side in ipairs({'l','r'}) do
  local mirror=side=='r' and 1 or -1
  local palm_up={GetSocketTransform=function()return {Rotation=uq(turn(0))}end}
  function palm_up:GetSocketLocation(b)
   return ue(add(wrist,b=='i' and vec(2*mirror,7,0) or b=='p' and vec(-2*mirror,7,0) or vec(0,0,0)))
  end
  for _,route in ipairs({'inventory','world'}) do
   local pivot=route=='world' and vec(-.029021,.120035,-3.477544) or vec(0,0,0)
   local bowl,part=actor_with_pivot(pivot,0)
   function bowl:get_class()return {get_full_name=function()return 'BP_ItFo_Soup_World_C' end}end
   function part.StaticMesh:get_full_name()return 'StaticMesh /Game/Assets/Items/Food/SM_ItFo_Soup.SM_ItFo_Soup' end
   function part:DoesSocketExist(socket)return socket=='Bottom' end
   function part:GetSocketLocation(socket)assert(socket=='Bottom');return self:K2_GetComponentLocation()end
   assert(pickup.apply_item_grip(bowl,palm_up,driver,side,route=='inventory' and 'ItFo_Soup' or nil,route))
   assert(report.source=='soup_bottom_socket' and report.route==route and report.side==side)
   assert(Core.distance(diagnostic_vec(part:GetSocketLocation('Bottom')),add(wrist,vec(0,.64*7,.45)))<.00001)
   local q=part:K2_GetComponentToWorld().Rotation
   assert(Core.distance(Core.rotate_by_quat({x=q.X,y=q.Y,z=q.Z,w=q.W},vec(0,0,1)),vec(0,0,1))<.00001)
   local fingers=state['item_grip_'..side];assert(fingers.thumb>.5 and fingers.pinky>fingers.index)
  end
 end
 assert(not Fit.soup_bottom('ItFo_Rice','StaticMesh /Game/Assets/Items/Food/SM_ItFo_Rice.SM_ItFo_Rice'))
 for id,side in pairs({itai_foodbag='l',itai_orebag='r',itai_box='r',itai_plank='r'}) do
     local row=catalog[id]
     local native=row[side=='l' and 'left' or 'right']
     local opposite=side=='l' and 'r' or 'l'
     pickup.grips[row.family]=closed
     local cargo,component=actor_with_pivot(vec(11,-7,5),27)
     function component.StaticMesh:get_full_name()return 'StaticMesh '..row.mesh end
     assert(pickup.apply_item_grip(cargo,hand,driver,side,id,'world'))
     assert(report.source=='observed_mesh_to_wrist' and report.side==side and report.item==id)
     local target=add(wrist,Core.rotate_by_quat(palm,native.position))
     assert(Core.distance(diagnostic_vec(component:K2_GetComponentLocation()),target)<.00001)
     assert(pickup.apply_item_grip(cargo,hand,driver,opposite,id,'world'))
     assert(report.source=='profile_geometry')
     function component.StaticMesh:get_full_name()return 'StaticMesh /Game/QA/Different' end
     assert(pickup.apply_item_grip(cargo,hand,driver,side,id,'inventory'))
     assert(report.source=='profile_geometry')
 end
 assert(not Fit.by_mesh(pickup.prop_grips,catalog.itai_box.mesh))
 assert(not Fit.by_mesh(pickup.prop_grips,catalog.itai_plank.mesh))
 assert(not catalog.itai_boxmidhigh.right and not catalog.itai_plankfromwall.right)
 local function support(row,ext)
     local axis,aim,anchor=Fit.geometry(row,ext,vec(1,1,1))
     return axis,aim,anchor
 end
 local plane,pa,edge=support(catalog.itai_plank,vec(85,11,2))
 assert(plane.z==1 and pa=='normal' and edge.y<-.7 and edge.x==0)
 local bx,ba,rim=support(catalog.itai_box,vec(33,22,19))
 assert(bx.z==1 and ba=='normal' and rim.y<-.6)
 local stem,sa,middle=support(catalog.itai_brushwood,vec(8,45,9))
 assert(stem.y==1 and sa=='forward' and math.abs(middle.y)<.2)
 local generic,prop=actor_with_pivot(vec(1,5,8),17)
 function generic:get_class()return {get_full_name=function()return 'BP_UnknownPickup_World_C' end}end
 function prop.StaticMesh:get_full_name()return 'StaticMesh /Game/Assets/Environment/General/Food/SM_Sausage_Single.SM_Sausage_Single' end
 pickup.grips.long_food=closed
 assert(pickup.apply_item_grip(generic,hand,driver,'l',nil,'world'))
 assert(report.item=='itfo_sausage' and report.source=='profile_geometry' and report.family=='long_food')
 assert(not pickup.catalog_grip(generic,hand,driver,'l','ItMi_Lute','world'))
 local a,m=actor_with_pivot(vec(1,3,2),10)
 local owner=actor_with_pivot(vec(0,0,0),0)
 local body={AttachChildren={m},DoesSocketExist=function()return true end,GetSocketTransform=function()return {Rotation=uq(turn(0))}end}
 local active=false
 function body:GetAnimInstance() return {GetCurrentActiveMontage=function()return active and {} or nil end} end
 m.AttachParent=body;m.AttachSocketName={to_string=function()return 'hand_socket_r' end}
 function m:GetOwner() return owner end
 function m:IsVisible() return true end
 function m:K2_GetComponentToWorld()return {Translation=ue(vec(2,3,4)),Rotation=uq(turn(13))}end
 function km:InverseTransformLocation(t,p)return p end
 rig={owned={}};pickup.l={};pickup.r={}
 local function sample()
     return pickup.observe_prop_attachment(a,{source=body,wrist='hand_r'},'r',meshname,'itmi_hammer',km)
 end
 assert(sample().position.z==4)
 local tracked=actor_with_pivot(vec(-3,-6,4),25)
 local d={source=body,wrist=driver.wrist,palm_index=driver.palm_index,palm_pinky=driver.palm_pinky}
 assert(pickup.apply_item_grip(tracked,hand,d,'r','ItMi_Hammer','world'))
 assert(report.source=='live_attached_mesh_to_wrist' and report.measured_native)
 active=true;assert(sample()==nil);active=false
 m.AttachSocketName.to_string=function()return 'pelvis' end;assert(sample()==nil)
 m.AttachSocketName.to_string=function()return 'hand_socket_l' end;assert(sample()==nil)
 m.AttachSocketName.to_string=function()return 'hand_socket_r' end
 function m:GetOwner()return a end;assert(sample()==nil)
 assert(catalog.itms_remedy.family=='jar' and catalog.itmi_smith_swordrawhot.family=='bar_stock')
 assert(catalog.itmi_stuff_mug_01.family=='handle_cup' and catalog.itmi_stuff_cup_01.family=='cup')
 for _,id in ipairs({'remi_smith_1h_axe_01','flameberry_01_empty','itmi_alchemy_quicksilver_01',
     'itmi_alchemy_ink','itmi_alchemy_syranoil_01','itms_scroll_oldrecipe','itmi_smith_1h_axe_01'}) do
     assert(catalog.protected[id] and not catalog[id],id)
 end
 for _,route in ipairs({'inventory','world'}) do
  local a=actor_with_pivot(vec(-7,4,19),-48)
  assert(pickup.apply_item_grip(a,hand,driver,'l',route=='inventory' and 'ItMi_Hammer' or nil,route))
  assert(report.family==catalog.itmi_hammer.family and state.item_grip_l.index>0)
 end
end
""")
lua.execute(main[main.index('function pickup.observe_prop_attachment('):main.index('function pickup.flip_joint(')])
lua.execute("check()")
assert "pickup.apply_item_grip(actor,obj,driver,side,id,'inventory')" in main
assert "pickup.apply_item_grip(best,obj,driver,side,grip_id,'world')" in main
print('PASS: exact definition and world class, two independent pivots, measured wrist pose, left geometry, fingers, protected items')
