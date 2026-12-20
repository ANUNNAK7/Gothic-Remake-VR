"""Run the painting-only branch with a bent reference joint and a closed source."""
from pathlib import Path
from lupa import LuaRuntime

src=(Path(__file__).resolve().parents[1]/"scripts/gothic_vr.lua").read_text(encoding="utf8")
start=src.index("        if side=='l' and state.paint_hand_pose then\n            -- The tracked")
end_marker="            goto next_finger\n        end\n"
branch=src[start:src.index(end_marker,start)+len(end_marker)]
math_src=src[src.index("function Core.quat_mul("):src.index("\nend",src.index("function Core.turn_quat("))+4]
vm=LuaRuntime()
vm.execute("""
Core={}
function Core.relative(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end
function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
function bone_named(_,name)
 if name=='index_04_l' and not obj.has_tip then return nil end
 return name
end
local function vec(x,y,z)return {X=x,Y=y,Z=z}end
local function tilt(deg,v)
 local t=math.rad(deg)
 return vec(math.cos(t)*v.X+math.sin(t)*v.Z,v.Y,-math.sin(t)*v.X+math.cos(t)*v.Z)
end
obj={ref_reads=0,derived=0}
function obj:GetSocketTransform()return {Rotation=self.derived}end
function obj:GetBoneIndex(name)return name end
function obj:GetRefPoseTransform(bone)
 self.ref_reads=self.ref_reads+1
 if bone=='index_04_l' then return {Rotation=0,Translation=tilt(13,vec(1,0,0))} end
 return {Rotation=35,Translation=vec(1,0,0)}
end
function obj:GetSocketLocation()return vec(10,0,0)end
function obj:SetBoneRotationByName(_,r) self.written=r end
km={}
function km:Quat_Rotator(q) if type(q)=='number' then return q end return math.deg(2*math.atan(q.Y,q.W)) end
function km:Conv_RotatorToQuaternion(deg) local t=math.rad(deg)/2;return {X=0,Y=math.sin(t),Z=0,W=math.cos(t)} end
function km:TransformDirection(frame,v)return tilt(frame.Rotation,v)end
function km:InverseTransformDirection(frame,v)return tilt(-frame.Rotation,v)end
function km:TransformRotation(frame,r)return frame.Rotation+r end
function km:InverseTransformRotation(frame,r)return r-frame.Rotation end
""" +math_src+"""
function check(segment,tip)
 local joint={finger='index',segment=segment,bone='index_0'..segment..'_l'}
 obj.ref_reads=0;obj.has_tip=tip
 local state={paint_hand_pose=true};local side='l';local driver={direct_quat=true}
 local wrist={x=0,y=0,z=0};local thumb_axis={x=10,y=0,z=0};local axis={x=0,y=5,z=0}
 for trial=1,2 do
  obj.derived=trial==1 and 0 or 22
  local parent='hand_l';local rot=92
""" +branch+"""
  error('paint pose fell through to tracked/contact curl')
  ::next_finger::
  local axis_angle=obj.written+(tip and 13 or 0)
  assert(math.abs(axis_angle-obj.derived)<1e-5,tostring(axis_angle))
 end
 assert(obj.ref_reads==(segment==3 and not tip and 1 or 2),'pose was recomputed instead of following the wrist')
end
check(1,false);check(3,false);check(3,true)
""")
print("PASS: bent reference digit opens onto palm plane and follows the moving parent")
