"""Camera, visible torso and hands use the same recipe section."""
from pathlib import Path
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text(encoding='utf8')
vm=LuaRuntime()
vm.globals().Core=vm.execute(src)
vm.globals().tools=vm.execute((root/'scripts/gothic_station_tools.lua').read_text(encoding='utf8'))
camera=src[src.index('local function update_context_camera('):src.index('local function update_stable_body(')]
pose=src[src.index("        stable_body.stage='copy_pose'"):src.index("        stable_body.stage='legs'")]
vm.execute("""
local classifications,reads,copies=0,0,0
Core.station_classifier=function(m,a)
    classifications=classifications+1
    return tools.classify(m,a)
end
local section,name,eye,root='EnterStation','Man_Interact_CampFire_Montage',{},0
local montage={get_full_name=function()return name end}
local anim={GetCurrentActiveMontage=function()return name and montage end,
    Montage_GetCurrentSection=function(_,m)
        reads=reads+1
        assert(m==montage)
        return {to_string=function()return section end}
    end}
local source={GetSocketTransform=function()return eye end,GetAnimInstance=function()return anim end}
local obj={CopyPoseFromSkeletalComponent=function(_,s)assert(s==source);copies=copies+1 end}
local state={ticks=1}
local cfg={height=3}
local walk_input={age=1}
local pawn={K2_GetActorLocation=function()return {x=root,y=0,z=90} end,
    GetVelocity=function()return {X=0,Y=0} end,CharacterMovement={IsFalling=function()return false end}}
local stable_body={ready=true,source=source,head_bone='head',head_eye_local={x=8},
    calibration_height=3,mathlib={TransformLocation=function(_,e)return e end}}
local function live(v)return v~=nil end
local function diagnostic_vec(v)return v end
local snapshot
"""+camera+"""
local function tick(x,z,yaw)
    eye={X=x+root,Y=0,Z=z}
    snapshot={x=0,y=0,z=168,yaw=yaw or 0}
    state.frame_anim=nil;state.frame_montage=nil
    update_context_camera(pawn,nil,.016)
    if state.cook_kind then
        assert(state.crafting_menu and stable_body.context_active and not stable_body.bed_turn)
"""+pose+"""
    end
    return snapshot
end
assert(tick(2,169).z==169 and state.cook_kind=='pan')
local pan={kind='pan',pawn=pawn}
state.station_session=pan
assert(tick(14,101).z==101 and not pan.cook_lock)
section='Idle';state.station_work=true
assert(tick(14,95).z==95 and pan.cook_lock)
local first=copies
for i=1,120 do
    section=i%2==0 and 'CraftingItem' or 'Breaker_02'
    local v=tick(18,99,i)
    assert(v.x==14 and v.z==95 and v.yaw==i)
end
assert(classifications==1 and copies==first and reads==123)
section='ExitWithCraft'
assert(tick(7,133).z==133 and not pan.cook_lock and copies==first+1)
local pot={kind='pot',pawn=pawn}
state.station_session=pot;name='Man_Interact_Cauldron_Montage';section='Idle'
assert(tick(3,164).z==164 and state.cook_kind=='pot')
root=100
local v=tick(-4,152,42)
assert(v.x==103 and v.z==164 and v.yaw==42)
state.station_session={pawn={},kind='pot'}
assert(tick(9,161).z==161)
state.station_session=pot;section='ExitStation'
assert(tick(1,159).z==159 and not pot.cook_lock)
state.station_session=nil;state.station_work=nil
name=nil;state.action_pawn=pawn;state.station_action='pan'
assert(tick(8,98).z==98 and state.cook_kind=='pan' and not state.cook_section)
state.station_action=nil
for i=1,180 do tick(0,169) end
assert(not state.cook_kind and not stable_body.context_active and classifications==2)
""")
print('PASS: campfire crouch, pot anchor, section changes, controller yaw, pose reuse and release')

