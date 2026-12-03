from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local function turn(p,a)
    return {X=p.X*math.cos(a)-p.Y*math.sin(a),Y=p.X*math.sin(a)+p.Y*math.cos(a),Z=p.Z}
end
km={
InverseTransformLocation=function(_,t,p) return turn({X=p.X-t.X,Y=p.Y-t.Y,Z=p.Z-t.Z},-t.yaw) end,
TransformLocation=function(_,t,p) local v=turn(p,t.yaw);return {X=v.X+t.X,Y=v.Y+t.Y,Z=v.Z+t.Z} end,
InverseTransformRotation=function(_,t,r) return r-t.yaw end,
TransformRotation=function(_,t,r) return r+t.yaw end}
native={X=100,Y=200,Z=300,yaw=math.pi/2}
tracked={X=-10,Y=40,Z=50,yaw=-math.pi/2}
original={X=100,Y=210,Z=303}
source={obj={K2_GetComponentLocation=function() return original end,K2_GetComponentRotation=function() return math.pi/2+.3 end}}
driver={wrist='hand_r',source={GetSocketTransform=function() return native end},obj={GetSocketTransform=function() return tracked end,GetSocketLocation=function() return {X=0,Y=0,Z=0} end}}
rig={right_driver=driver,weapon={K2_SetWorldLocation=function(_,p) result=p end,K2_SetWorldRotation=function(_,r) angle=r end}}
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(p) return {x=p.X,y=p.Y,z=p.Z} end
scroll=true;state={ticks=20};cfg={weapon_left=false};live=function(x) return x~=nil end
StructObject={new=function() return {} end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
''')
start=s.index('    if (scroll or rune) and state.ticks>=')
l.execute(s[start:s.index('    if not source.obj.bHiddenInGame then',start)])
l.execute('''assert(math.abs(result.X+10)<1e-6 and math.abs(result.Y-30)<1e-6 and result.Z==53)
assert(math.abs(angle-(-math.pi/2+.3))<1e-6)''')
print('PASS: native scroll offset/orientation transferred between translated, oppositely rotated wrists')
