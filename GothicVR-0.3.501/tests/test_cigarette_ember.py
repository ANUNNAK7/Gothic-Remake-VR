from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
pickup={consume_report=function()end};rig={owned={}};live=function(v)return type(v)=='table'end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(v)return {x=v.X,y=v.Y,z=v.Z}end
StructObject={new=function()return {}end}
local km={MakeTransform=function(_,p,r,s)return {p=p,s=s}end,MakeRotator=function()return {}end}
updates=0;destroyed=0;fail_material=false
source={StaticMesh={GetBounds=function()return {BoxExtent={X=.3,Y=4,Z=.3},Origin={X=2,Y=1,Z=3}}end}}
function make_node()
 local n={}
 function n:SetVisibility(v)self.visible=v end
 function n:SetHiddenInGame(v)self.hidden=v end
 function n:SetMobility(v)end
 function n:SetCollisionEnabled(v)assert(v==0)end
 function n:SetGenerateOverlapEvents(v)assert(not v)end
 function n:SetCastShadow(v)assert(not v)end
 function n:SetOwnerNoSee(v)end
 function n:SetStaticMesh(v)return true end
 function n:K2_AttachToComponent(v)self.AttachParent=v end
 function n:K2_SetRelativeTransform(tr)self.tr=tr end
 function n:K2_GetComponentLocation()return {X=0,Y=0,Z=0}end
 function n:K2_DestroyComponent()destroyed=destroyed+1 end
 function n:CreateDynamicMaterialInstance()
  if fail_material then error('material unavailable')end
  return {SetTextureParameterValue=function()end,SetVectorParameterValue=function(_,_,c)updates=updates+1;red=c.R end}
 end
 return n
end
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end,add_component_by_class=function()return make_node()end}}
head={X=0,Y=0,Z=9};stable_body={tracker={K2_GetComponentLocation=function()return head end}}
h={menu_visual={K2_GetComponentsByClass=function()return {source}end},consumption={elapsed=0}}
''')
l.execute(s[s.index('function pickup.clear_ember('):s.index('function pickup.cancel_consumption(')])
l.execute('''
pickup.ember_asset=function()return {GetBounds=function()return {BoxExtent={X=50,Y=50,Z=50}}end}end
pickup.start_ember(h);assert(h.ember and h.ember.node.visible and not h.ember.node.hidden)
local node=h.ember.node;assert(node.AttachParent==source and rig.owned[node]==h.menu_visual)
assert(math.abs(node.tr.p.Y-4.975)<1e-8 and node.tr.p.X==2 and node.tr.p.Z==3)
assert(node.tr.s.Y<node.tr.s.X) -- thin cap, not a bright full-sized sphere
pickup.step_ember(h);local near=red;local old=updates
pickup.step_ember(h);assert(updates==old) -- motion is attached; no per-frame material write
head.X=100;h.consumption.elapsed=.2;pickup.step_ember(h);assert(red<near)
pickup.clear_ember(h);assert(not h.ember and not rig.owned[node] and destroyed==1)
pickup.clear_ember(h);assert(destroyed==1) -- repeated cancellation is safe
fail_material=true;pickup.start_ember(h);assert(not h.ember and destroyed==2 and next(rig.owned)==nil)
''')
l.execute(s[s.index('function pickup.stop_breath('):s.index('function pickup.joint_distance(')])
l.execute('''
local mouth={};local rot={};local pawn={};local asset={}
local emitted,stopped=0,0
local fx={Deactivate=function()stopped=stopped+1 end}
local niagara={SpawnSystemAtLocation=function(_,p,a,m,r,scale,auto_destroy,auto_activate)
  assert(p==pawn and a==asset and m==mouth and r==rot and scale.X>2 and auto_destroy and auto_activate)
  emitted=emitted+1;return fx
end}
local mathlib={TransformLocation=function(_,_,offset)assert(offset.X==4 and offset.Z==-8);return mouth end}
pickup.ember_asset=function(kind,path)
  assert(kind=='NiagaraSystem' and path:match('PS_CharacterFX_Smoke_Breath_03$'))
  return asset
end
stable_body.tracker.K2_GetComponentToWorld=function()return {}end
stable_body.tracker.K2_GetComponentRotation=function()return rot end
uevr.api.find_uobject=function(_,name)return {get_class_default_object=function()
  return name:find('Niagara') and niagara or mathlib
end}end
pickup.breath(h,pawn);assert(emitted==1 and h.breath_fx==fx and h.breath_time>0)
pickup.breath(h,pawn);assert(emitted==2 and stopped==1)
pickup.stop_breath(h);pickup.stop_breath(h);assert(stopped==2 and not h.breath_fx)
''')
print('PASS: cigarette ember and head-oriented, world-space breath with bounded emission')
