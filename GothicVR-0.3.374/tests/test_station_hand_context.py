from pathlib import Path

from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(src)
lua.execute("""
state={ticks=1,control_grip_r=true,grip_r=false};wheel={};cfg={enabled=true,arm_model=true,right_arm_model=true}
dialogue_input={};live=function(o)return type(o)=='table' end
function engine_vec(x,y,z)return {X=x,Y=y,Z=z} end
bone_named=function(_,name)return name end
local function hand()return {K2_SetRelativeLocation=function(s,p)s.offset=p.X end}end
rig={clone=hand(),hand_driver={wrist='hand_l'},right_driver={wrist='hand_r',obj=hand()}}
rig.anchors={[rig.clone]={},[rig.right_driver.obj]={}}
stable_body={source={},ready=true};npc={};pawn={K2_GetActorLocation=function()return engine_vec(0,0,85)end,GetActorForwardVector=function()return engine_vec(1,0,0)end}
other={is_a=function()return true end,GetComponentByClass=function()return {GetActorToInteract=function()return npc end}end}
station={is_a=other.is_a,GetComponentByClass=function()return {GetActorToInteract=function()return pawn end}end}
stationKind='pan'
station.get_full_name=function()return stationKind end
other.get_full_name=station.get_full_name
pawn.GetComponentByClass=function()return {GetNearestInteraction=function()return other end}end
local sys={SphereOverlapActors=function(_,_,_,radius,_,_,_,out)if radius==210 then out.result=workers or {} else out.result=candidates or {other,station} end end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return sys end}end}}
StructObject={new=function()return {}end}
pickup={l={},r={},ember_asset=function()end,grips={tool={}},world_actors=function()return worldStations or {}end}
local M={classify=function(s,name)return s=='montage' and 'pan' or (name~='' and name) or nil end,
    update=function(ctx)
        assert(ctx.station==station and ctx.mesh==stable_body.source and ctx.left==rig.clone)
        assert(ctx.left_anchor==rig.anchors[rig.clone] and ctx.right_anchor==rig.anchors[rig.right_driver.obj])
        assert(ctx.right_wrist=='hand_r' and ctx.left_finger=='middle_01_l')
        assert(ctx.grip_right and ctx.asset==pickup.ember_asset and ctx.vec==engine_vec)
        assert(not pickup.l.contact or ctx.left.offset==1)
        if tool_error then error('unavailable alchemy prop') end
        return fitted
    end,
    reset=function()restores=(restores or 0)+1 end,
    abandon=function()abandons=(abandons or 0)+1 end,
    poses=function()return {side='l'},nil end,grips=function()return true,false end}
pickup.station_tools=M
pickup.waterpipe=require('gothic_waterpipe')
pickup.bow_pinch=function(driver)assert(driver==rig.right_driver);return engine_vec(4,5,6)end
""")
lua.execute(src[src.index('function Core.stop_station_tools('):src.index("package.loaded['gothic_twohand_handles']")])
lua.execute("""
state.station_montage='montage';state.native_hands='cooking'
local section='enterStation'
state.frame_anim={Montage_GetCurrentSection=function()return {to_string=function()return section end}end}
pickup.station_tick(pawn,.02);assert(state.station_session.actor==station and not state.station_candidate and state.native_hands=='cooking')
section='Idle'
pickup.station_tick(pawn,.02);assert(not state.native_hands and state.station_work and not state.station_bound and not state.station_grip_l)
pickup.l.contact={obj=rig.clone,base={x=1,y=2,z=3},shift=true};rig.clone.offset=99
fitted=true;pickup.station_tick(pawn,.02)
assert(state.native_hands==nil and state.station_work and state.station_bound and state.station_grip_l and not state.station_grip_r)
assert(state.crafting_menu and Core.social_hands(state,{},false)=='station')
section='craftingItem';pickup.station_tick(pawn,.02);assert(state.station_work)
section='Breaker';pickup.station_tick(pawn,.02);assert(state.station_work)
stationKind='pot';state.station_montage=nil;state.station_action='pot';state.action_pawn=pawn
pickup.station_tick(pawn,.02);assert(restores==1 and state.station_session.kind=='pot')
section='exitWithCraft';pickup.station_tick(pawn,.02);assert(restores==2 and not state.station_session)
section='Breaker_03'
stationKind='alchemy';state.station_action='alchemy';state.action_pawn=pawn
pickup.station_tick(pawn,.02);Core.stop_station_tools(true)
assert(abandons==1 and restores==2 and not state.station_grip_l)
section='Idle';pickup.station_tick(pawn,.02)
wheel.open=true;pickup.station_tick(pawn,.02)
assert(state.station_work and state.station_grip_l and restores==2)
wheel.open=false;pickup.l.menu_def={};pickup.station_tick(pawn,.02)
assert(state.station_work and state.station_grip_l and restores==2)
pickup.l.menu_def=nil;pickup.station_tick(pawn,.02)
assert(state.station_work and state.station_grip_l)
Core.stop_station_tools(false)
""")
assert src.index('pcall(update_context_camera,pawn') < src.index('pcall(pickup.station_tick,pawn') < src.index('update_stable_body(pawn,dt)', src.index('pcall(pickup.station_tick,pawn'))
print('PASS: station ownership, fallback, independent head camera, raw rim input, two tracked hands and reset/load teardown')
start = src.index('local station_ok,station_err=pcall(pickup.station_tick,')
tick = src[start:src.index('elseif state.station_session then Core.stop_station_tools(false) end',start)]
lua.execute("""
tool_error=true
stationKind='pan'
state.station_montage='montage';state.native_hands='cooking'
state.frame_anim={Montage_GetCurrentSection=function()return {to_string=function()return 'Idle' end}end}
json={dump_file=function()end}
"""+tick+"""
assert(not state.native_hands and state.station_work and not state.station_bound and not state.station_grip_l)
assert(state.station_error:find('unavailable alchemy prop',1,true))
""")
lua.execute("""
local function object(kind,x,cb)
    return {get_full_name=function()return kind end,is_a=function()return true end,
        K2_GetActorLocation=function()return engine_vec(x,0,85)end,
        GetComponentByClass=function()return {GetActorToInteract=cb}end}
end
local home=object('pot',60,function()error('getter unavailable')end)
local taken=object('pot',25,function()return npc end)
local wrong=object('pan',12,function()return pawn end)
local behind=object('pot',-70)
candidates={taken,wrong,behind};worldStations={home}
local s={kind='pot'}
assert(pickup.station_owner(pawn,s)==home and s.source=='local_station')
worldStations={home,object('pot',78)}
assert(pickup.station_owner(pawn,{kind='pot'})==nil)
worldStations={home}
workers={{Mesh={GetAnimInstance=function()return {GetCurrentActiveMontage=function()return {get_full_name=function()return 'montage' end}end}end},
    K2_GetActorLocation=function()return engine_vec(55,0,85)end}}
local pan=object('pan',65);worldStations={pan};candidates={}
assert(pickup.station_owner(pawn,{kind='pan'})==nil)
""")

