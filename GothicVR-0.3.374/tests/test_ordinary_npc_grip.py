"""Exercise a grip edge and the next SubmitBody with different palm and skin points."""
from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute("""
pickup={}; live=function(o) return o~=nil end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
local km={InverseTransformLocation=function(_,tr,p) return p end,
          TransformLocation=function(_,tr,p) return p end,
          Conv_StringToName=function(_,s)return s end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
cfg={enabled=true};menu_pointer={};dialogue_input={active=false};wheel={open=false}
state={ticks=100};obj={};rig={anchors={[obj]={K2_GetComponentToWorld=function()return {}end}}}
pickup.grip_surface=function()end;pickup.pouch_step=function()return false end
mesh={GetSocketLocation=function()return engine_vec(0,0,0)end,GetSocketTransform=function()return {}end}
actor={};pickup.runtime={VRGripDisposition=function(_,target,bone)
 assert(target==actor and bone==expected_bone);return bone=='spine_03' and 2 or 1 end,
 GetVRGripPoint=function(_,hand,target,p)
   assert(target==actor)
   return engine_vec(p.X+3+hand,p.Y,p.Z)
 end,
 SubmitBody=function(_,hand,target,bone,p,g,v,held,n,serial)
   assert(target==actor and held and bone==expected_bone and serial>0)
   assert(p.X==5+hand and g.X==2 and g.Z==19)
   called=hand
 end}
""")
vm.execute(source[source.index('function pickup.body_input('):source.index('function pickup.tracked_body_rotation(')])
vm.execute(source[source.index('function pickup.pull('):source.index('-- A pouch is a meta-item')])
vm.execute(source[source.index('function pickup.step('):source.index('    if not h.actor and (h.menu_def or (wheel.open and pressed')]+'end')
vm.execute("""
for _,side in ipairs({'l','r'}) do
 for _,part in ipairs({'spine_03','lowerarm_l','calf_r'}) do
 expected_bone=part
 local hand={npc_touch={actor=actor,mesh=mesh,bone=part,body={parts={}},
             point={x=2,y=3,z=4}},contact={solved_goal={x=20,y=3,z=4}}}
 pickup[side]=hand;state['grip_'..side]=true
 pickup.step({},side,{},obj)
 assert(hand.npc and hand.npc.local_point.x==2 and hand.npc.controller_point.x==2)
 pickup.pull(hand,{x=2,y=3,z=19},.016,side)
 assert(called==(side=='l' and 0 or 1))
 assert(hand.npc.physical_delta.x==3+called)
 end
end
-- A held fist does not grab indefinitely. A fresh edge and a short approach
-- to the skin are accepted independently of the headset refresh rate.
assert(Core.npc_grip_search({down=false},true))
assert(Core.npc_grip_search({down=true,grip_start=2,npc_grip_age=.13},true))
assert(not Core.npc_grip_search({down=true,grip_start=2,npc_grip_age=.2},true))
assert(not Core.npc_grip_search({down=true,grip_start=2,npc_grip_age=.02},false))
""")
print("PASS: both grip edges anchor the measured skin point through SubmitBody")
