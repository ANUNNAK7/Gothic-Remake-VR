from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute('pickup={l={},r={}};live=function(x)return type(x)=="table" end')
start = source.index('function pickup.prepare_torch_drop(')
lua.execute(source[start:source.index('-- Both shipped torch actors', start)])
start = source.index('function pickup.step(')
lua.execute(source[start:source.index('-- Identify the input', start)])
lua.execute("""
local world={get_class=function()return {find_property=function(_,name)return name=='OnGroundFireDuration' end} end}
local child={}
local glowing={}
pickup.torch_meshes={[world]={child=child}}
local called=0
pickup.runtime={QueueVRGroundTorch=function(_,actor,wick,was_already_lit)
    assert(actor==world and wick==child and was_already_lit==false);called=called+1
end}
pickup.torch_segment=function(actor)return {},{},actor==glowing end
json={dump_file=function()end}
assert(pickup.transfer_torch_flame(glowing,world) and world.OnGroundFireDuration>3600)
pickup.torch(world,false,true)
pickup.torch(world,false,false);pickup.torch(world,true,true);assert(called==1)
pickup.torch_segment=function()error('visual destroyed')end
assert(pickup.transfer_torch_flame(glowing,world)==false)

local hidden,releases,spawned=true,0,0
local visual={SetActorHiddenInGame=function(_,v)hidden=v end}
local def={}
local pawn={};local driver={wrist='w'};local obj={}
wheel={};cfg={enabled=true};menu_pointer={};dialogue_input={};rig={};stable_body={}
pickup.track_throw=function()end
pickup.menu_step=function(_,h,side,d,o,down,pressed)
    assert(not pressed)
    if not down then releases=releases+1;h.menu_visual=nil;h.menu_def=nil end
end
for _,side in ipairs({'l','r'}) do
    pickup[side]={menu_visual=visual,menu_id='ItMw_1H_Torch',menu_def=def,down=true}
    state={ticks=5,native_hands='pickup',interacting=true}
    state['control_grip_'..side]=true;state['grip_'..side]=false
    local before=releases
    pickup.step(pawn,side,driver,obj)
    assert(pickup[side].menu_visual==visual and not hidden and releases==before)
    state.native_hands=nil
    pickup.step(pawn,side,driver,obj)
    assert(pickup[side].menu_visual==visual and not hidden and releases==before)
    state.interacting=false;state['control_grip_'..side]=false
    pickup.step(pawn,side,driver,obj)
    assert(not pickup[side].menu_visual and releases==before+1)
end
""")
native = (root / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
watch = native[native.index('void QueueVRGroundTorch'):native.index('bool Ready() const')]
assert 'Hit.GetPhysMaterial().GetName()' in watch
assert 'n"PM_Mud"' in watch and 'n"PM_Water"' in watch
assert 'BindUFunction' not in watch and 'ExecuteIfBound' not in watch
assert 'MagicScript::IsWater(Other)' in watch and 'Watch.Item.GetOverlappingActors(Overlaps)' in watch
assert 'VRGroundFlameVisible = !FireActor.bHidden && Flame.IsVisible() && Flame.IsActive()' in watch
assert 'Watch.LastVisible = VRGroundFlameVisible' in watch
lua.execute("""
local writes=0
local actor={ToExtinguish=true,get_class=function()
    return {find_property=function(_,name)return name=='ToExtinguish' end}
end}
local pending=actor
local runtime={VRGroundFadeRequests=1,GetVRPendingTorchFade=function()return pending end,
    AcknowledgeVRTorchFade=function(_,a,done)assert(a==pending and done);writes=writes+1;pending=nil end}
pickup.torch_landing_watch=runtime
pickup.clear_pending_torch_fades(runtime,.05)
assert(not actor.ToExtinguish and writes==1)
pickup.clear_pending_torch_fades(runtime,1);assert(writes==1)
local resolves=0
pickup.menu_class=function()resolves=resolves+1;return {} end
local pawn={}
local held=pickup.torch_class(pawn,'ItMw_1H_Torch',{},false)
local drop=pickup.torch_class(pawn,'ItMw_1H_Torch',{},true)
assert(resolves==2 and held~=drop)
assert(held==pickup.torch_class(pawn,'ItMw_1H_Torch',{},false) and resolves==2)
assert(held~=pickup.torch_class({},'ItMw_1H_Torch',{},false) and resolves==3)
""")
assert 'GetAttachParentActor()' in watch and 'GetWorld() != GetWorld()' in watch
print('PASS: physical grip through native A pickup, ordinary release on both hands and one-way flame transfer')
