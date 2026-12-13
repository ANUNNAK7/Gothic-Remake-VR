from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
pickup={};live=function(x)return type(x)=='table' and not x.dead end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(p)return {x=p.X,y=p.Y,z=p.Z}end
local km={Conv_StringToName=function(_,s)return s end,TransformLocation=function(_,tr,p)return {X=tr.X-p.Y,Y=tr.Y+p.X,Z=tr.Z+p.Z}end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
calls={}
pickup.runtime={SubmitBody=function(_,side,target,bone,point,goal,velocity,grip)
    calls[#calls+1]={side=side,target=target,bone=bone,point=point,goal=goal,velocity=velocity,grip=grip}
end, GetVRGripPoint=function(_,side,target,fallback) return fallback end}
actor={};mesh={GetSocketLocation=function()return {X=20,Y=10,Z=5}end,
    GetSocketTransform=function()return {X=20,Y=10,Z=5}end}
''')
l.execute(s[s.index('function pickup.body_input('):s.index('function pickup.near_items(')])
l.execute('''
local h={npc={actor=actor,mesh=mesh,bone='hand_l',offset={x=0,y=0,z=0},local_point={x=3,y=0,z=0}}}
pickup.pull(h,{x=24,y=15,z=8},.016,'r')
assert(#calls==1 and calls[1].side==1 and calls[1].grip)
assert(calls[1].point.X==20 and calls[1].point.Y==13) -- anchor rotates with the grabbed bone
assert(calls[1].goal.X==24 and calls[1].velocity.X==0)
pickup.pull(h,{x=400,y=15,z=8},.016,'r');assert(not h.npc and #calls==1) -- tracking jump releases
pickup.body_input('l',{actor=actor,bone='pelvis',point={x=1,y=2,z=3}},{x=2,y=2,z=3},{x=30,y=0,z=0},false)
assert(calls[2].side==0 and not calls[2].grip and calls[2].velocity.X==30) -- open palm push
pickup.body_input('weapon',{actor=actor,bone='spine',point={x=1,y=2,z=3}},{x=1,y=2,z=3},{x=80,y=0,z=0},false)
assert(calls[3].side==2 and not calls[3].grip) -- corpse-only routing in native executor
local before=#calls
pickup.runtime.VRGripDisposition=function(_,a)return a.combat and -1 or a.corpse and 0 or a.downed and 2 or 1 end
local function hold()
 return {npc={actor=actor,mesh=mesh,bone="hand_l",offset={x=0,y=0,z=0},body={}}}
end
local held=hold()
for i=1,100 do pickup.pull(held,{x=22,y=10,z=5},.02,"r") end
assert(held.npc)
for i=1,1390 do pickup.pull(held,{x=45,y=10,z=5},.02,"r") end
assert(held.npc)
for i=1,20 do if held.npc then pickup.pull(held,{x=45,y=10,z=5},.02,"r") end end
assert(not held.npc)
actor.combat=true;held=hold();pickup.pull(held,{x=22,y=10,z=5},.02,"r");assert(not held.npc)
actor.combat=false
actor.downed=true;held=hold()
for i=1,1600 do pickup.pull(held,{x=45,y=10,z=5},.02,"r") end
assert(held.npc and held.npc.was_downed)
actor.downed=false;pickup.pull(held,{x=22,y=10,z=5},.02,"r");assert(not held.npc)
actor.corpse=true;held=hold()
for i=1,1600 do pickup.pull(held,{x=45,y=10,z=5},.02,"r") end
assert(held.npc)
before=#calls
actor.dead=true;pickup.body_input('l',{actor=actor},{});assert(#calls==before)
''')
print('PASS: bone-local grab anchor, tracking break, open palm and separate weapon-contact channel')
