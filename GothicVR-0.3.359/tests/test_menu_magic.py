from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core=lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
lua.execute('''
local g={wButtons=0,bRightTrigger=200,bLeftTrigger=0}
Core.magic_packet(g,'Gamepad_RightTrigger',false);assert(g.bRightTrigger==0 and g.wButtons==0)
g.bRightTrigger=200;Core.magic_packet(g,'Gamepad_FaceButton_Bottom',true)
assert(g.wButtons==4096 and g.bRightTrigger==0)
g.bRightTrigger=200;Core.magic_packet(g,'Gamepad_FaceButton_Bottom',true);assert(g.wButtons==4096)
g.wButtons=0;g.bRightTrigger=0;Core.magic_packet(g,'Gamepad_FaceButton_Bottom',true);assert(g.wButtons==0)
g.bRightTrigger=180;Core.magic_packet(g,'Gamepad_LeftTrigger',true);assert(g.bLeftTrigger==180)
uevr={params={vr={get_mod_value=function() error('old UEVR binding') end}}}
json={dump_file=function() end,load_file=function() return {UI_Distance='2.5'} end}
''')
lua.globals().M=lua.execute((root/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute('''
assert(M.setting('UI_Distance',2)=='2.5')
assert(M.setting('UI_Size',2)==2)
local g={wButtons=16384+4096};M.requested=true
assert(M.back(g));assert(g.wButtons==8192+4096 and not M.requested)
assert(not M.back(g));assert(g.wButtons==8192+4096)
''')
s=(root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
assert "package.loaded['gothic_menu_pointer']=nil" in s
assert 'h.menu_visual:SetActorHiddenInGame(hidden or' in s
assert 'if hidden then h.throw_motion=nil;if h.purse then pickup.end_pouch(h,false) end;h.down=true;return end' in s
print('PASS: native fire input remapping, no repeated bits, release, B cancel, old API fallback, fresh module and hidden menu items')

# Exercise the real per-frame order: camera base first, stereo tracking, native
# spell aiming last. Re-reading last frame's aim as camera yaw makes this diverge.
lua.execute('pickup={}')
lua.execute(s[s.index('function pickup.end_magic('):s.index('pickup.bow={}')])
lua.execute(s[s.index('function pickup.end_bow('):s.index('-- Read-only, once per script load with a bow equipped')])
lua.execute(s[s.index('function pickup.bow_tick('):s.index('local function report(pawn,controller)')])
lua.execute("""
state={ticks=1};cfg={enabled=true,smooth_turn=true};smooth_turn={age=1,axis=0}
stable_body={};dialogue_input={};menu_pointer={setting=function(_,fallback) return fallback end,placement={play_view=function(active)assert(not active)end}}
vr={get_aim_method=function() return 2 end,set_aim_method=function() end,set_mod_value=function() end}
pickup.magic_item=function() return false end;pickup.magic_pose=function() end
live=function(o) return o~=nil end
local equipped=true
local item={get_full_name=function() return '/Game/ItAr_Scroll_FireBolt' end}
local carry={GetEquippedItemDefinition=function() if equipped then return item end end,
    GetItemVisual=function() if equipped then return {} end end}
local pawn={GetCarryComponent=function() return carry end,GetInventory=function() return {} end}
local yaw,head=163,31
local controller={GetControlRotation=function() return {Pitch=0,Yaw=yaw,Roll=0} end,
    SetControlRotation=function(_,r) yaw=r.Yaw end}
stable_body.tracker={K2_GetComponentRotation=function() return {Pitch=12,Yaw=Core.wrap_angle(snapshot.yaw+head),Roll=0} end}
local function frame()
    pickup.update_camera_turn(pawn,controller,1/90)
    snapshot={yaw=smooth_turn.yaw or yaw}
    pickup.magic_tick(pawn,controller,1/90)
end
for i=1,150 do frame();assert(math.abs(snapshot.yaw-163)<1e-5 and yaw==-166 and state.magic_ready) end
head=-26
for i=1,15 do smooth_turn.axis=1;smooth_turn.age=0;frame() end
assert(snapshot.yaw==178 and yaw==152)
state.ui_blocked=true;frame();assert(snapshot.yaw==178 and yaw==152)
state.ui_blocked=false
cfg.smooth_turn=false;yaw=yaw+6;frame()
assert(snapshot.yaw==-176 and yaw==158)
for i=1,150 do frame();assert(snapshot.yaw==-176) end
equipped=false;frame();assert(not state.magic_ready and yaw==-176)
frame();assert(snapshot.yaw==-176)
equipped=true;frame()
state.native_interaction_pawn=pawn;yaw=88;frame()
assert(not state.magic_ready and snapshot.yaw==88 and yaw==88)
-- Full bow/magic callbacks and their real ordering, with tracked poses mocked.
local current='itrw_bow_hunter'
local definitions={}
carry.GetEquippedItemDefinition=function()
    local id=current
    if not definitions[id] then definitions[id]={get_full_name=function() return id end} end
    return definitions[id]
end
state.native_interaction_pawn=nil;state.hmd_active=true;cfg.smooth_turn=true
local method,modify,interp=2,'true','true'
vr.get_aim_method=function() return method end
vr.set_aim_method=function(m) method=m end
vr.set_mod_value=function(key,v)
    if key=='VR_AimModifyPlayerControlRotation' then modify=v elseif key=='VR_AimInterp' then interp=v end
end
menu_pointer.setting=function(key,default)
    if key=='VR_AimModifyPlayerControlRotation' then return modify elseif key=='VR_AimInterp' then return interp end
    return default
end
wheel={};pickup.bow={};pickup.bow_grab=function() return true end
pickup.bow_projectile=function() end;pickup.bow_parked_visual=function() end;pickup.take_quiver_arrow=function() return true end
pickup.bow_component=function() return nil end;pickup.bow_is_current_arrow=function() return false end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
local pos={X=0,Y=0,Z=0};local endpos={X=40,Y=15,Z=5}
local mesh={GetSocketLocation=function() return pos end}
rig={hand_driver={},clone=mesh,right_driver={obj=mesh}}
pickup.bow_pinch=function() return pos end;pickup.bow_tail=pickup.bow_pinch
pickup.bow_aim_point=function() return endpos end
local hand_angle=67
local km={FindLookAtRotation=function() return {Yaw=Core.wrap_angle(snapshot.yaw+hand_angle),Pitch=17,Roll=0} end}
uevr.api={find_uobject=function() return {get_class_default_object=function() return km end} end}
local reach=.12
vr.get_left_controller_index=function() return 0 end;vr.get_right_controller_index=function() return 1 end
pose=function(side) return {x=side=='r' and reach or 0,y=0,z=0} end
local function step()
    frame();pickup.bow_tick(pawn,controller,1/90)
end
local function draw()
    state.bow_trigger=false;reach=.12;step();state.bow_trigger=true;step();step()
    reach=.31;step();assert(pickup.bow.active)
end
smooth_turn.axis=0;draw()
for i=1,300 do step();assert(snapshot.yaw==88 and yaw==155) end
for i=1,10 do smooth_turn.axis=1;smooth_turn.age=0;step() end
smooth_turn.axis=0;hand_angle=-45;step();assert(snapshot.yaw==98 and yaw==53)
state.bow_trigger=false;step();assert(pickup.bow.shot)
for i=1,15 do step() end
assert(snapshot.yaw==98 and yaw==98 and not pickup.bow.aim.last_aim)
pickup.bow.shot=nil;draw()
current='itar_scroll_firebolt';step()
assert(snapshot.yaw==98 and pickup.magic_aim and not pickup.bow.aim and method==0 and modify=='false')
current='itrw_bow_hunter';draw()
assert(snapshot.yaw==98 and not pickup.magic_aim and pickup.bow.aim)
current='sword';step()
assert(yaw==98 and method==2 and modify=='true' and interp=='true')
current='itrw_bow_hunter';draw();cfg.enabled=false;step();assert(yaw==98 and not pickup.bow.aim)
cfg.enabled=true;draw();dialogue_input.active=true;step();assert(yaw==98 and not pickup.bow.aim)
dialogue_input.active=false;draw();state.native_interaction_pawn=pawn;yaw=-82;step()
assert(yaw==-82 and not pickup.bow.aim)
""")
print('PASS: spell camera heading stays steady across 300 frames, independent HMD aim and turns, release and furniture ownership')
print('PASS: 300 held bow frames, tracked aim and stick turn, release, holster, scroll handoff, VR off, dialogue and furniture')
