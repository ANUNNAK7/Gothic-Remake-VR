"""Check both wrists in 3D, including a turning shaft and the Hero's offset socket."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_station_tools.lua').read_text(encoding='utf8')
vm = LuaRuntime()
vm.execute("""
local function V(x,y,z)return {X=x,Y=y,Z=z}end
local function rot(x,y,z)return {x,y,z}end
local function dot3(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function scale(a,k)return V(a.X*k,a.Y*k,a.Z*k)end
local function add3(a,b)return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
local function norm(a)return scale(a,1/math.sqrt(dot3(a,a)))end
local function prod(a,b)return V(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X)end
local id=rot(V(1,0,0),V(0,1,0),V(0,0,1))
local km={}
function km:MakeRotFromZX(z,x)
    z=norm(z); x=norm(add3(x,scale(z,-dot3(x,z))));return rot(x,prod(z,x),z)
end
function km:MakeTransform(t,r,s)return {Translation=t,Rotation=r,Scale3D=s}end
function km:TransformDirection(t,p)
    return add3(add3(scale(t.Rotation[1],p.X),scale(t.Rotation[2],p.Y)),scale(t.Rotation[3],p.Z))
end
function km:InverseTransformDirection(t,p)return V(dot3(t.Rotation[1],p),dot3(t.Rotation[2],p),dot3(t.Rotation[3],p))end
function km:TransformRotation(t,r)return rot(self:TransformDirection(t,r[1]),self:TransformDirection(t,r[2]),self:TransformDirection(t,r[3]))end
function km:InverseTransformRotation(t,r)return rot(self:InverseTransformDirection(t,r[1]),self:InverseTransformDirection(t,r[2]),self:InverseTransformDirection(t,r[3]))end
function km:Quat_Rotator(r)return r end
local spec={pot={grip={x=-24,y=-37,z=126},tip={x=-14,y=-9,z=24}}}
""" + src[src.index('local function v('):src.index('local function asset(')] +
           src[src.index('local function handle_fit('):src.index('local function find_soup(')] + """
local o,one=V(0,0,0),V(1,1,1)
local tr=km:MakeTransform(o,id,one)
local turned=km:MakeTransform(V(200,-50,35),km:MakeRotFromZX(V(.8,0,.6),V(0,1,0)),one)
local face=v(1,0,0)
local right_rod=false
local mesh={}
function mesh:GetSocketLocation(name)
    return name:find('index',1,true) and V(9,0,3) or V(9,0,-3)
end
function mesh:GetSocketTransform(name)
    if name=='weapon_r' then return km:MakeTransform(V(7,-2,0),id,one) end
    return tr
end
function mesh:DoesSocketExist()return right_rod end
local obj={K2_GetComponentToWorld=function()return tr end}
local ctx={mesh=mesh,left=obj,right=obj,left_wrist='l',right_wrist='r'}
for _,kind in ipairs({'alchemy','pot'}) do
    local s={km=km,vec=V,one=one,kind=kind,handles={}}
    for _,side in ipairs(kind=='pot' and {'l','r'} or {'l'}) do
        local fit=assert(handle_fit(s,ctx,side,tr,face))
        s.handles[side]=fit
        local axis=kind=='pot' and V(spoon_axis.x,spoon_axis.y,spoon_axis.z) or V(0,0,1)
        for _,tool in ipairs({tr,turned}) do
            pose_handle(s,ctx,side,tool)
            local thumbward=km:TransformDirection({Rotation=fit.pose.wrist},V(0,0,1))
            assert(dot3(thumbward,km:TransformDirection(tool,axis))>.9999)
            local center=grip_center(s,fit,tool,tr)
            local local_palm=km:InverseTransformDirection({Rotation=fit.pose.wrist},V(center.x,center.y,center.z))
            assert(math.abs(local_palm.X-7.02)<.0001 and math.abs(local_palm.Y-(side=='l' and 1.9 or -1.9))<.0001)
        end
    end
    if kind=='pot' then
        right_rod=true
        local native=handle_fit(s,ctx,'r',tr,face)
        assert(native.source=='hero_ladle_socket')
        local center=grip_center(s,native,turned,tr)
        s.handles.r=native;pose_handle(s,ctx,'r',turned)
        local native_offset=km:InverseTransformDirection({Rotation=native.pose.wrist},V(center.x,center.y,center.z))
        assert(math.abs(native_offset.X-7)<.0001 and math.abs(native_offset.Y+2)<.0001)
    end
end
""")
print('PASS: mirrored holds, neck and shaft direction, native right socket, rigid wrist-to-handle geometry')
