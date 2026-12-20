from pathlib import Path

from lupa import LuaRuntime


source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute('pickup={}; live=function(v) return type(v)=="table" end')
lua.execute(source[source.index('function pickup.spin_sample('):source.index('function pickup.track_throw(')])
lua.execute(source[source.index('function pickup.drop_item('):source.index('function pickup.release(')])
lua.execute(source[source.index('function pickup.long_grip_axis('):source.index('function pickup.step(')])
selection_start = source.index('        local best,contact_point,limit,center_gap=')
selection_end = source.index('        if not best then pickup.status=', selection_start)
lua.execute('function choose(pawn,side,obj,cls,wrist,social)\n' + source[selection_start:selection_end] +
            '\nreturn best end')
lua.execute('''
local function orientation(yaw)
    local half=math.rad(yaw)*.5
    return {X=0,Y=0,Z=math.sin(half),W=math.cos(half)}
end
for _,fps in ipairs({30,45,60,90,120}) do
    local spin_history,still_history={},{}
    local v
    for i=0,fps do
        local yaw=360*i/fps
        local q=orientation(2*yaw)
        if i%2==1 then q.Z=-q.Z;q.W=-q.W end
        v=pickup.spin_sample(spin_history,q,{yaw=yaw},1/fps)
        assert(pickup.spin_sample(still_history,orientation(yaw),{yaw=yaw},1/fps)==nil)
    end
    assert(v and math.abs(v.z-360)<.1 and v.x==0 and v.y==0)
    assert(pickup.spin_sample(spin_history,orientation(0),{yaw=0},.22)==nil)
end
local native_calls,spin_calls=0,0
engine_vec=function(x,y,z) return {x=x,y=y,z=z} end
local body={get_class=function() return {find_function=function() return true end} end,
    IsSimulatingPhysics=function() return true end,
    SetPhysicsAngularVelocityInDegrees=function(_,v,add,bone)
        spin_calls=spin_calls+1;assert(v.z==360 and add==false and bone=='None')
    end}
local item={GetCollisionComponent=function() return body end,
    SetDrop=function(_,angle,impulse,v)
        native_calls=native_calls+1;assert(not impulse and v.x==0 and angle==0)
    end}
assert(pickup.drop_item(item,{x=0,y=0,z=0,spin={x=0,y=0,z=360}})==true)
pickup.drop_item(item,nil)
assert(native_calls==2 and spin_calls==1)

-- Drive the actual grip against a mock blocking plane at x=6 cm.
-- A held actor with no root query collision stays on its established attachment.
local root={mode=0,x=10,K2_GetComponentToWorld=function(s)return s.x end,
    get_class=function()return {find_function=function()return true end} end,
    GetCollisionEnabled=function(s)return s.mode end,GetCollisionResponseToChannel=function()return 2 end}
local km={ComposeTransforms=function(_,a,b)return a+b end,InvertTransform=function(_,a)return -a end,
    TLerp=function(_,a,b,k)return a+k*(b-a) end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end} end}}
local hand={x=10,K2_GetComponentToWorld=function(s)return s.x end}
local h={attached=true,root=root,actor={K2_DetachFromActor=function() end,
    K2_SetActorTransform=function(_,target,sweep,hit,teleport)
        assert(sweep~=teleport);root.x=sweep and math.min(6,target) or target
    end}}
pickup.start_swept_grip(h,hand,0,{})
assert(h.attached and not h.swept_grip)
root.mode=3
pickup.start_swept_grip(h,hand,0,{})
assert(root.x==0 and not h.attached and h.swept_grip)
pickup.move_swept_grip(h,.018)
assert(math.abs(root.x-2)<1e-6)
for i=1,30 do pickup.move_swept_grip(h,1/60) end
assert(root.x==6 and h.swept_grip)
hand.x=3;pickup.move_swept_grip(h,1/60);assert(root.x==3)
local montage_anchor={}
root.AttachParent=montage_anchor;h.physics=true
pickup.release=function(held,drop)
    assert(held==h and not drop and not held.physics)
    held.swept_grip=nil
end
hand.x=9;pickup.move_swept_grip(h,1/60)
assert(not h.swept_grip and root.x==3 and root.AttachParent==montage_anchor)

-- Both items overlap the same pinch. Pick the nearer pivot, then resolve
-- equal pivots consistently even if the engine reverses the actor iterator.
local world={}
local level={get_outer=function()return world end}
local pawn={get_outer=function()return level end}
local hand_mesh={GetSocketLocation=function()return engine_vec(0,0,0) end}
diagnostic_vec=function(v)return v end
bone_named=function(_,name)return name end
km.Conv_StringToName=function(_,s)return s end
local function prop(center,name)
    return {RootComponent={Mobility=2},get_outer=function()return level end,
        K2_GetActorLocation=function()return engine_vec(center,0,0) end,
        get_full_name=function()return name end,
        GetCollisionComponent=function()
            return {GetClosestPointOnCollision=function()return 0 end}
        end}
end
rig={actors={}};pickup.l={}
local small,big=prop(2,'small'),prop(9,'big')
local options={small,big}
pickup.near_items=function()return options end
assert(choose(pawn,'r',hand_mesh,nil,engine_vec(0,0,0),false)==small)
options={big,small}
assert(choose(pawn,'r',hand_mesh,nil,engine_vec(0,0,0),false)==small)
local equal=prop(2,'another')
options={small,equal}
assert(choose(pawn,'r',hand_mesh,nil,engine_vec(0,0,0),false)==equal)
options={equal,small}
assert(choose(pawn,'r',hand_mesh,nil,engine_vec(0,0,0),false)==equal)
''')
lua.execute('''
-- Root fixed at the origin. The 50 cm rod turns towards a 2 mm plate.
local function vec(x,y,z)return {X=x,Y=y,Z=z} end
engine_vec=vec
local function pose(deg)
    local half=math.rad(deg)/2
    return {deg=deg,Translation=vec(0,0,0),Rotation={X=0,Y=0,Z=math.sin(half),W=math.cos(half)}}
end
local mathlib={
    TLerp=function(_,a,b,k)return pose(a.deg+(b.deg-a.deg)*k) end,
    TransformLocation=function(_,p,v)
        local a=math.rad(p.deg)
        return vec(math.cos(a)*v.X-math.sin(a)*v.Y,math.sin(a)*v.X+math.cos(a)*v.Y,v.Z)
    end}
local resource={GetBounds=function()return {Origin=vec(0,0,0),BoxExtent=vec(25,1,1)} end}
local identity=pose(0);identity.Scale3D=vec(1,1,1)
local mesh={StaticMesh=resource,bVisible=true,K2_GetComponentToWorld=function()return identity end}
local actor={K2_GetComponentsByClass=function()return {mesh} end}
mathlib.InverseTransformLocation=function(_,p,v)assert(p==identity);return v end
StructObject={new=function()return {} end}
local measured=pickup.long_grip_axis(actor,mesh,mathlib)
assert(measured.a.X==-24 and measured.b.X==24 and measured.radius==1 and measured.steps==8)
resource.GetBounds=function()return {Origin=vec(0,0,0),BoxExtent=vec(4,4,4)} end
assert(pickup.long_grip_axis(actor,mesh,mathlib)==nil)
local wall,calls=4,0
local system={SphereTraceSingle=function(_,pawn,a,b,r,channel,complex,ignore,draw,hit)
    calls=calls+1
    assert(channel==0 and complex and #ignore==2)
    local low,high=wall-r,wall+.2+r
    if a.Y>=low and a.Y<=high then
        hit.Time=0;hit.ImpactNormal=vec(0,a.Y<wall+.1 and -1 or 1,0);return true
    end
    if a.Y<low and b.Y>=low then
        hit.Time=(low-a.Y)/(b.Y-a.Y);hit.ImpactNormal=vec(0,-1,0);return true
    end
    if a.Y>high and b.Y<=high then
        hit.Time=(high-a.Y)/(b.Y-a.Y);hit.ImpactNormal=vec(0,1,0);return true
    end
    return false
end}
local g={actor={},km=mathlib,hit={},shaft={a=vec(-24,0,0),b=vec(24,0,0),radius=1,steps=8,system=system}}
local current=pose(0)
local requested=pose(90)
assert(mathlib:TransformLocation(requested,g.shaft.b).Y>wall+.2)
for i=1,30 do
    calls=0
    current=pickup.grip_rotation_target(g,current,requested,{})
    assert(mathlib:TransformLocation(current,g.shaft.b).Y+g.shaft.radius<=wall+.001)
    assert(calls<=10 and current.deg>0)
end
local back=pickup.grip_rotation_target(g,current,pose(0),{})
assert(math.abs(back.deg)<.001)
calls=0;wall=300
assert(pickup.grip_rotation_target(g,pose(0),requested,{}).deg==90 and calls==1)
assert(pickup.grip_rotation_target(g,requested,requested,{}).deg==90 and calls==1)
''')
print('PASS: stable selection, swept translation, 50 cm rod vs 2 mm wall, native drop and spin at five rates')
