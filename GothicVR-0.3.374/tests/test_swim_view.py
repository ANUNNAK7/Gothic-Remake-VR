"""Exercise stereo eye depth submission, body pose selection and native filter contract."""
from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute('''
state={ticks=10,hmd_active=true,swim_pose=true,swim_surface_z=100}
pickup={water={},runtime={SubmitSwimView=function(_,d) depth=d end}}
cfg={enabled=true};cb={on_post_calculate_stereo_view_offset=function(fn) eye=fn end}
snapshot={x=0,y=0,z=100,yaw=0};rendered_base=snapshot;sampled_base=snapshot
dialogue_input={};wheel={};stable_body={tracker={K2_GetComponentLocation=function() return {x=0,y=0,z=114} end}}
live=function(o) return o~=nil end;diagnostic_vec=function(p) return p end
''')
a = source.index('if cb.on_post_calculate_stereo_view_offset then')
lua.execute(source[a:source.index('-- One-click', a)])
a = source.index('function pickup.swim_tick(')
lua.execute(source[a:source.index("    for _,side in ipairs({'l','r'}) do", a)] + 'end')
lua.execute('''
eye(nil,1,nil,{z=99.7});eye(nil,2,nil,{z=99.9});pickup.swim_tick(.02)
assert(math.abs(depth-.2)<1e-6) -- actual stereo eyes, tracker is still above water
state.ticks=11;eye(nil,1,nil,{z=100.8});eye(nil,2,nil,{z=100.6});pickup.swim_tick(.02)
assert(math.abs(depth+.7)<1e-6)
state.ticks=15;eye(nil,1,nil,{z=2000});pickup.swim_tick(.02);assert(depth==-14)
''')
a = source.index('        obj:CopyPoseFromSkeletalComponent(source)\n        if not stable_body.context_active')
lua.execute('function body_frame()\n' + source[a:source.index('        if stable_body.climb_pose', a)] + 'end')
lua.execute('''
obj={CopyPoseFromSkeletalComponent=function() native=(native or 0)+1 end,
    SetBoneTransformByName=function() overrides=(overrides or 0)+1 end}
stable_body.neutral={{bone="pelvis"},{bone="spine_01"}};state.swim_pose=true
body_frame();assert(native==1 and overrides==nil)
state.swim_pose=false;body_frame();assert(native==2 and overrides==2)
''')
runtime = (root/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
vision = runtime.split('void SwimVisionTick(', 1)[1].split('\n    }', 1)[0]
assert 'EyeDepth > 0.0f' in vision and 'Underwater ? 1.0f : 0.0f' in vision
print('PASS: two final eye poses at the waterline, drop stale/outlier samples, copy swimming body, native binary vision')
