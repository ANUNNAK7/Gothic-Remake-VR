from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("pickup={}")
vm.execute(src[src.index("function pickup.grip_surface("):src.index("function pickup.weapon_hand(")])
vm.execute("""
local function low(v) return {x=v.X,y=v.Y,z=v.Z} end
diagnostic_vec=low
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
local function vec(v) return engine_vec(v.x,v.y,v.z) end
local function p(x,y,z) return {x=x,y=y,z=z} end
local out,last=Core.contact_display(p(10,2,0),p(1,0,0),p(6,0,0),nil,.02)
out,last=Core.contact_display(p(16,2,0),p(1,0,0),p(12,0,0),last,.02)
assert(out.x==16 and out.y==2) -- moving actor is followed in the same frame
out,last=Core.contact_display(p(17,2.6,0),p(1,0,0),p(12,0,0),last,.02)
assert(out.x==17 and out.y<2.6 and out.y>2) -- no delayed penetration, suppress tangential jitter
live=function(x) return x~=nil end
local km={}
local function turn(v,yaw)
    return engine_vec(v.X*math.cos(yaw)-v.Y*math.sin(yaw),v.X*math.sin(yaw)+v.Y*math.cos(yaw),v.Z)
end
function km:TransformDirection(tr,v) return turn(v,tr.yaw) end
function km:InverseTransformDirection(tr,v) return turn(v,-tr.yaw) end
function km:TransformLocation(tr,v) local p=turn(v,tr.yaw); p.X=p.X+tr.x;return p end
function km:InverseTransformLocation(tr,v) return turn(engine_vec(v.X-tr.x,v.Y,v.Z),-tr.yaw) end
function km:MakeRotator(r,p,y) return {Roll=r,Pitch=p,Yaw=y} end
function km:MakeTransform(_,q) return {Rotation={X=q.x,Y=q.y,Z=q.z,W=q.w}} end
function km:Quat_Rotator(q) return {x=q.X,y=q.Y,z=q.Z,w=q.W} end
local frame={x=0,yaw=0}
local arm={parts={{'lowerarm_r','hand_r',4}},sockets={lowerarm_r={x=0,y=0,z=-8},hand_r={x=0,y=0,z=8}}}
pickup.body_socket=function(b,id) return b.sockets[id] end
local held={mesh={GetSocketTransform=function()return frame end},body=arm,bone='lowerarm_r',
    point={x=4,y=0,z=0},normal={x=1,y=0,z=0}}
held.skin=pickup.grip_surface(held,km,frame)
assert(held.skin.radius==4 and held.skin.forearm)
local chest={mesh=held.mesh,body=arm,bone='spine_03',point=held.point,normal=held.normal}
assert(not pickup.grip_surface(chest,km,frame).radius)
local parent={to_string=function() return 'b_legup_l' end}
local claw={to_string=function() return 'b_legdown_l' end}
local limb={GetParentBone=function(_,b) assert(b==claw);return parent end,
    GetSocketLocation=function(_,b) return engine_vec(0,0,b==claw and 10 or -10) end}
local narrow={mesh=limb,body={parts={}},bone=claw,point=p(3,0,0),normal=p(1,0,0),exact=true}
assert(pickup.grip_surface(narrow,km,frame).radius==3)
narrow.point=p(18,0,0)
assert(not pickup.grip_surface(narrow,km,frame).radius)
local joint={finger='middle',segment=2,angle=60}
assert(Core.npc_grip_degrees(4,0,joint)>25)
assert(Core.npc_grip_degrees(4,1,joint)==Core.npc_grip_degrees(nil,0,joint))
local center={x=0,y=0,z=0};local axis={x=0,y=0,z=1};local pad={x=1,y=5,z=0}
assert(Core.npc_pad_lift(pad,held.normal,held.point,center,axis,4)==0)
assert(Core.npc_pad_lift(pad,held.normal,held.point,nil,nil,nil)>3)
local anchor={K2_GetComponentToWorld=function()return {x=0,yaw=0}end}
local neutral={x=0,y=0,z=0,w=1}
local obj={q=neutral,t={x=0,y=0,z=0},RelativeRotation={Pitch=0,Yaw=0,Roll=0}}
local bones={w={x=-3,y=0,z=0},i={x=2,y=-2,z=0},k={x=2,y=2,z=0},
             mid={x=4,y=-2,z=0},tip={x=5,y=-2,z=0}}
function obj:GetSocketLocation(id)
    local p=Core.rotate_by_quat(self.q,bones[id]);return engine_vec(self.t.x+p.x,self.t.y+p.y,self.t.z+p.z)
end
function obj:K2_GetComponentRotation() return self.q end
function obj:K2_SetWorldRotation(q) self.q=q end
function obj:K2_SetRelativeLocation(p) self.t=low(p) end
local d={source={},wrist='w',palm_index='i',palm_pinky='k',finger_math=km,
         fingers={{segment=3,bone='tip',parent='mid'}}}
local poses,resets=0,0
curl_fingers=function()poses=poses+1 end
copy_hand_pose=function()resets=resets+1 end
local contact={}
held.point={x=777,y=0,z=0} -- native pull anchor must never determine the skin position
local function show(side)
    obj.t={x=0,y=0,z=0}
    assert(pickup.pose_npc_grip(held,d,obj,anchor,obj.t,{},side or 'r',contact))
    assert(held.point.x==777 and contact.npc_rotation and contact.shift)
    return contact.solved_goal
end
local a=show()
assert(math.abs(a.x-5.04)<.01 and math.abs(a.y)<.01 and poses==1)
local first=Core.rotate_by_quat(obj.q,bones.tip)
obj.q={x=0,y=0,z=1,w=0}
local b=show()
local nexttip=Core.rotate_by_quat(obj.q,bones.tip)
assert(Core.distance(first,nexttip)<.01 and Core.distance(a,b)<.01 and poses==1)
frame.x=20; frame.yaw=math.pi/2; obj.q=neutral
local c=show()
assert(math.abs(c.x-20)<.01 and math.abs(c.y-a.x)<.01)
held.physical_delta={x=19,y=-7,z=3}
local tracked=show()
assert(math.abs(tracked.x-c.x-19)<.01 and math.abs(tracked.y-c.y+7)<.01 and math.abs(tracked.z-c.z-3)<.01)
held.physical_delta=nil
pickup.end_npc_pose(d,obj);pickup.end_npc_pose(d,obj)
assert(not d.npc_wrap and resets==1)
frame.x=0;frame.yaw=0;obj.q=neutral;held.skin.tangent=nil
for _,v in pairs(bones) do v.y=-v.y end
local left=show('l')
assert(left.x>5 and left.x<8 and math.abs(left.y)<.01 and poses==2)
""")
print("PASS: limb and chest contact, side versus lengthwise curl, moving skin anchor, controller roll, and release")