# A cooking pose belongs to one controller and must not become the player's
# neutral wrist when the workstation exits or grip calibration gets enabled.
pose = LuaRuntime()
start = src.index('local function copy_hand_pose(')
pose.execute(src[start:src.index('local function update_right_hand(', start)] + '\napply=copy_hand_pose')
pose.execute("""
local function hand()
    local mesh={angle=13}
    function mesh:GetBoneRotationByName()return {Pitch=0,Yaw=self.angle,Roll=0} end
    function mesh:SetBoneRotationByName(_,r,space)assert(space==1);self.angle=r.Yaw end
    function mesh:SetBoneScaleByName()end
    return mesh,{wrist='w',scale=1,curl_error='skip',curl_retry=200}
end
local right,r=hand()
local left,l=hand()
local source={SkeletalMesh={get_full_name=function()return 'hero' end}}
rig={hand_driver=l,right_driver=r}
cfg={lock_grip=false}
state={ticks=2,station_work=true,station_pose_r={side='r',wrist={Pitch=0,Yaw=58,Roll=0},fingers={}}}
apply(right,r,source);apply(left,l,source)
assert(right.angle==58 and left.angle==13)
cfg.lock_grip=true
apply(right,r,source)
assert(rig.neutral_grips.r.yaw==13)
state.station_work=nil;state.station_pose_r=nil
apply(right,r,source)
assert(right.angle==13 and r.station_wrist_rest==nil)
-- The pipe owns the fifteen fingers only. Switching from an animated wrist
-- must release the previous station and keep both tracked wrists calibrated.
cfg.lock_grip=false;state.station_work=true
state.station_pose_r={side='r',wrist={Pitch=0,Yaw=58,Roll=0},fingers={}}
apply(right,r,source);assert(right.angle==58)
state.station_pose_r={side='r',tracked_wrist=true,fingers={}}
apply(right,r,source);assert(right.angle==13 and not r.station_wrist_rest)
right.angle=22;apply(right,r,source);assert(right.angle==22)
apply(left,l,source);assert(left.angle==13)
""")
