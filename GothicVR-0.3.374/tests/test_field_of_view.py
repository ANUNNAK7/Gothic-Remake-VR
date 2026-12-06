from pathlib import Path
from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
lua = LuaRuntime()
for name, filename in (("core", "gothic_vr.lua"), ("gaze", "gothic_gaze.lua")):
    lua.globals()[name] = lua.execute((scripts / filename).read_text("utf-8-sig"))

lua.execute("""
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local function pt(x,y,z) return {x=x,y=y,z=z} end
local origin=pt(0,0,0)
local wrist=pt(50,6,-3)
assert(core.wheel_anchor(wrist,origin,0,0)==wrist)
assert(core.wheel_anchor(wrist,origin,180,0).x < -40)
assert(core.wheel_anchor(pt(5,22,-50),origin,0,-75).z < -40)
assert(gaze.score(origin,pt(100,54,0),pt(1,0,0)))
assert(not gaze.score(origin,pt(100,70,0),pt(1,0,0)))
assert(not gaze.score(origin,pt(-50,0,0),pt(1,0,0)))

local function rot(roll,pitch,yaw) return {Roll=roll,Pitch=pitch,Yaw=yaw} end
local function component()
    return {RelativeLocation=vec(0,0,0),RelativeRotation=rot(0,0,0),SetAbsolute=function()end,
        K2_SetWorldLocationAndRotation=function(self,p,r)self.yaw=r.Yaw end,
        K2_SetRelativeLocationAndRotation=function()end}
end
local function item(x,y)
    local c={GetForceDisableInteraction=function()return false end,GetForceDisableUI=function()return false end,
        GetPlayerInteractDistance=function()return 150 end}
    return {K2_GetActorLocation=function()return vec(x,y,0)end,GetInteractiveComponent=function()return c end}
end
local blocked,center,impact,actual,calls
calls=0
local near,edge,far,held=item(90,18),item(100,55),item(155,2),item(110,0)
local candidates={edge,near,far,held}
local sys={LineTraceSingle=function(_,pawn,eye,tip)
    if tip.X==250 and tip.Y==0 then impact=center else impact=blocked end
    return impact~=nil
end}
function sys:SphereOverlapActors(_,_,_,_,_,_,out)calls=calls+1;out.result=candidates end
local api={find_uobject=function(_,s)
    local obj=s:find('KismetSystemLibrary',1,true) and sys or {MakeRotator=function(_,r,p,y)return rot(r,p,y)end}
    return {get_class_default_object=function()return obj end}
end}
StructObject={new=function()return {}end}
local camera,sensor=component(),component()
function sensor:GetNearestInteraction()return actual end
local pawn={m_FollowCamera=camera,K2_GetComponentsByClass=function()return {sensor}end,
    K2_GetActorLocation=function()return vec(0,0,0)end}
local tracker={K2_GetComponentLocation=pawn.K2_GetActorLocation,K2_GetComponentRotation=function()return rot(0,0,0)end}
local controller={GetViewTarget=function()return pawn end}
local base={x=0,y=0,z=0,yaw=0}
local g=gaze.new(api,function(o)return o~=nil end,vec,core.rebase_point,core.wrap_angle,function()return impact end,
    nil,function(ignore)ignore[#ignore+1]=held end)
local function step(dt)g:update(pawn,controller,tracker,base,base,true,dt)end
step(.21)
assert(calls==1 and not g.scan_error and sensor.yaw>10 and sensor.yaw<12 and camera.yaw==0)
for i=1,8 do step(.01) end
assert(calls==1)
actual=pawn;step(.21)
assert(sensor.yaw==0 and calls==1)
actual=nil;blocked={};step(.21)
assert(sensor.yaw==0)
blocked=edge;step(.21)
assert(sensor.yaw>28 and sensor.yaw<30)
center={GetComponentByClass=function()return {}end};step(.21);assert(sensor.yaw==0)
center=nil
blocked=nil;candidates={far,held};step(.21)
assert(sensor.yaw==0 and camera.yaw==0)
""")
print("Visible wheel and bounded peripheral focus, occlusion, reach and native priority OK")
