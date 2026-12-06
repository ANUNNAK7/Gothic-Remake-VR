"""Compare actual arm rendering functions with instrumented UEVR bindings.

Optional second run: python tests/test_arm_native_work.py --baseline ../GothicVR-0.3.251
"""
import argparse
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--baseline', type=Path)
args = parser.parse_args()


def simulate(directory, side, mesh_scale):
    s = (directory/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
    vm = LuaRuntime()
    vm.globals().Core = vm.execute(s)
    vm.globals().side = side
    vm.globals().mesh_y = mesh_scale
    vm.execute("""
    calls={}; out={}
    function count(k) calls[k]=(calls[k] or 0)+1 end
    function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
    function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
    function live(v) return v~=nil end
    local function position(b)
        return b:find('upperarm') and engine_vec(51,13,31) or
            b:find('lowerarm') and engine_vec(53,42,25) or engine_vec(72,48,12)
    end
    source={}
    function source:GetSocketLocation(b) count('sockets');return position(b) end
    function source:GetSocketTransform(b)
        count('sockets')
        return {Translation=position(b),Rotation={X=0,Y=0,Z=.6,W=.8},Scale3D=engine_vec(1,1,1)}
    end
    km={}
    function km:InverseTransformLocation(t,v)
        local d=Core.relative(diagnostic_vec(v),diagnostic_vec(t.Translation))
        return engine_vec(.28*d.x+.96*d.y,-.96*d.x+.28*d.y,d.z)
    end
    function km:Quat_Rotator(q) count('quat');return q end
    uevr={api={find_uobject=function() count('lookup');return {get_class_default_object=function() return km end} end}}
    StructObject={new=function() count('struct');return {} end}
    body={bHiddenInGame=false,bVisible=true}
    function body:K2_GetComponentScale() count('scale');return engine_vec(.001,mesh_y,.001) end
    function body:CopyPoseFromSkeletalComponent(mesh) assert(mesh==source);count('copy') end
    function body:SetBoneLocationByName(b,v,space) assert(space==0);count('set');out[b..'p']=v end
    function body:SetBoneRotationByName(b,v,space) assert(space==0);count('set');out[b..'q']=v end
    function body:SetBoneScaleByName(b,v,space) assert(space==1);count('set');out[b..'s']=v end
    function body:SetBoneTransformByName(b,v,space)
        assert(space==0);count('set');out[b..'p']=v.Translation;out[b..'q']=v.Rotation
        out[b..'s']=engine_vec(v.Scale3D.X/.001,v.Scale3D.Y/mesh_y,v.Scale3D.Z/.001)
    end
    function body:SetHiddenInGame() count('visibility') end
    function body:SetVisibility() count('visibility') end
    local anchor={K2_SetWorldLocation=function() count('anchor_write') end,
        K2_GetComponentLocation=function() count('anchor_read');return engine_vec(0,0,0) end}
    rig={anchors={[body]=anchor}}; cfg={arm_model=true,right_arm_model=true,compact_arms=false}
    state={ticks=90};stable_body={ready=true}
    local u,l,h='upperarm_'..side,'lowerarm_'..side,'hand_'..side
    local preview={source=source,model=body,bones={[u]=u,[l]=l,[h]=h},seam_fingers={'thumb','index','middle','ring','pinky'},model_due=0}
    arm_preview=preview;right_arm_preview=preview
    shoulder={x=58,y=20,z=39};solution={elbow={x=73,y=45,z=51},wrist={x=96,y=41,z=67},stretch=1.27}
    """)
    if 'function Core.apply_arm_pose(' in s:
        vm.execute(s[s.index('function Core.apply_arm_pose('):s.index('function Core.arm_markers(')])
    name = 'update_arm_model' if side == 'l' else 'update_right_arm_model'
    start = s.index('local function '+name+'(')
    fn = vm.execute(s[start:s.index('\nlocal function ',start+1)]+'\nreturn '+name)
    g = vm.globals()
    fn(None,g.source,g.shoulder,g.solution)
    g.calls = vm.table()
    for _ in range(100):
        fn(None,g.source,g.shoulder,g.solution)
    counts = dict(g.calls)
    result = {key: dict(value) for key,value in g.out.items()}
    return result,counts


for side in ('l','r'):
    for mesh_y in (.001,.002):
        poses, current = simulate(root,side,mesh_y)
        assert current['copy']==100 and current['sockets']==300
        assert current['set']==(900 if mesh_y==.001 else 1300)
        assert not current.get('visibility') and not current.get('anchor_read')
        if args.baseline:
            reference, previous = simulate(args.baseline,side,mesh_y)
            assert set(reference)==set(poses)
            for bone, values in reference.items():
                assert set(values)==set(poses[bone])
                for axis,value in values.items():
                    assert abs(poses[bone][axis]-value)<1e-7,(side,bone,axis)
            print(f'{side}, mesh Y scale {mesh_y}, 100 frames: {previous} -> {current}')
print('PASS: isolated per-frame IK, full animated source pose, uniform and nonuniform scale')

# The six optional markers have no collision input role. Verify they disappear
# when switching from the diagnostic view back to the normal visible-arm mode.
code = (root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(code)
vm.execute(code[code.index('function Core.arm_markers('):code.index('local function update_arm_model(')])
vm.execute("""
uevr={api={find_uobject=function() return {} end}};StructObject={new=function() return {} end}
function engine_vec(x,y,z) return {x=x,y=y,z=z} end
function live(o) return o~=nil and not o.dead end
local created,moved,removed=0,0,0
function destroy_visual(o) assert(not o.dead);o.dead=true;removed=removed+1 end
function new_visual()
    created=created+1
    return {SetWorldScale3D=function() end,SetCastShadow=function(_,enabled) assert(not enabled) end,
        SetHiddenInGame=function() end,SetVisibility=function() end,
        K2_SetWorldLocation=function() moved=moved+1 end}
end
local arms={{markers={}},{markers={}}}
local points={{x=1,y=2,z=3},{x=4,y=5,z=6},{x=7,y=8,z=9}}
for frame=1,100 do for _,arm in ipairs(arms) do Core.arm_markers(arm,{},points,false) end end
assert(created==0 and moved==0)
for frame=1,100 do for _,arm in ipairs(arms) do Core.arm_markers(arm,{},points,true) end end
assert(created==6 and moved==600)
for _,arm in ipairs(arms) do Core.arm_markers(arm,{},points,false);assert(not next(arm.markers)) end
assert(removed==6)
""")
print('PASS: diagnostics show and update all six markers; normal mode draws and moves zero')
