from pathlib import Path
from lupa import LuaRuntime


def hand_fixture(path, direct):
    source = path.read_text(encoding='utf-8')
    vm = LuaRuntime(unpack_returned_tuples=True)
    vm.globals().Core = vm.execute(source)
    vm.globals().direct = direct
    vm.execute("""
    vectors=0;writes=0;calls=0
    function engine_vec(x,y,z) vectors=vectors+1;return {X=x,Y=y,Z=z} end
    function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
    function bone_named(_,b) return b end
    function quat(r) return {X=0,Y=0,Z=math.sin(r.z),W=math.cos(r.z)} end
    local km={TransformRotation=function(_,p,r)return {z=p.z+r.z} end,
        MakeRotator=function() return {z=0} end,
        MakeTransform=function(_,pos,r,size) return {Rotation=quat(r)} end,
        Conv_RotatorToQuaternion=function(_,r) return quat(r) end,Quat_Rotator=function(_,q)return q end}
    local cls={get_class_default_object=function()return km end,find_function=function() return direct or nil end}
    uevr={api={find_uobject=function()calls=calls+1;return cls end}}
    state={grip_l=true,grip_r=true}
    local loc={wrist={X=3,Y=0,Z=2},index={X=1,Y=2,Z=0},pinky={X=1,Y=-2,Z=0}}
    checks={}
    mesh={GetSocketLocation=function(_,b)return loc[b] end,
        GetSocketTransform=function(_,b)return {z=b*.0005} end,
        GetParentBone=function(_,b)return b-1 end,
        SetBoneRotationByName=function(_,b,q)writes=writes+1;checks[b]={q.X,q.Y,q.Z,q.W} end}
    function driver()
      local d={wrist='wrist',palm_index='index',palm_pinky='pinky',fingers={}}
      for i,name in ipairs({'index','middle','ring','pinky','thumb'}) do
        for j=1,3 do local b=(i-1)*3+j
          d.fingers[b]={finger=name,bone=b,segment=j,rest={z=b*.002},angle=30+j}
        end
      end
      return d
    end
    """)
    vm.execute(source[source.index('local function curl_fingers('):source.index('local function copy_hand_pose(')] +
               '\nleft=driver();right=driver();function run(n) for i=1,n do curl_fingers(mesh,left,mesh,"l");'
               'curl_fingers(mesh,right,mesh,"r") end end')
    return vm


if __name__ == '__main__':
    path = Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua'
    for direct in (True, False):
        vm = hand_fixture(path, direct)
        vm.globals().run(3)
        assert vm.globals().writes == 90 and vm.globals().calls == 2
        assert vm.globals().vectors == (0 if direct else 4)
        pose = [[vm.globals().checks[b][i] for i in range(1,5)] for b in range(1,16)]
        if direct:
            expected = pose
        else:
            assert pose == expected
    print('PASS: both native conversion paths preserve all fifteen joint outputs; constant vectors allocated at most once per hand')
