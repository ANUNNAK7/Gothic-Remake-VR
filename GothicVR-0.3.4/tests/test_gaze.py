"""Exercise the native HMD view/sensor pair, including clean handover to Gothic."""
from pathlib import Path

from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
lua = LuaRuntime()
lua.globals().Core = lua.execute((scripts / "gothic_vr.lua").read_text(encoding="utf-8-sig"))
lua.globals().Gaze = lua.execute((scripts / "gothic_gaze.lua").read_text(encoding="utf-8-sig"))
lua.execute("""
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local function rot(roll,pitch,yaw) return {Roll=roll,Pitch=pitch,Yaw=yaw} end
local km={MakeRotator=function(_,r,p,y) return rot(r,p,y) end}
local api={find_uobject=function() return {get_class_default_object=function() return km end} end}
StructObject={new=function()return {}end}
local function comp(pos,angle)
    local c={RelativeLocation=pos,RelativeRotation=angle,bAbsoluteLocation=false,bAbsoluteRotation=false,
        bAbsoluteScale=true,writes=0,restores=0}
    function c:SetAbsolute(l,r,s) assert(s);self.bAbsoluteLocation=l;self.bAbsoluteRotation=r end
    function c:K2_SetWorldLocationAndRotation(p,r)
        assert(self.bAbsoluteLocation and self.bAbsoluteRotation)
        self.pos,self.rot=p,r;self.writes=self.writes+1
    end
    function c:K2_SetRelativeLocationAndRotation(p,r)
        assert(not self.bAbsoluteLocation and not self.bAbsoluteRotation)
        assert(p.X==pos.X and p.Z==pos.Z and r.Yaw==angle.Yaw and r.Pitch==angle.Pitch)
        self.restores=self.restores+1
    end
    return c
end
local camera=comp(vec(-220,10,8),rot(0,-20,90))
camera.bUsePawnControlRotation=true;camera.bLockToHmd=true
local sensor=comp(vec(0,0,12),rot(0,2,10))
local pawn={m_FollowCamera=camera,K2_GetComponentsByClass=function() return {sensor} end}
local target=pawn
local pc={GetViewTarget=function()return target end}
local tracking={K2_GetComponentLocation=function()return vec(112,100,180)end,
    K2_GetComponentRotation=function()return rot(4,-31,80)end}
local base={x=100,y=100,z=160,yaw=10}
local now={x=500,y=300,z=165,yaw=100}
local function valid(o)return o~=nil and not o.dead end
local g=Gaze.new(api,valid,vec,Core.rebase_point,Core.wrap_angle)
local function step(on) g:update(pawn,pc,tracking,base,now,on,1/60) end
step(true)
for _,c in ipairs({sensor,camera}) do
    assert(c.pos.X==500 and c.pos.Y==312 and c.pos.Z==185)
    assert(c.rot.Pitch==-31 and c.rot.Yaw==170 and c.rot.Roll==4)
end
assert(not camera.bUsePawnControlRotation and not camera.bLockToHmd)
for i=1,90 do step(true) end
assert(sensor.writes==1 and camera.writes==1)
step(false)
assert(camera.restores==1 and sensor.restores==1 and camera.bUsePawnControlRotation and camera.bLockToHmd)
step(true)
target={} -- native cutscene camera takes ownership
step(true)
assert(camera.restores==2 and sensor.restores==2)
target=pawn;step(true)
g:clear(false) -- departing world, never dereference its components
assert(camera.restores==2 and sensor.restores==2)
""")
print("Gaze: HMD pitch/yaw and rebased centre, unchanged transforms skipped, native handover OK")
