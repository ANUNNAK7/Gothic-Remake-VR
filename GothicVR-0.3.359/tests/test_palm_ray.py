from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
s=(root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.globals().menu_pointer=l.execute((root/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
l.execute('''
live=function(v)return type(v)=='table'end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
UEVR_Vector3f={new=function()return {}end};UEVR_Quaternionf=UEVR_Vector3f
vr={get_right_controller_index=function()return 1 end,get_hmd_index=function()return 0 end}
function vr.get_pose(id,p,q)
 p.x,p.y,p.z=0,0,0;q.x,q.y,q.z,q.w=0,0,0,1
 if id==1 then q.x,q.w=math.sin(math.pi/8),math.cos(math.pi/8) end -- controller points up 45 degrees
end
local km={MakeTransform=function()return {}end,InverseTransformLocation=function(_,_,v)return v end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
stable_body={tracker={K2_GetComponentLocation=function()return {}end,K2_GetComponentRotation=function()return {}end}}
bones={w={X=0,Y=0,Z=0},i={X=8,Y=2,Z=0},k={X=8,Y=-2,Z=0},tip={X=12,Y=2,Z=0}}
rig={right_driver={wrist='w',palm_index='i',palm_pinky='k',pointer_tip='tip',obj={GetSocketLocation=function(_,name)return bones[name]end}}}
''')
l.execute(s[s.index('function menu_pointer.ray()'):s.index('function menu_pointer.draw(')])
l.execute('''
local p,d=menu_pointer.ray()
assert(math.abs(d.x)<1e-8 and math.abs(d.y)<1e-8 and d.z==-1)
assert(math.abs(p.x-.02)<1e-8 and math.abs(p.z+.132)<1e-8)
bones.tip={X=6,Y=2,Z=-4} -- curl distal finger: origin changes, direction does not
p,d=menu_pointer.ray();assert(d.y==0 and d.z==-1 and p.y==-.04)
-- Rotate the actual palm; ray follows that palm, not a fixed world direction.
bones.i={X=0,Y=8,Z=2};bones.k={X=0,Y=8,Z=-2}
p,d=menu_pointer.ray();assert(d.x==1 and d.y==0 and d.z==0)
rig.right_driver=nil;p,d=menu_pointer.ray();assert(d.y>.7 and d.z<-.7) -- working controller fallback
''')
print('PASS: palm-axis ray, curled fingertip origin, palm rotation and controller fallback')
