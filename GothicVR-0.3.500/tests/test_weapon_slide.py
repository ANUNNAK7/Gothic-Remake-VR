from pathlib import Path
from lupa import LuaRuntime
l=LuaRuntime();l.globals().Core=l.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
l.execute('''
local n={x=1,y=0,z=0}
local s=Core.weapon_slide({x=-5,y=7,z=2},n)
assert(s.x==0 and s.y==7 and s.z==2) -- slide, no inward penetration
s=Core.weapon_slide({x=5,y=7,z=2},n)
assert(s.x==5 and s.y==7) -- withdraw freely
s=Core.weapon_slide({x=-5,y=7,z=2},{x=2,y=0,z=0})
assert(s.x==0 and s.y==7) -- non-unit normal
s=Core.weapon_slide({x=-4,y=-3,z=2},n)
s=Core.weapon_slide(s,{x=0,y=1,z=0})
assert(s.x==0 and s.y==0 and s.z==2) -- two perpendicular walls
for i=1,100 do s=Core.weapon_slide({x=-.3,y=.2,z=0},n);assert(s.x==0 and s.y==.2) end
s=Core.weapon_slide({x=1,y=2,z=3},{x=0,y=0,z=0});assert(s.x==0 and s.y==0 and s.z==0)
''')
print('PASS: tangential slide, separation, non-unit normals, corners, persistent contact, degenerate normal')
l.execute('''
local n={x=1,y=0,z=0}
local second={x=0,y=1,z=0}
local edge=Core.weapon_edge_slide({x=0,y=-4,z=6},n,second)
assert(edge.x==0 and edge.y==0 and edge.z==6)
edge=Core.weapon_edge_slide({x=0,y=-4,z=6},n,{x=-.6,y=.8,z=0})
assert(math.abs(edge.x)<.001 and math.abs(edge.y)<.001 and math.abs(edge.z-6)<.001)
edge=Core.weapon_edge_slide({x=3,y=5,z=0},n,second)
assert(edge.x==3 and edge.y==5)
''')

# Reflected HitResult struct properties require the exact subclass on assignment.
# Return copies, as UEVR can do, to catch mutating a temporary without writing back.
l.execute('''
local schema={Location="Net",ImpactPoint="Net",Normal="NetNormal",ImpactNormal="NetNormal",
              TraceStart="Net",TraceEnd="Net"}
local backing={}
local hit=setmetatable({},{
 __index=function(_,k)
    if not schema[k] then return backing[k] end
    local v=backing[k] or {X=0,Y=0,Z=0}
    return {kind=schema[k],X=v.X,Y=v.Y,Z=v.Z}
 end,
 __newindex=function(_,k,v)
    if schema[k] then assert(v.kind==schema[k],k.." has incompatible vector type") end
    backing[k]=v
 end})
for shot=1,3 do
    Core.fill_body_hit(hit,{point={x=shot,y=9,z=5},normal={x=0,y=1,z=0}},.3,
                       {X=-7,Y=-8,Z=-9},{X=9,Y=8,Z=7})
    assert(hit.ImpactPoint.X==shot and hit.Location.Z==5 and hit.Normal.Y==1 and hit.ImpactNormal.Y==1)
    assert(hit.TraceStart.Z==-9 and hit.TraceEnd.Y==8 and hit.bBlockingHit and hit.Time==.3)
end
''')

# Exercise the production initialization when drawing straight into a surface,
# then a second frame and a menu transition with the stopped proxy visible.
src=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l.execute('''
pickup={};contact={swing={active=true},active=true};rig={};live=function(o) return o~=nil end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
km={MakeTransform=function(_,p,q,sc)return {Translation=p,Rotation=q,Scale3D=sc} end,
    Quat_Rotator=function(_,q)return q end}
transform={Translation=engine_vec(1,0,0),Rotation={},Scale3D=engine_vec(1,1,1)}
a={x=1,y=0,z=0};b={x=-4,y=0,z=0};points={}
for i=0,10 do points[i]=engine_vec(1-.5*i,0,0) end
blocked={normal={x=1,y=0,z=0},point={x=0,y=0,z=0}}
''')
start=src.index('            if blocked and not rig.wall_pose and blocked.point')
end=src.index('            if blocked and rig.wall_pose then',start)
l.execute('function seed()\n'+src[start:end]+'\nend')
l.execute(src[src.index('function pickup.suspend_blade()'):src.index('local function update_contact(')])
l.execute('''
seed();local first=rig.wall_pose
assert(rig.wall_points[10].X==.75 and first.Translation.X==5.75)
seed();assert(rig.wall_pose==first and rig.wall_points[0].X==5.75)
local function visible(self,v) self.visible=v end
rig.stopped_weapon={SetVisibility=visible};rig.weapon={SetVisibility=visible}
rig.wall_active=true;rig.wall_hand={};rig.wall_desired={};pickup.blade={};contact.previous={}
pickup.suspend_blade()
assert(not rig.wall_pose and not rig.wall_points and not rig.wall_hand and not rig.wall_desired and not rig.wall_active)
assert(not pickup.blade and not contact.previous and not contact.swing.active)
assert(not rig.stopped_weapon.visible and rig.weapon.visible)
direct_trial={pawn={},targets={previous=true},target_count=1,count=12,enabled=true}
contact.hand_motion={};contact.retry_at=999;pickup.grass={};pickup.grass_swing=8
rig.stopped_weapon.SetVisibility=function() error('retired world access') end
rig.wall_active=true;pickup.forget_blade_session()
assert(not rig.wall_active and not pickup.grass and not pickup.grass_swing and not contact.retry_at)
assert(not direct_trial.pawn and direct_trial.target_count==0 and direct_trial.count==12 and direct_trial.enabled)
''')
