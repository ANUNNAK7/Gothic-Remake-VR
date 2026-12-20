from pathlib import Path
import os
from lupa import LuaRuntime

source=Path(os.environ.get('GOTHIC_TEST_LUA',Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua'))
s=source.read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
pickup={l={},r={contact={velocity={x=-10,y=0,z=0}}}}
state={ticks=1};cfg={};rig={actors={}}
live=function(o)return type(o)=='table'end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(p)return {x=p.X,y=p.Y,z=p.Z}end
json={dump_file=function()end}
local result_fields={Time=.4,Normal={X=1,Y=0,Z=0}}
StructObject={new=function()return setmetatable({}, {
 __index=function(_,k)return result_fields[k]end,
 __newindex=function(_,k,v)
  if k=='Normal' then error('Invalid struct type: expected Vector_NetQuantizeNormal, got Vector')end
  result_fields[k]=v
 end})end}
mode='npc';sent=0
sys={SphereTraceSingle=function()return mode=='world'end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return sys end}end}}
actor={get_full_name=function()return 'npc'end}
pickup.near_bodies=function()return {{actor=actor}}end
pickup.body_hit=function()
 if mode=='npc' then return {actor=actor,point={x=0,y=0,z=0},normal={x=1,y=0,z=0}},.4 end
end
pickup.body_input=function(_,touch,goal)assert(touch.actor==actor and goal.x<0);sent=sent+1 end
local positions={wrist={3,0},index={3,1},pinky={3,-1},root={3,1},mid={1,1},tip={-1,1}}
mesh={GetParentBone=function()return 'mid'end,GetSocketLocation=function(_,b)
 local p=positions[b];return {X=p[1],Y=p[2],Z=0}
end}
function newdriver()
 return {wrist='wrist',palm_index='index',palm_pinky='pinky',fingers={{finger='index',segment=3,bone='tip',surface_root='root'}}}
end
''')
l.execute("pickup.trunk_hit=function(_,sys,a,b,r,ignore,hit,color,exact)return exact,hit end")
l.execute(s[s.index('function Core.world_sweep('):s.index('wheel.perf={enabled=')])
l.execute(s[s.index('function pickup.finger_contacts('):s.index('function pickup.weapon_hand(')])
l.execute('''
local d=newdriver();pickup.finger_contacts({},d,mesh,.02,'r')
assert(d.surface_bend.index>0 and sent==1 and d.tip_push.x>0)
mode='world';d=newdriver();pickup.finger_contacts({},d,mesh,.02,'r')
assert(d.surface_bend.index>0 and sent==1) -- ordinary world traces still work
''')
print('PASS: NPC and world finger contact without writing FVector into quantized HitResult.Normal')

# Run the real contact and palm-placement functions. The reflected sweep and
# animated-mesh query both expose the same flat surface at X=0.
l.execute(s[s.index('function pickup.tip_support('):s.index('-- A kinematic palm belongs')])
l.execute('''
local rawshift=0
local p={root=6,index=6,pinky=6,wrist=8,mid=0,tip=-3}
mesh.GetSocketLocation=function(_,b) return engine_vec(p[b]+rawshift,b=='pinky' and -2 or 2,0) end
local calls,savedstart=0,nil
local normal={x=1,y=0,z=0}
local function crossing(a,b)
    if a.x>=1 and b.x<=1 then return (a.x-1)/(a.x-b.x) end
end
pickup.world_sweep=function(_,_,a,b,_,_,h)
    calls=calls+1;savedstart=a.X
    local t=crossing(diagnostic_vec(a),diagnostic_vec(b))
    return mode~='npc' and t~=nil, {Time=t,Normal=engine_vec(1,0,0),
        ImpactNormal=engine_vec(1,0,0),ImpactPoint=engine_vec(0,2,0)}
end
pickup.body_hit=function(_,a,b)
    local t=crossing(a,b)
    if mode=='npc' and t then return {actor=actor,exact=true,normal=normal,point={x=0,y=2,z=0}},t end
end
pickup.body_input=function() end
for _,surface in ipairs({'world','npc'}) do
    mode=surface
    for _,fps in ipairs({30,45,90}) do
        local d=newdriver()
        calls=0;rawshift=12
        pickup.finger_contacts({},d,mesh,1/fps,'r')
        assert(not d.tip_push)
        rawshift=-3
        pickup.finger_contacts({},d,mesh,1/fps,'r')
        local pad=p.tip+rawshift+.8*(p.tip-p.mid)
        assert(calls==2 and savedstart>6 and pad+d.tip_push.x>=.87999)
        assert(d.tip_push.y==0 and d.tip_push.z==0 and d.surface_bend.index~=0)
        -- Even the knuckle is inside on the next tick. Reuse the exterior
        -- pad from the previous contact without a second world sweep.
        rawshift=-7; pickup.finger_contacts({},d,mesh,1/fps,'r')
        assert(savedstart>1 and calls==3 and d.tip_push.x>0)
    end
end
local push=Core.finger_support({{normal=normal,need=4},{normal={x=0,y=1,z=0},need=2}},nil,.02)
assert(push.x==4 and push.y==2 and push.z==0)
local anchor={K2_GetComponentToWorld=function()
    return {Translation=engine_vec(42,18,3)}
end}
rig.anchors={[mesh]=anchor}
local d=newdriver();d.finger_hit={};d.tip_push={x=2,y=0,z=0}
d.tip_math={InverseTransformLocation=function(_,_,v)
    return engine_vec((v.X-42)/2,(v.Y-18)/2,(v.Z-3)/2)
end}
mesh.RelativeLocation=engine_vec(5,2,1)
mesh.K2_SetRelativeLocation=function(_,v) assert(math.abs(v.X-5)<.0001 and math.abs(v.Y-3)<.0001 and v.Z==1) end
sampled_base={yaw=90};snapshot={yaw=0};pickup.r.contact.obj=mesh
pickup.tip_support('r',d,mesh)
assert(pickup.r.contact.shift)
''')
print('PASS: exterior fingertip on a fast crossing, persistent contact, angled corner, scaled/rebased wrist at 30/45/90 Hz')
