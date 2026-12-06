"""Check the copy's placement and the hidden shadow using the live Lua branches."""
from pathlib import Path
from lupa import LuaRuntime

code = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(code)
heading_start = code.index('        if state.swim_pose then stable_body.body_yaw=')
heading_end = code.index('        stable_body.last_base_yaw=base_yaw', heading_start)
vm.execute('function drive_heading()\n' + code[heading_start:heading_end] + 'end')
vm.execute('''
state={swim_pose=true};stable_body={body_yaw=-150};cfg={body_turn_limit=35};dt=1/90;base_delta=10
hmd_rotation={}
for _,yaw in ipairs({90,179,181,270}) do
    hmd_rotation.Yaw=yaw;drive_heading();assert(stable_body.body_yaw==Core.wrap_angle(yaw))
end
state.swim_pose=false;stable_body.body_yaw=0;base_delta=0;hmd_rotation.Yaw=20
drive_heading();assert(stable_body.body_yaw==0)
''')
vm.execute('''
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
diagnostic_vec=function(p) return {x=p.X,y=p.Y,z=p.Z} end
state={swim_pose=true,swim_render_eye_z=-2045}
hmd=engine_vec(100002,-65010,-2010)
stable_body={body_yaw=0,swim_landmarks={upperarm_l='L',upperarm_r='R',pelvis='P'},mesh_yaw=-90}
points={L=engine_vec(0,-20,148),R=engine_vec(0,20,148),P=engine_vec(-10,0,100)}
source={GetSocketTransform=function(_,bone,space)
    assert(space==2,'actor space includes the capsule offset');return {Translation=points[bone]}
end}
km={TransformLocation=function(_,frame,p) return p end,Quat_Rotator=function(_,q) return q end}
rotation_transform={Rotation={X=0,Y=0,Z=0,W=1}}
''')
start = code.index('        stable_body.swim_shoulders=nil')
vm.execute('function align()\n'+code[start:code.index('        stable_body.move_hit=',start)]+'end')
vm.execute('''
local function apply(q,x,y,z)
    local r=Core.quat_mul(Core.quat_mul({x=q.X,y=q.Y,z=q.Z,w=q.W},{x=x,y=y,z=z,w=0}),
        {x=-q.X,y=-q.Y,z=-q.Z,w=q.W})
    return {x=location.X+r.x,y=location.Y+r.y,z=location.Z+r.z}
end
for _,hip in ipairs({{-10,100},{-55,142},{20,158}}) do
    points.P.X,points.P.Z=hip[1],hip[2]
    rotation_transform.Rotation={X=0,Y=0,Z=0,W=1};align()
    local shoulder=apply(rotation,0,0,148)
    assert(Core.distance(shoulder,stable_body.swim_shoulders)<.00001)
    assert(shoulder.z<-2061 and shoulder.z>=-2070 and shoulder.x<hmd.X)
    local pelvis=apply(rotation,points.P.X,0,points.P.Z)
    assert(pelvis.z<shoulder.z and pelvis.x<shoulder.x)
end
-- Turning the player a quarter turn must rotate the shoulder setback and the pelvis together.
local root,q,s=Core.swimmer_placement({x=0,y=0,z=180},{x=20,y=0,z=148},{x=-20,y=0,z=148},{x=0,y=0,z=100},90)
assert(math.abs(s.x)<1e-7 and s.y<0 and q.x<0 and math.abs(q.y)<1e-7)
-- A swimmer rolls and yaws the native skeleton with each stroke. Shoulder
-- height, bank, facing and the pelvis incline must stay fixed in view space.
local eyes={x=8,y=12,z=180}
local last
for _,yaw in ipairs({0,90,179,-179,-90}) do
    local c,s=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
    for _,angle in ipairs({-.7,0,.6}) do
        local roll={x=math.sin(angle/2),y=0,z=0,w=math.cos(angle/2)}
        local yaw_q={x=0,y=0,z=math.sin((math.rad(yaw)+angle)/2),w=math.cos((math.rad(yaw)+angle)/2)}
        local source=Core.quat_mul(yaw_q,roll)
        local function bone(x,y,z) return Core.rotate_by_quat(source,{x=x,y=y,z=z}) end
        local l,r,hip=bone(0,-21,148),bone(0,21,148),bone(-12,0,93)
        local root,q,target=Core.swimmer_placement(eyes,l,r,hip,yaw,40)
        local function place(v)
            local p=Core.rotate_by_quat(q,v)
            return {x=root.x+p.x,y=root.y+p.y,z=root.z+p.z}
        end
        l,r,hip=place(l),place(r),place(hip)
        assert(math.abs(r.z-l.z)<1e-6 and math.abs(r.x-l.x+42*s)<1e-5 and math.abs(r.y-l.y-42*c)<1e-5)
        assert(math.abs(target.z-(180-.53*40))<1e-5)
        local f=(hip.x-target.x)*c+(hip.y-target.y)*s
        assert(f<0 and math.abs(f/(hip.z-target.z)-math.tan(math.rad(42)))<1e-6)
        if last and yaw==-179 and angle==-.7 then assert(Core.distance(target,last)<.3) end
        last=target
    end
end
''')
start = code.index('        if not stable_body.shadow_failed then')
end = code.index('        local hidden_scale=', start)
vm.execute('''
live=function(o) return o~=nil end
obj={GetSocketLocation=function() return engine_vec(3,4,160) end}
local root={
    K2_SetWorldTransform=function(_,t) orientation=t.rot;base=t.Translation;world_q=t.Rotation;writes=writes+1 end,
    K2_GetComponentToWorld=function() return {initial=true} end}
writes=0;pivot_reads=0
proxy={GetSocketLocation=function() pivot_reads=pivot_reads+1;return engine_vec(1.5,-2,3.5) end}
stable_body.shadow_head=proxy;stable_body.neutral_shadow=true;stable_body.head_bone='head'
rig={anchors={[proxy]=root}}
km.InverseTransformLocation=function(_,t,p) assert(t.initial);return p end
km.MakeTransform=function(_,p,r,s)
    local pose=r.gaze or r
    local a,b,c=math.rad(pose.Yaw+(r.asset_yaw or 0))/2,math.rad(pose.Pitch)/2,math.rad(pose.Roll)/2
    local q=Core.quat_mul(Core.quat_mul({x=0,y=0,z=math.sin(a),w=math.cos(a)},
        {x=0,y=math.sin(b),z=0,w=math.cos(b)}),{x=math.sin(c),y=0,z=0,w=math.cos(c)})
    return {rot=r,Translation=engine_vec(p.X,p.Y,p.Z),Rotation={X=q.x,Y=q.y,Z=q.z,W=q.w}}
end
km.MakeRotator=function(_,r,p,y) return {Roll=r,Pitch=p,Yaw=y} end
km.TransformRotation=function(_,frame,asset)
    return {gaze=frame.rot,asset_yaw=asset.Yaw}
end
state.swim_pose=false
''')
vm.execute('function shadow()\n'+code[start:end]+'end')
vm.execute('''
for _,angle in ipairs({{0,0,0},{35,160,-16},{-47,-175,24}}) do
    hmd_rotation={Pitch=angle[1],Yaw=angle[2],Roll=angle[3]}
    shadow()
    assert(orientation.gaze==hmd_rotation and orientation.asset_yaw==-90)
    local off=Core.rotate_by_quat({x=world_q.X,y=world_q.Y,z=world_q.Z,w=world_q.W},{x=1.5,y=-2,z=3.5})
    assert(math.abs(base.X+off.x-3)<1e-6 and math.abs(base.Y+off.y-4)<1e-6 and math.abs(base.Z+off.z-160)<1e-6)
end
assert(not stable_body.shadow_failed and writes==3 and pivot_reads==1)
''')
print('PASS: component-space shoulders under stereo eyes, hips down and back, full tracked gaze with fixed shadow pivot')
