from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(source)
vm.execute("""
local p={x=0,y=0,z=125};local n={x=1,y=0,z=0}
local hip={x=34,y=1,z=110};local knee={x=9,y=1,z=73};local ankle={x=26,y=1,z=37}
local toe={x=16,y=1,z=33}
local s=Core.climb_foot_target(hip,knee,ankle,toe,p,n)
assert(s and math.abs(s.wrist.x-13)<.001 and math.abs(s.wrist.z-37)<.001)
assert(math.abs(Core.distance(hip,knee)-Core.distance(hip,s.elbow))<.001)
assert(math.abs(Core.distance(knee,ankle)-Core.distance(s.elbow,s.wrist))<.001)
toe.x=-4
s=Core.climb_foot_target(hip,knee,ankle,toe,p,n)
assert(s and s.wrist.x>ankle.x)
assert(not Core.climb_foot_target(hip,knee,ankle,toe,p,{x=0,y=0,z=1}))
""")
part = source[source.index("stable_body.climb_pose=function"):source.index("function pickup.climb_tick")]
assert "CycleClimbing/" in part and "A_Man_Climb_Up_C_01" in part
assert "a.mesh:SetCollisionEnabled(0)" in part and "GetSocketTransform(bone,2)" in part
assert "get_objects_matching" not in part
vm.execute("""
state={climbing=true,ticks=1};pickup={leg_animation={}};stable_body={swim_landmarks={pelvis='pelvis'}}
live=function(obj)return obj~=nil end
local skel={};local anim={Skeleton=skel};local skin={Skeleton=skel}
source={SkeletalMesh=skin};pawn={K2_GetActorLocation=function()return {} end}
pickup.ember_asset=function()return anim end
body={GetNumBones=function()return 0 end,GetBoneLocationByName=function()return {X=0,Y=0,Z=0} end}
creates,destroys,parks,resumes=0,0,0,0
local noop=function()end
new_visual=function()
    creates=creates+1
    return {SetCollisionEnabled=noop,SetVisibility=noop,SetHiddenInGame=noop,SetCastShadow=noop,
            PlayAnimation=noop,SetPlayRate=noop,GetSocketTransform=function()return {Translation={X=0,Y=0,Z=0}} end,
            SetComponentTickEnabled=function(_,on)if on then resumes=resumes+1 else parks=parks+1 end end}
end
destroy_visual=function()destroys=destroys+1 end
json={dump_file=noop}
""")
vm.execute(source[source.index("function pickup.park_climb_animation"):source.index("pickup.climb={}")])
vm.execute("""
for i=1,60 do
    state.climbing=true;stable_body.climb_pose(pawn,body,source,.016,{})
    assert(pickup.leg_animation.running and not pickup.leg_animation.retry)
    state.climbing=false;stable_body.climb_pose(pawn,body,source,.016,{})
    stable_body.climb_pose(pawn,body,source,.016,{})
end
assert(creates==1 and destroys==0 and parks==60 and resumes==60)
""")
print("PASS: stock climb cycle, boot clearance, knee reach and visual-only leg correction")
