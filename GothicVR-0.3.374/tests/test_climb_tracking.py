from pathlib import Path
from lupa import LuaRuntime

s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.globals().Core=l.execute(s)
l.execute('''
local identity={{x=1,y=0,z=0},{x=0,y=1,z=0},{x=0,y=0,z=1}}
grab={raw={x=0,y=1,z=0},pawn={x=10,y=20,z=30},basis=identity}
local target=Core.climb_target(grab,{x=0,y=.8,z=0})
assert(math.abs(target.y-40)<.00001 and target.x==10 and target.z==30)
assert(Core.climb_step({x=81,y=0,z=0},{x=0,y=0,z=0},.02)==nil)
assert(Core.climb_step({x=.1,y=0,z=0},{x=0,y=0,z=0},.02).x==0)
assert(Core.climb_target(grab,{x=0/0,y=0,z=0})==nil)
local function solve(fps)
    local p={x=0,y=0,z=0}
    for i=1,fps do
        local d=Core.climb_step({x=30,y=0,z=0},p,1/fps)
        assert(d.x>=0 and d.x<=450/fps)
        p.x=p.x+d.x
    end
    return p.x
end
assert(math.abs(solve(45)-solve(90))<.02)
pickup={l={},r={},climb_enabled=true,leg_animation={}}
state={hmd_active=true,grip_l=true,grip_r=false};cfg={enabled=true};dialogue_input={};wheel={}
live=function(o)return o~=nil end
engine_vec=function(x,y,z)return {X=x,Y=y,Z=z}end
diagnostic_vec=function(p)return {x=p.X,y=p.Y,z=p.Z}end
StructObject={new=function()return {}end};uevr={api={find_uobject=function()return {}end}}
UEVR_Vector3f={new=function()return {}end};UEVR_Quaternionf={new=function()return {}end}
tracking={x=0,y=1,z=0}
vr={get_left_controller_index=function()return 0 end,get_right_controller_index=function()return 1 end,
    get_pose=function(_,p) p.x,p.y,p.z=tracking.x,tracking.y,tracking.z end}
position={X=10,Y=20,Z=30};mode_changes=0;moves=0
movement={get_class=function()return {find_function=function()return true end}end,
    SetMovementMode=function(_,m)mode_changes=mode_changes+1;last_mode=m end,
    StopMovementImmediately=function()end}
pawn={CharacterMovement=movement,K2_GetActorLocation=function()return position end,
    K2_SetActorLocation=function(_,p,sweep,hit,teleport)
        assert(sweep and not teleport);position=p;moves=moves+1
    end}
''')
l.execute(s[s.index('pickup.climb={}'):s.index('function pickup.vertical_tick')])
l.execute('''
pickup.l.climb={actor={},tracking=grab}
-- Rendered palms can move arbitrarily; they must not move the player during a grip.
for i=1,120 do
    pickup.l.contact={goal={x=i*500,y=-i*300,z=i*400},tick=i}
    pickup.climb_tick(pawn,1/60)
    assert(position.X==10 and position.Y==20 and position.Z==30)
end
assert(mode_changes==1 and last_mode==5)
tracking.y=.8
for i=1,60 do pickup.climb_tick(pawn,1/60) end
assert(position.Y>39.8 and position.Y<40 and position.X==10)
-- Adding a second fixed controller at the current position must not pull toward origin.
state.grip_r=true
pickup.r.climb={actor={},tracking={raw={x=0,y=.8,z=0},pawn=diagnostic_vec(position),basis=grab.basis}}
local before=position.Y
pickup.climb_tick(pawn,1/60)
assert(math.abs(position.Y-before)<.15)
-- Restore absolute transform flags exactly when releasing the pinned hand.
restored=false
pickup.l.climb.visual={obj={SetAbsolute=function(_,a,b,c)assert(not a and b and not c)end,
    K2_SetRelativeTransform=function(_,tr)assert(tr=='original');restored=true end},
    side='l',relative='original',location=false,rotation=true,scale=false}
state.climb_wrist_l={x=1,y=2,z=3}
state.grip_l=false;pickup.climb_tick(pawn,1/60)
assert(restored and not state.climb_wrist_l and not pickup.l.climb and state.climbing)
-- Tracking discontinuity releases the remaining hand and exits flying mode.
tracking.y=3;pickup.climb_tick(pawn,1/60)
assert(not pickup.r.climb and not state.climbing and last_mode==3)
assert(state.climb_exit_pawn==pawn)
''')
tick=s[s.index("cb.on_post_engine_tick(function"):s.index("cb.on_early_calculate_stereo_view_offset(function")]
assert tick.index("pcall(pickup.vertical_tick,pawn)") < tick.index("pcall(pickup.climb_tick,pawn,dt)") < tick.index("update_stable_body(pawn,dt)")
save=s[s.index("        if stable_body.ready and stable_body.neutral and stable_body.head_eye_local and"):
       s.index("        state.stable_body_retry=state.ticks+60")]
restore=s[s.index("            local recovery=stable_body.climb_recovery"):s.index("            stable_body.status='Калибровка")]
l.execute("""
source={SkeletalMesh={}};cfg.forward=8;state.climbing=true;state.ticks=100
local old_pose={};local eye={}
stable_body={ready=true,neutral=old_pose,head_eye_local=eye,capsule_half=90,
    calibrated_asset=source.SkeletalMesh,source=source}
local function rebuild(change_asset)
"""+save+"""
    stable_body.neutral=nil;stable_body.head_eye_local=nil;stable_body.capsule_half=nil;stable_body.due=130
    if change_asset then source.SkeletalMesh={} end
"""+restore+"""
end
rebuild(false)
assert(stable_body.neutral==old_pose and stable_body.head_eye_local==eye and stable_body.capsule_half==90 and stable_body.due==101)
rebuild(true)
assert(not stable_body.neutral and not stable_body.climb_recovery and stable_body.due==130)
""")
print('PASS: visual feedback isolation, fixed tracking basis, deadzone, frame-rate scaling, two hands, transform restore, tracking loss')
