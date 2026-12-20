from pathlib import Path
from lupa import LuaRuntime

src=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime()
lua.globals().Core=lua.execute(src)
lua.execute("""
function live(x) return type(x)=='table' end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function bone_named(_,s) return s end
local km={TransformLocation=function(_,t,p) return engine_vec(t.X+p.X,t.Y+p.Y,t.Z+p.Z) end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
local p={rootbow=0,string_01=-18,arrow=-18}
mesh={GetSocketTransform=function(_,s,space)
    assert(space==2,'RTS_Component required; actor and mesh have different origins')
    return {Translation=engine_vec(p[s],0,s=='arrow' and 4 or 0),Rotation={X=0,Y=0,Z=0,W=1},Scale3D=engine_vec(1,1,1)}
end,K2_GetComponentToWorld=function() return engine_vec(114,0,36) end,
SetMorphTarget=function(self,k,val) assert(k=='Bow_stretch');self.weight=val;self.writes=(self.writes or 0)+1 end}
rig={bow_pose=true,bow_morph='Bow_stretch',weapon=mesh}
pickup={bow={active=true,draw=1,string_stretch=.62,pulse=0}}
""")
lua.execute(src[src.index('function pickup.bow_aim_point('):src.index('function pickup.bow_pinch(')])
lua.execute(src[src.index('function pickup.bow_visual('):src.index('function pickup.bow_register_arrow(')])
lua.execute("""
pickup.bow_visual()
local guide=pickup.bow_aim_point({})
assert(guide.X==114 and guide.Y==-2.5 and guide.Z==43.5 and mesh.weight==.62)
pickup.bow_visual();assert(mesh.writes==1)
pickup.bow.string_stretch=1;pickup.bow_visual();assert(mesh.weight==1)
pickup.bow.active=false;pickup.bow_visual();assert(mesh.weight==0)
""")
lua.execute(src[src.index('function pickup.restore_idle_arrow()'):src.index('function pickup.bow_monitor_flights(')])
lua.execute("""
local hero,bow,other={},{},{}
local visual={bHiddenInGame=false,SetHiddenInGame=function(self,value) self.bHiddenInGame=value end}
local arrow={m_MeshComp=visual,m_MovementComp={Velocity=engine_vec(0,0,0)},parent=hero}
arrow.GetAttachParentActor=function(self) return self.parent end
local comp={GetCurrentArrow=function() return arrow end,GetBowOrCrossbowWeapon=function() return bow end}
pickup.bow_component=function() return comp end
pickup.bow_parked_visual(hero,.2,false);assert(visual.bHiddenInGame)
pickup.bow_parked_visual(hero,.01,true);assert(not visual.bHiddenInGame and not rig.parked_arrow)
arrow.parent=other;pickup.bow_parked_visual(hero,.2,false);assert(not visual.bHiddenInGame)
arrow.parent=bow;pickup.bow_parked_visual(hero,.2,false);assert(visual.bHiddenInGame)
arrow.m_MovementComp.Velocity.X=3000;pickup.bow_parked_visual(hero,.2,false);assert(not visual.bHiddenInGame)
arrow.m_MovementComp.Velocity.X=0;visual.bHiddenInGame=true
pickup.bow_parked_visual(hero,.2,false);pickup.restore_idle_arrow();assert(visual.bHiddenInGame)
""")
assert "or is_weapon=='bow' or is_weapon=='melee'" in src
spawn = next(line for line in src.splitlines() if 'rig.weapon=new_visual(pawn,kind,source.asset,' in line)
args = spawn.partition('new_visual(')[2].rstrip().removesuffix(')')
pick = lua.eval('function(bow,crossbow,left,scroll,rune,item_name) '
                'local function selected(_,_,_,hand,_,_,kind)return hand,kind end; '
                'local source={};return selected(' + args + ') end')
assert pick(True, None, True, False, False, 'ItRw_Bow_Long') == (0, 'bow')
assert pick(False, 4, False, False, False, 'ItRw_Crossbow_04') == (1, 'bow')
assert pick(False, None, False, False, False, 'ItMw_Sword') == (1, 'melee')
print('PASS: single anchored skeletal morph, mesh-local nock and guide, draw/release, parked mesh ownership and pool visibility')
lua.execute(src[src.index('function pickup.bow_tail('):src.index('-- A cosmetic component')])
lua.execute("""
local aim=engine_vec(44,67,58)
pickup.bow_pinch=function() return aim end
local km={InverseTransformLocation=function(_,_,p) return engine_vec(p.Y-100,50-p.X,p.Z-50) end,
          TransformLocation=function(_,_,p) return engine_vec(50-p.Y,100+p.X,50+p.Z) end}
uevr.api.find_uobject=function() return {get_class_default_object=function() return km end} end
pickup.bow.math_library=nil -- this scene supplies a different mocked engine library
rig.bow_nock=Core.bow_nocks.long_04;rig.right_driver={obj={}}
pickup.bow.active=true;pickup.bow.draw=.5
local morphs={}
mesh.SetMorphTarget=function(_,name,v) morphs[name]=v end
pickup.bow_visual()
local p=rig.bow_nock
local predicted=km:TransformLocation({},engine_vec(p[1]-morphs.Bow_stretch*p[4]+morphs.Bow_squash*p[5],
    p[2]+morphs.Bow_R*p[6]-morphs.Bow_L*p[7],p[3]+morphs.Bow_Up*p[8]-morphs.Bow_Dwn*p[9]))
assert(math.abs(predicted.X-aim.X)<1e-6 and math.abs(predicted.Y-aim.Y)<1e-6 and math.abs(predicted.Z-aim.Z)<1e-6)
aim=engine_vec(130,-100,-50);local tail=pickup.bow_tail(rig.right_driver,true)
assert(pickup.bow.nock_gap>10 and math.abs(tail.X-(50-p[2]+p[7]))<1e-5)
pickup.bow.active=false;pickup.bow_visual()
for _,v in pairs(morphs) do assert(v==0) end
""")
print('PASS: LOD0 nock reconstruction on rotated/translated bow, physical limit, every shape reset on cancellation')
