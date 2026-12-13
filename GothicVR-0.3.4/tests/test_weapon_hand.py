from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
live=function(x) return type(x)=='table' end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
StructObject={new=function() return {} end}
obj={RelativeLocation={X=0,Y=0,Z=0},GetSocketLocation=function() return {X=15,Y=0,Z=0} end,
K2_SetRelativeLocation=function(self,p) self.RelativeLocation=p end}
driver={wrist='hand_r'};cfg={weapon=true,blade_contact=true};state={melee_drawn=true};dialogue_input={}
rig={wall_active=true,wall_pose={X=5,Y=0,Z=0},anchors={}}
rig.weapon={K2_GetComponentToWorld=function() return {X=10,Y=0,Z=0} end}
anchor={X=31,Y=12,Z=9,scale=1};rig.anchors[obj]={K2_GetComponentToWorld=function() return anchor end}
pickup={r={contact={obj=obj}}}
km={InverseTransformLocation=function(_,t,p) return {X=(p.X-t.X)/(t.scale or 1),Y=p.Y-t.Y,Z=p.Z-t.Z} end,
TransformLocation=function(_,t,p) return {X=p.X+t.X,Y=p.Y+t.Y,Z=p.Z+t.Z} end,
InverseTransformDirection=function(_,t,p) return p end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
''')
l.execute(s[s.index('function pickup.weapon_hand('):s.index('function pickup.tip_support(')])
l.execute('''
pickup.weapon_hand('l',driver,obj);assert(obj.RelativeLocation.X==0)
pickup.weapon_hand('r',driver,obj);assert(obj.RelativeLocation.X==-5 and pickup.r.contact.shift)
anchor.scale=.5;obj.RelativeLocation.X=0;pickup.weapon_hand('r',driver,obj)
assert(obj.RelativeLocation.X*anchor.scale==-5);anchor.scale=1
obj.RelativeLocation.X=0;rig.wall_active=false;pickup.weapon_hand('r',driver,obj);assert(obj.RelativeLocation.X==0)
rig.wall_active=true;rig.wall_pose.X=-100;pickup.weapon_hand('r',driver,obj);assert(obj.RelativeLocation.X==-110)
obj.RelativeLocation.X=0;rig.wall_pose.X=-200;pickup.weapon_hand('r',driver,obj);assert(obj.RelativeLocation.X==0)
''')
print('PASS: wrist follows weapon correction, correct hand only, release, excessive displacement rejected')
