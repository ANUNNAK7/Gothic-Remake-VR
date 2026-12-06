from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local left={x=0,y=0,z=0};local right={x=.3,y=0,z=0};local b={}
Core.bow_step(b,left,right,true,.02,true,true);assert(b.active) -- string is not at the left controller
Core.bow_step(b,left,{x=.5,y=0,z=0},true,.02,true,false);assert(b.active) -- keep the acquired grip
assert(Core.bow_step(b,left,{x=.5,y=0,z=0},false,.02,true,false))
b={};Core.bow_step(b,left,{x=.1,y=0,z=0},true,.02,true,false);assert(not b.active)
live=function(x) return type(x)=='table' end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(p) return {x=p.X,y=p.Y,z=p.Z} end
mesh={K2_GetComponentToWorld=function() return {} end}
hand_point={X=0,Y=27,Z=0}
rig={bow_pose=true,weapon=mesh,right_driver={wrist='hand',obj={GetSocketLocation=function() return hand_point end}}}
pickup={bow={visual=mesh,string_rest={p={x=0,y=0,z=0}}}}
uevr={api={find_uobject=function() return {get_class_default_object=function() return {TransformLocation=function(_,_,p) return p end} end} end}}
''')
l.execute(s[s.index('function pickup.bow_pinch('):s.index('-- A cosmetic component')])
l.execute(s[s.index('function pickup.bow_grab'):s.index('function pickup.bow_visual')])
l.execute('assert(pickup.bow_grab());hand_point.Y=29;assert(not pickup.bow_grab())')
print('PASS: 28cm string-centred acquisition, no handle fallback, acquired pull remains active')
