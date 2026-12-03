"""Cooked crossbow coordinate frame and independent VR wrist binding."""
from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.execute("Core={};pickup={};rig={};state={};cfg={};function live(x)return x~=nil end")
lua.execute(source[source.index('Core.crossbow_nocks='):source.index('function Core.is_hand_bow')])
lua.execute(source[source.index('function pickup.fit_crossbow('):source.index('function pickup.weapon_mesh(')])
lua.globals().bolt = lua.execute((Path(__file__).resolve().parents[1] / 'scripts/gothic_crossbow_bolt.lua').read_text(encoding='utf8'))
lua.execute("""
function engine_vec(x,y,z)return {X=x,Y=y,Z=z} end
vec=engine_vec
local km={}
function km:MakeRotFromZX(f,u)
    assert(f.X==0 and f.Y==0 and f.Z>0 and u.Y==0 and u.Z==0)
    return {roll=u.X/math.abs(u.X)}
end
function km:MakeTransform(t,r,s)return {p=t,r=r,s=s} end
function km:TransformLocation(t,p)
    return engine_vec(t.p.X+t.r.roll*p.X*t.s.X,t.p.Y+t.r.roll*p.Y*t.s.Y,t.p.Z+p.Z*t.s.Z)
end
function km:InverseTransformLocation(_,p)return p end
function km:TransformDirection(t,p)return engine_vec(t.r.roll*p.X,t.r.roll*p.Y,p.Z)end
local hand_length=8
local hand={GetSocketLocation=function(_,k)
    return assert(({w=vec(0,0,0),i=vec(3,0,hand_length),p=vec(-3,0,hand_length)})[k],'fit used a moving trigger fingertip')
end}
rig.right_driver={obj=hand,wrist='w',palm_index='i',palm_pinky='p',finger_math=km}
rig.anchors={[hand]={K2_GetComponentToWorld=function()return {} end}}
rig.weapon={K2_GetComponentScale=function()return vec(2,2,2) end,
    K2_SetRelativeLocation=function(s,v)s.p=v end,K2_SetRelativeRotation=function(s,r)s.r=r end,
    K2_GetComponentToWorld=function(s)return {p=s.p,r=s.r,s=vec(2,2,2)} end}
function bind_visual(w,h)assert(w==rig.weapon and h==1);return {set_location_offset=function()end} end
function rotate_motion() end
StructObject={new=function()return {} end};uevr={api={find_uobject=function()return {} end}}
for i=1,4 do
    local name='BP_ItRw_Crossbow_0'..i..'_Visual_C'
    assert(Core.crossbow_model(name)==i)
    state.crossbow_active=true;rig.crossbow_model=i
    pickup.fit_crossbow(i)
    local f,r,u,forward=pickup.crossbow_rail()
    assert(f.Z>r.Z and f.Y==r.Y and u.X==1 and u.Z==0 and forward.Z==1)
    local mesh=Core.crossbow_nocks[i]
    assert(mesh[3]>46 and mesh[3]<46.1 and mesh[6]<-19.9 and mesh[6]>-20.3)
    assert(rig.weapon.r.roll==-1 and math.abs(f.X-r.X+(i==2 and .84 or 0))<1e-6)
    for step=0,20 do
        local t=step/20
        local x,y,z,dx,dy,dz=bolt.placement('drawing',nil,f,r,t,nil,forward)
        assert(dx==0 and dy==0 and dz==1) -- Model 02 actually shifts sideways.
        local p=rig.weapon.p
        assert(math.abs(x-(p.X-2*(mesh[1]+mesh[4]*t)))<1e-6)
        assert(math.abs(y-(p.Y-2*mesh[2]))<1e-6)
        assert(math.abs(z-.65576171875-(p.Z+2*(mesh[3]+mesh[6]*t)))<1e-6)
    end
    local trigger=Core.crossbow_trigger[i];local size=8/9.06
    local world=rig.weapon:K2_GetComponentToWorld()
    local joint=km:TransformLocation(world,vec(trigger[1],trigger[2]+.75,trigger[3]))
    local previous=km:TransformLocation(world,vec(trigger[1],trigger[2]+.75,13.37))
    local rearward=({0,1.30,2.43,2.36})[i]
    assert(previous.X==joint.X and previous.Y==joint.Y)
    assert(math.abs(previous.Z-joint.Z+2*rearward)<1e-6)
    assert(math.abs(joint.X-(3-2.40*size))+math.abs(joint.Y-3.83*size)+math.abs(joint.Z-(8+3.06*size))<1e-8)
    local handle=km:TransformLocation(rig.weapon:K2_GetComponentToWorld(),vec(-2.09455,-.02315,26.69345))
    assert(handle.X>joint.X+10 and handle.Z>joint.Z) -- Model scaled 2x in this scene.
    state.crossbow_active=false;assert(pickup.crossbow_rail()==nil)
end
for _,sample in ipairs({{4,.85},{18,1.12}}) do
    hand_length=sample[1]
    pickup.fit_crossbow(1)
    local tr=rig.weapon:K2_GetComponentToWorld()
    local joint=km:TransformLocation(tr,vec(4.43,.44+.75,13.37))
    assert(math.abs(joint.Z-hand_length-3.06*sample[2])<1e-8)
end
assert(Core.crossbow_model('ItRw_Crossbow_011')==nil and Core.crossbow_model('ItRw_Bow_Long')==nil)
local count=0
for joint,q in pairs(Core.crossbow_aim_grip.fingers) do
    assert(joint:match('_r$') and math.abs(q.x^2+q.y^2+q.z^2+q.w^2-1)<.00001);count=count+1
end
assert(count==15 and Core.crossbow_aim_grip.fingers.index_03_r.z==.180161)
local writes={}
rig.weapon.SetMorphTarget=function(_,name,v,remove)
    assert(name=='Crossbow_stretch' and remove)
    writes[#writes+1]=v
end
pickup.crossbow_string('held',0);pickup.crossbow_string('drawing',.42)
pickup.crossbow_string('drawing',.42);pickup.crossbow_string('loaded',1)
pickup.crossbow_string('empty',0);assert(#writes==4 and writes[2]==.42 and writes[3]==1 and writes[4]==0)
""")
assert source.index('state.crossbow_active=false', source.index('cb.on_post_engine_tick')) < source.index('if not live(world)', source.index('cb.on_post_engine_tick'))
print('PASS: four LOD0 trigger surfaces, pre-shot finger pose, knuckle-based fit, size bounds, string and aim alignment')
