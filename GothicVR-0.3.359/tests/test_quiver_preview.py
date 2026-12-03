"""Exercise one cosmetic arrow across carry, draw, release and another pickup."""
from pathlib import Path

from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute('''
live=function(v) return type(v)=="table" end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
local identity={X=0,Y=0,Z=0,W=1}
local km={
    MakeTransform=function(_,p,r,s) return {Translation=p,Rotation=identity,Scale3D=s} end,
    FindLookAtRotation=function() return {} end, Quat_Rotator=function() return {} end,
    TransformLocation=function(_,t,p) return engine_vec(t.Translation.X+p.X,t.Translation.Y+p.Y,t.Translation.Z+p.Z) end
}
local no_op=function() end
mesh={GetBounds=function() return {BoxExtent=engine_vec(30,1,1),Origin=engine_vec(8,0,0)} end}
node={SetVisibility=function(self,yes) self.visible=yes end,
    SetMobility=no_op,SetCollisionEnabled=function(_,v) assert(v==0) end,SetGenerateOverlapEvents=no_op,
    bCastHiddenShadow=true,SetCastShadow=function(self,on) self.shadow=on;self.shadow_writes=(self.shadow_writes or 0)+1 end,
    SetOwnerNoSee=no_op,SetStaticMesh=function(_,m) return m==mesh end,
    K2_AttachToComponent=function(self,parent) self.parent=parent end,SetHiddenInGame=no_op,
    K2_SetWorldTransform=function(self,t) self.position=t.Translation end}
local wrist={GetSocketLocation=function(_,bone) return engine_vec(bone=='index' and 14 or 2,5,10) end}
local left={GetSocketLocation=function() return engine_vec(50,5,10) end}
rig={right_driver={obj=wrist,wrist='wrist',palm_index='index'},hand_driver={wrist='wrist'},clone=left,
    owned={[wrist]={}}}
created=0;fetches=0
uevr={api={find_uobject=function(_,name)
    if name:find('BlueprintGeneratedClass',1,true) then return nil end
    return {get_class_default_object=function() return km end}
end, add_component_by_class=function() created=created+1;return node end}}
StructObject={new=function() return {} end}
state={bow_active=true}
pickup={bow={carried=true},bow_component=function() return nil end,
    ember_asset=function(_,path) assert(path:find('SM_itAm_Arrow_02',1,true));fetches=fetches+1;return mesh end}
''')
lua.execute(source[source.index('function pickup.bow_aim_point('):source.index('function pickup.bow_grab(')])
lua.execute('''
pickup.quiver_preview()
assert(created==1 and fetches==1 and node.visible and node.parent==rig.right_driver.obj)
assert(node.shadow and not node.bCastHiddenShadow)
assert(node.position.X==36 and node.position.Y==5) -- tail at (14,5,10)
pickup.bow.active=true
for i=1,90 do pickup.quiver_preview() end
pickup.bow.carried=false;pickup.quiver_preview();assert(not node.visible)
pickup.bow.carried=true;pickup.quiver_preview();assert(node.visible)
assert(created==1 and fetches==1 and node.shadow_writes==1)
local rd=rig.right_driver
rd.fingers={{finger='thumb',segment=3,bone='thumb-tip'},{finger='index',segment=3,bone='finger-tip'}}
rd.obj.GetSocketLocation=function(_,name)
    if name=='thumb-tip' then return engine_vec(10,20,28) end
    if name=='finger-tip' then return engine_vec(14,24,32) end
    return engine_vec(0,0,0)
end
local pinch=pickup.bow_pinch(rd)
assert(pinch.X==12 and pinch.Y==22 and pinch.Z==30)
rig.bow_pose=true
local moving=engine_vec(-40,0,0)
rig.weapon={K2_GetComponentToWorld=function() return {Translation=engine_vec(100,0,0)} end,
    GetSocketLocation=function() return moving end}
pickup.bow.visual=rig.weapon;pickup.bow.guide_rest={x=2,y=1,z=3}
local guide=pickup.bow_aim_point(rig.hand_driver)
moving.X=-70
assert(guide.X==102 and pickup.bow_aim_point(rig.hand_driver).X==102)
pickup.quiver_preview();assert(node.position.X==34 and node.position.Y==22)
local hero={}
local bone={to_string=function() return 'index_03_r' end}
rd.fingers={{bone=bone}};rd.source={
    GetSocketLocation=function(_,socket) return engine_vec(socket=='wrist' and 0 or 7,0,0) end,
    GetSocketTransform=function() return {Rotation={X=.1,Y=.2,Z=.3,W=.9}} end}
local name='quiver_back'
local native_arrow={GetAttachParentActor=function() return hero end,
    GetAttachParentSocketName=function() return {to_string=function() return name end} end}
pickup.capture_arrow_fingers(native_arrow,rd,hero);assert(not rig.arrow_carry_grip)
name='ArrowHand_R'
pickup.capture_arrow_fingers(native_arrow,rd,hero);assert(rig.arrow_carry_grip.fingers.index_03_r.x==.1)
''')
print('PASS: correct cosmetic arrow with no native projectile yet, nock at palm, reuse across shots, hidden on release')
