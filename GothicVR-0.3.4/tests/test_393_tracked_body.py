"""Replay the actual body copy and sleeve IK on both sides, without a game client."""
import sys
from pathlib import Path
from lupa import LuaRuntime

def replay(folder, comparison=False, endpoints=None):
    code = (folder/'scripts/gothic_vr.lua').read_text('utf8')
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(code)
    lua.globals().comparison = comparison
    if endpoints:
        lua.globals().goals=lua.table_from(endpoints,recursive=True)
    start = code.index("            stable_body.neutral={")
    calibration = code[start:code.index("            assert(pelvis and head,",start)]
    start = code.index("        stable_body.stage='copy_pose'")
    body = code[start:code.index("        if stable_body.climb_pose",start)]
    sleeve = code[code.index('function Core.apply_arm_pose('):code.index('function Core.arm_markers(')]
    return lua.execute("""
        function string:to_string()return self end
        stable_body={};state={};source={}
        local legs={'thigh_l','calf_l','foot_l','ball_l','thigh_twist_01_l','toe_l',
                    'thigh_r','calf_r','foot_r','ball_r','calf_twist_01_r','toe_r'}
        local skeleton={'pelvis','spine_01','clavicle_r','head','upperarm_l','upperarm_r','hand_l','hand_r','ik_foot_l'}
        for _,id in ipairs(legs)do table.insert(skeleton,id)end
        obj={};local reads=0
        function obj:GetNumBones()return #skeleton end
        function obj:GetBoneName(i)return skeleton[i+1] end
        function obj:GetBoneTransformByName(name,space)assert(space==1);reads=reads+1;return name..'-idle' end
        function obj:CopyPoseFromSkeletalComponent(m)
            assert(m==source)
            for _,name in ipairs(skeleton)do self[name]=name..'-animated' end
        end
        function obj:SetBoneTransformByName(name,pose,space)assert(space==1);self[name]=pose end
    """ + calibration + """
        local function frame()
    """ + body + """
        end
        local first_reads=reads
        local function check(frozen)
            frame()
            for _,name in ipairs(legs)do
                assert(obj[name]==name..(frozen and '-idle' or '-animated'),name)
            end
            assert(obj.hand_l=='hand_l-animated' and obj.hand_r=='hand_r-animated' and obj.ik_foot_l=='ik_foot_l-animated')
            assert(reads==first_reads)
        end
        check(false)
        state.magic_cast=true
        for t=1,90 do check(not comparison) end
        for _,flag in ipairs({'swim_pose','climbing','native_hands','downed_pawn'})do
            state[flag]=true;check(false);state[flag]=nil
        end
        stable_body.context_active=true;check(false);stable_body.context_active=false
        state.magic_cast=false
        state.station_montage='/game/animlibrary/humanoid/man/items/runescrolls/cast/anims/fire/montage'
        check(not comparison)
        state.station_montage='/game/animlibrary/humanoid/man/items/runescrolls/cast/anims/equip/equip_montage'
        check(false);state.station_montage='';check(false)

        function diagnostic_vec(v)return {x=v.X,y=v.Y,z=v.Z}end
        function engine_vec(x,y,z)return {X=x,Y=y,Z=z}end
        local function tr(x,angle)
            return {Translation=engine_vec(x,0,0),Scale3D=engine_vec(1,1,1),
                Rotation={X=math.sin(angle/2),Y=0,Z=0,W=math.cos(angle/2)}}
        end
        local km={}
        function km:ComposeTransforms(a,b)return tr(a.Translation.X+b.Translation.X,0)end
        function km:TransformLocation(t,v)return engine_vec(t.Translation.X+v.X,0,0)end
        function km:InverseTransformLocation(t,v)return engine_vec(v.X-t.Translation.X,0,0)end
    """ + sleeve + """
        local function run(side,shared,native)
            local s=side=='l' and -1 or 1
            local u,l,h='upperarm_'..side,'lowerarm_'..side,'hand_'..side
            local twist='upperarm_twist_01_'..side
            local ids={root=0,[u]=1,[l]=2,[h]=3,[twist]=4}
            local parent={[u]='root',[l]=u,[h]=l,[twist]=u}
            local src={SkeletalMesh='original'}
            local calls,reset,cache,angle=0,0,0,0
            function src:GetBoneIndex(b)return ids[b] or -1 end
            function src:GetParentBone(b)return parent[b] end
            function src:GetRefPoseTransform(i)cache=cache+1;return tr(({0,0,s*30,s*25})[i+1],0)end
            function bone_named(_,b)if ids[b] then return b end end
            function src:GetSocketTransform(b)calls=calls+1;return tr(b==u and 0 or s*30,b==u and angle or 0)end
            function src:GetSocketLocation(b)calls=calls+1;return engine_vec(b==l and s*30 or s*55,0,0)end
            function src:K2_GetComponentToWorld()return tr(0,0)end
            local avatar={K2_GetComponentToWorld=src.K2_GetComponentToWorld}
            function avatar:K2_GetComponentScale()return engine_vec(1,1,1)end
            function avatar:CopyPoseFromSkeletalComponent(m)assert(m==src and not shared)end
            function avatar:SetBoneTransformByName(b,t)self[b]=t end
            function avatar:ResetBoneTransformByName(b)if b==twist then reset=reset+1 end end
            function avatar:SetBoneLocationByName(b,v)if b==h then self[h]=v end end
            function avatar:SetBoneScaleByName()end
            local arm={wrist_shape={x=160,y=420,z=300}}
            state.native_hands=native and 'pickup' or nil
            local shoulder={x=6,y=-39,z=125}
            local goal={x=42,y=-39+s*8,z=119}
            if goals then
                goal=goals[side]
                shoulder={x=goal.x-36,y=goal.y-s*8,z=goal.z+6}
            end
            local solution=Core.reachable_arm(shoulder,goal,{x=0,y=s,z=-.7},30,25)
            local first,q0,max_angle=nil,nil,0
            for i=0,70 do
                angle=math.rad(2*i)
                Core.apply_arm_pose(avatar,src,u,l,h,shoulder,solution,shared,km,arm)
                local q=avatar[u].Rotation
                q0=q0 or q
                local dot=q.X*q0.X+q.Y*q0.Y+q.Z*q0.Z+q.W*q0.W
                max_angle=math.max(max_angle,math.deg(2*math.acos(math.min(1,math.abs(dot)))))
                assert(Core.distance(diagnostic_vec(avatar[u].Translation),shoulder)<1e-6)
                assert(Core.distance(diagnostic_vec(avatar[l].Translation),solution.elbow)<1e-6)
                assert(Core.distance(diagnostic_vec(avatar[h]),solution.wrist)<1e-6)
                first=first or cache
                assert(cache==first)
            end
            if native or comparison then
                assert(math.abs(max_angle-140)<.001 and reset==0)
            else
                assert(max_angle<.001 and reset==71 and calls==0)
                src.SkeletalMesh='new'
                Core.apply_arm_pose(avatar,src,u,l,h,shoulder,solution,shared,km,arm)
                assert(cache>first)
            end
            return max_angle,calls
        end
        local peak,total=0,0
        for _,side in ipairs({'l','r'})do for _,shared in ipairs({true,false})do
            local max_angle,calls=run(side,shared,false)
            peak=math.max(peak,max_angle);total=total+calls
            run(side,shared,true)
        end end
        return peak,total
    """)

if __name__ == "__main__":
    if len(sys.argv)>1:
        print("0.3.392, injected shoulder roll %.4f deg, source sockets %d"%replay(Path(sys.argv[1]),True))
    print("PASS: casts and native contexts, both arms, shared and split. Shoulder drift %.4f deg, source sockets %d"%replay(Path(__file__).resolve().parents[1]))

