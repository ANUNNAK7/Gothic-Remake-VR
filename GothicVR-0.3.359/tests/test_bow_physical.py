from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
assert "m_AimingAssistanceData" not in s
l.execute('''
local v=Core.bow_release({x=50,y=0,z=0},{x=0,y=0,z=0},.1,.8)
assert(v.draw==1 and v.x==6000 and v.y==0 and v.z==0)
v=Core.bow_release({x=0,y=0,z=30},{x=0,y=0,z=0},.1,.34)
assert(math.abs(v.speed-3083.3333)<.001 and math.abs(v.z-3083.3333)<.001)
assert(not Core.bow_release({x=0,y=0,z=0},{x=0,y=0,z=0},.1,.6))
assert(not Core.bow_release({x=20,y=0,z=0},{x=0,y=0,z=0},.1,.15))
assert(not Core.bow_release({x=20,y=0,z=0},{x=0,y=0,z=0},0,.12))
for _,bounds in ipairs({{1800,5500},{2500,6000},{2700,7000}}) do
    for _,sample in ipairs({{.121,.121/.52},{.156,.30},{.207,.207/.52},{.208,.40},{.209,.403125},{.24,.50},{.304,.70},
                            {.399,.996875},{.4,1},{.41,1},{.6,1}}) do
        local travel,ratio=sample[1],sample[2]
        local shot=Core.bow_release({x=50,y=0,z=0},{x=0,y=0,z=0},.1,.1+travel,bounds[1],bounds[2])
        assert(math.abs(shot.draw-ratio)<1e-5 and shot.profile=='equipped_bow')
        local expected=ratio<.4 and bounds[1]*ratio/.4 or bounds[1]+(bounds[2]-bounds[1])*(ratio-.4)/.6
        assert(math.abs(shot.speed-expected)<1e-5)
    end
end
local bow,left={}, {x=0,y=0,z=0}
for _,travel in ipairs({0,.2,.4,.46,.52,.60}) do
    Core.bow_step(bow,left,{x=.15+travel,y=0,z=0},true,.016,true)
    assert(bow.active and math.abs(bow.string_stretch-math.min(1,travel/.52))<1e-6)
    if travel>=.4 then assert(math.abs(bow.draw-1)<1e-6) end
end
pickup={bow={}};rig={};live=function(x) return type(x)=='table' end
pickup.runtime={SetVRBowAimAssist=function(_,a,b)
    local old=a.assist;a.assist=b;return old
end,GetVRBowAimAssist=function(_,a) return a.assist end,
RememberBowFlight=function() return true end}
json={dump_file=function(_,v) report=v end};engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
StructObject={new=function() return {} end};uevr={api={find_uobject=function() return {} end}}
arrow={assist=true,
m_MovementComp={IsActive=function() return true end,Velocity={X=0,Y=0,Z=0},MaxSpeed=3000,bIsHomingProjectile=true},
GetAttachParentActor=function() return nil end,
K2_SetActorLocation=function(self,p) self.position=p end,
SetVelocity=function(self,v) self.velocity=v;self.writes=(self.writes or 0)+1 end,
get_full_name=function() return 'player-arrow' end}
''')
l.execute(s[s.index('function pickup.bow_register_arrow('):s.index('function pickup.bow_tick(')])
l.execute('''
pickup.bow.shot={time=0,number=1,equip=1,arrow=arrow,origin={X=1,Y=2,Z=3},velocity={x=4000,y=0,z=0,draw=.4,speed=4000}}
pickup.bow.parked_aim={arrow=arrow}
pickup.unassist_bow_arrow(pickup.bow.parked_aim,arrow,arrow.m_MovementComp)
pickup.bow_register_arrow(pickup.bow.shot)
assert(pickup.bow.shot.prearmed and not pickup.bow.parked_aim and not arrow.assist)
arrow.assist=true -- montage reinitialized the instance
pickup.bow_projectile(.02);assert(not arrow.writes and pickup.bow.shot)
assert(not arrow.assist)
arrow.m_MovementComp.Velocity.Y=2500
pickup.bow_projectile(.02);assert(arrow.writes==1 and arrow.position.X==1 and arrow.velocity.X==4000)
assert(pickup.bow.first_releases[1]==pickup.bow.flight_history[1] and pickup.bow.first_releases[1].native_heading_error_deg==90)
assert(arrow.m_MovementComp.MaxSpeed==4000)
assert(not arrow.assist and not arrow.m_MovementComp.bIsHomingProjectile)
arrow.m_MovementComp.Velocity.X=2500 -- native initialization overwrote our launch speed
pickup.bow_projectile(.02);assert(arrow.writes==1 and not pickup.bow.shot)
assert(arrow.m_MovementComp.Velocity.X==4000 and pickup.bow.flight_history[1].native_rewrite)
pickup.bow_monitor_flights(0,true)
assert(arrow.m_MovementComp.MaxSpeed==3000)
assert(arrow.assist and arrow.m_MovementComp.bIsHomingProjectile)
assert(report~=nil)
pickup.bow.shot={time=1.99,arrow=arrow};pickup.bow_projectile(.02)
assert(not pickup.bow.shot and arrow.writes==1)
local reads,registrations=0,0
local replacement=setmetatable({}, {__index=arrow})
local owner,def={},{}
pickup.runtime.RememberBowFlight=function(_,who,actual,weapon,draw)
    assert(who==owner and actual==replacement and weapon==def and draw==.7)
    registrations=registrations+1;return true
end
local component={GetCurrentArrow=function()
    reads=reads+1
    if reads<3 then return arrow end -- ignore previous shot while held by component
    return replacement
end}
pickup.bow.shot={component=component,time=0,pawn=owner,def=def,
    origin={X=3,Y=4,Z=5},velocity={x=5000,y=0,z=0,draw=.7,speed=5000}}
for i=1,20 do pickup.bow_projectile(.01) end
assert(not pickup.bow.shot and reads==3 and registrations==1 and replacement.position.X==3)
for i=1,20 do pickup.bow_projectile(.01) end
assert(reads==3 and registrations==1)
arrow.GetAttachParentActor=function() return owner end
assert(not pickup.bow_is_current_arrow(arrow,arrow,component,owner))
arrow.m_MovementComp.Velocity.X=0
assert(pickup.bow_is_current_arrow(arrow,arrow,component,owner))

-- A fast nocked arrow must stay on the weapon until Gothic detaches it.
local mount=owner
arrow.GetAttachParentActor=function() return mount end
local move=arrow.m_MovementComp
move.Velocity={X=2500,Y=0,Z=0}
local function shot()
    return {pawn=owner,component=component,arrow=arrow,time=0,
        origin={X=2,Y=4,Z=6},velocity={x=4000,y=0,z=0,draw=.4,speed=4000}}
end
pickup.bow.flights=nil;pickup.bow.shot=shot()
local previous=arrow.writes
pickup.bow_projectile(.02);assert(arrow.writes==previous and pickup.bow.shot)
mount=nil;pickup.bow_projectile(.02);assert(arrow.writes==previous+1)
-- A replacement movement component belongs to a different lifecycle.
local nextMove={Velocity={X=2500,Y=0,Z=0},IsActive=move.IsActive,MaxSpeed=3100,bIsHomingProjectile=true}
arrow.m_MovementComp=nextMove;arrow.assist=false
pickup.bow_monitor_flights(.1,true)
assert(nextMove.MaxSpeed==3100 and nextMove.bIsHomingProjectile and not arrow.assist)
-- An impact during relocation must not restart the projectile.
mount=nil;arrow.K2_SetActorLocation=function() mount={} end
pickup.bow.shot=shot();pickup.bow_projectile(.02)
assert(arrow.writes==previous+1 and not pickup.bow.shot and not pickup.bow.flights)
local saved=pickup.runtime;pickup.runtime=nil;arrow.assist=true
local f={arrow=arrow};pickup.unassist_bow_arrow(f,arrow,nextMove)
pickup.restore_bow_flight(f);assert(arrow.assist);pickup.runtime=saved
''')
print('PASS: physical draw speed/direction, zero vector, insufficient pull, wait for native flight, one correction, expiry')
l.execute('''
bone_named=function() return 'string_01' end
borrowed={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
mesh={GetBoneTransformByName=function() return borrowed end,
GetComponentTransform=function() return {} end,
K2_GetComponentToWorld=function() return {} end,
SetBoneTransformByName=function(self,_,t) self.restored=t.rest end,
GetSocketLocation=function() return {X=0,Y=0,Z=0} end,
SetBoneLocationByName=function(self,_,v,space) assert(space==1);self.tip=v end}
hand={GetSocketLocation=function() return {X=40,Y=0,Z=0} end}
rig={bow_pose=true,weapon=mesh,right_driver={obj=hand,wrist='wrist'}}
pickup.bow={active=true};pickup.bow_native_render=function() end;pickup.bow_arrow_preview=function() end
diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
uevr.api.find_uobject=function() return {get_class_default_object=function() return {
TransformLocation=function(_,_,p) return p end,InverseTransformLocation=function(_,_,p) return p end,Quat_Rotator=function(_,q) return q end,MakeTransform=function(_,p) return {rest=true,Translation=p} end} end} end
''')
l.execute(s[s.index('function pickup.bow_pinch('):s.index('-- A cosmetic component')])
l.execute(s[s.index('function pickup.bow_visual('):s.index('function pickup.bow_projectile(')])
l.execute('''pickup.bow_visual();assert(not mesh.restored and mesh.tip.X==40)
mesh.tip=nil;pickup.bow.active=false;pickup.bow_visual();assert(mesh.restored and not mesh.tip)
pickup.bow.active=true;hand.GetSocketLocation=function() return {X=150,Y=0,Z=0} end
pickup.bow_visual();assert(not mesh.tip)
''')
print('PASS: string follows hand, restores on release, tracking distance capped')

l.execute('borrowed.Translation.X=999;assert(pickup.bow.string_rest.p.x==0)')
print('PASS: cached string rest does not alias mutable engine transform')
