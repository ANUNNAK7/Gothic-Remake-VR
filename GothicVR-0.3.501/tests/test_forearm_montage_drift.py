"""Exercise the actual sleeve solver with fixed tracked endpoints and a rolling animation."""
from pathlib import Path
import math
import sys
from lupa import LuaRuntime

def replay(root):
    source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.execute(source[source.index("function Core.apply_arm_pose("):source.index("function Core.arm_markers(")])
    return lua.execute("""
        function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
        function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
        function string:to_string() return self end
        local function transform(x,angle)
            return {Translation=engine_vec(x,0,0),Rotation={X=math.sin(angle/2),Y=0,Z=0,W=math.cos(angle/2)},
                Scale3D=engine_vec(1,1,1)}
        end
        local km={}
        function km:ComposeTransforms(a,b)
            local a1=2*math.atan(a.Rotation.X,a.Rotation.W)
            local a2=2*math.atan(b.Rotation.X,b.Rotation.W)
            return transform(a.Translation.X+b.Translation.X,a1+a2)
        end
        function km:TransformLocation(t,v)return engine_vec(t.Translation.X+v.X,0,0)end
        function km:InverseTransformLocation(t,v)return engine_vec(v.X-t.Translation.X,0,0)end
        state={};stable_body={}
        local function run(side,native,shared)
            local s=side=='l' and -1 or 1
            local u,l,h='upperarm_'..side,'lowerarm_'..side,'hand_'..side
            local tw='lowerarm_twist_01_'..side
            local idx={root=0,[u]=1,[l]=2,[h]=3,[tw]=4}
            local parent={[u]='root',[l]=u,[h]=l,[tw]=l}
            local src={SkeletalMesh='original'}
            local reads=0
            function src:GetBoneIndex(b)return idx[b] or -1 end
            function src:GetParentBone(b)return parent[b] end
            function src:GetRefPoseTransform(i)
                reads=reads+1
                return transform(({0,0,s*30,s*25})[i+1],0)
            end
            function bone_named(_,b)if idx[b] then return b end end
            local roll=0
            function src:GetSocketTransform(b)return transform(b==u and 0 or s*30,b==l and roll or 0)end
            function src:GetSocketLocation(b)return engine_vec(b==u and 0 or b==l and s*30 or s*55,0,0)end
            local body={};local rot,elbow,wrist,reset_count
            function src:K2_GetComponentToWorld()return transform(0,0)end
            body.K2_GetComponentToWorld=src.K2_GetComponentToWorld
            function body:K2_GetComponentScale() return engine_vec(1,1,1) end
            function body:CopyPoseFromSkeletalComponent(m) assert(m==src) end
            function body:SetBoneTransformByName(b,t)
                if b==l then rot=t.Rotation;elbow=t.Translation end
            end
            function body:SetBoneLocationByName(b,v) if b==h then wrist=v end end
            function body:ResetBoneTransformByName(b) assert(b==tw or b==h);reset_count=reset_count+1 end
            function body:SetBoneScaleByName()end
            local arm={wrist_shape={x=160,y=420,z=300}}
            state.native_hands=native and 'pickup' or nil
            local shoulder={x=0,y=0,z=0}
            local solution={elbow={x=s*30,y=0,z=0},wrist={x=s*55,y=0,z=0},stretch=1}
            local drift,max_angle=0,0
            local first_reads
            for i=0,60 do
                roll=math.rad(100*i/60);reset_count=0
                Core.apply_arm_pose(body,src,u,l,h,shoulder,solution,shared,km,arm)
                local angle=2*math.atan(rot.X,rot.W)
                -- Surface point 4 cm from the axis of the rendered lowerarm.
                drift=math.max(drift,math.sqrt((4*math.cos(angle)-4)^2+(4*math.sin(angle))^2))
                max_angle=math.max(max_angle,math.abs(math.deg(angle)))
                assert(elbow.X==s*30 and wrist.X==s*55)
                if Core.sleeve_reference and not native then assert(reset_count==2) end
                if native then assert(reset_count==0) end
                if i==0 then first_reads=reads end
            end
            assert(reads==first_reads)
            return drift,max_angle
        end
        -- Non-commuting reference rotations: root yaw 90°, upperarm roll 90°.
        -- An intermediate wrist parent additionally turns 90° around local Z.
        if Core.sleeve_reference then
            local k=math.sqrt(.5)
            local function tr(x,y,z,qx,qy,qz,qw)
                return {Translation=engine_vec(x,y,z),Rotation={x=qx,y=qy,z=qz,w=qw},Scale3D=engine_vec(1,1,1)}
            end
            local refs={tr(10,20,30,0,0,k,k),tr(1,2,3,k,0,0,k),tr(4,5,6,0,0,0,1),
                tr(3,0,0,0,0,k,k),tr(0,2,0,0,0,0,1)}
            local idx={root=0,upper=1,lowerarm_l=2,mid=3,hand=4}
            local parent={upper='root',lowerarm_l='upper',mid='lowerarm_l',hand='mid'}
            local mesh={SkeletalMesh='rotated'}
            function mesh:GetBoneIndex(b)return idx[b] or -1 end
            function mesh:GetParentBone(b)return parent[b] end
            function mesh:GetRefPoseTransform(i)return refs[i+1] end
            function bone_named()return nil end
            local mathlib={}
            function mathlib:ComposeTransforms(child,base)
                local d=Core.rotate_by_quat(base.Rotation,diagnostic_vec(child.Translation))
                local t=base.Translation
                return {Translation=engine_vec(t.X+d.x,t.Y+d.y,t.Z+d.z),Rotation=Core.quat_mul(base.Rotation,child.Rotation)}
            end
            local ref=Core.sleeve_reference({},mesh,'lowerarm_l','hand',mathlib)
            local function near(actual,expected)assert(math.abs(actual-expected)<1e-6)end
            -- upper origin = (8,21,33). RootYaw * UpperRoll maps (4,5,6) to (6,4,5).
            near(ref.lower.Translation.X,14);near(ref.lower.Translation.Y,25);near(ref.lower.Translation.Z,38)
            for _,axis in ipairs({'x','y','z','w'})do near(ref.lower.Rotation[axis],.5)end
            near(ref.hand.Translation.X,1);near(ref.hand.Translation.Y,0);near(ref.hand.Translation.Z,0)
        end
        local maxdrift,maxroll=0,0
        for _,side in ipairs({'l','r'}) do for _,shared in ipairs({true,false}) do
            local d,a=run(side,false,shared);maxdrift=math.max(maxdrift,d);maxroll=math.max(maxroll,a)
            local native,angle=run(side,true,shared)
            assert(native>6 and math.abs(angle-100)<1e-6)
        end end
        return maxdrift,maxroll
    """)

root = Path(__file__).resolve().parents[1]
if len(sys.argv)>1:
    before = replay(Path(sys.argv[1]))
    assert math.isclose(before[1],100,abs_tol=1e-6)
    print("baseline surface drift %.3f cm; roll %.3f deg"%before)
after = replay(root)
assert max(after)<1e-6, after
print("PASS: fixed tracked endpoints; both sleeves/shared and separate: %.3f cm, %.3f deg"%after)

