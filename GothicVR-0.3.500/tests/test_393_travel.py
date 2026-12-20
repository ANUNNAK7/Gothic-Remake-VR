"""Travel runes retain the usual trigger and camera ownership, without a projectile or reparenting VFX."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text('utf8')
vm=LuaRuntime()
vm.execute('pickup={};Core={wrap_angle=function(v)return v end}')
vm.execute(src[src.index('function pickup.end_magic('):src.index('function pickup.update_camera_turn(')])
vm.execute("""
local ray,fx,restores,clears,yaw=0,0,0,0,0
state={ticks=1};cfg={enabled=true};dialogue_input={}
menu_pointer={placement={play_view=function(v)assert(not v) end},setting=function(_,v)return v end}
stable_body={tracker={K2_GetComponentRotation=function()return {Yaw=41}end}}
vr={get_aim_method=function()return 2 end,set_aim_method=function()end,set_mod_value=function()end}
live=function(o)return type(o)=='table'end
pickup.magic_item=function()return false end
pickup.restore_magic_effects=function()restores=restores+1 end
pickup.magic_pose=function()ray=ray+1 end
pickup.cast_emitters=function()fx=fx+1 end
pickup.inventory_bridge=function()return {ClearVRChainView=function()clears=clears+1 end}end
local id='ItAr_Rune_ChainLightning'
local def={get_full_name=function()return '/Script/Angelscript.'..id end}
local carry={GetEquippedItemDefinition=function()if id then return def end end, GetItemVisual=function()return {}end}
local pawn={GetCarryComponent=function()return carry end,GetInventory=function()return {}end}
local pc={GetControlRotation=function()return {Yaw=yaw} end,SetControlRotation=function(_,r)yaw=r.Yaw end}
local probes=0
pickup.runtime={CheckVRTravel=function(_,player)assert(player==pawn and id:find('Teleport'));probes=probes+1 end}
local function step()
 pickup.magic_tick(pawn,pc,1/90);pickup.present_magic(pawn)
end
step();assert(pickup.chain_ready and ray==1 and fx==1)
pickup.chain_submitted=true
for _,name in ipairs({'ItAr_Rune_TeleportToSwampCamp','ItAr_Scroll_TeleportToOrcCementery'}) do
 id=name
 for i=1,900 do
  state.magic_cast=i>30 and i<580
  step()
  assert(state.magic_ready and state.magic_holding and yaw==41 and not pickup.chain_ready)
 end
end
assert(clears==1 and restores==2 and ray==1 and fx==1)
assert(probes>150 and probes<170)
local counted=probes
id='ItAr_Rune_Heal';step();assert(ray==2 and fx==2 and probes==counted)
id=nil;step();assert(not state.magic_ready and not pickup.magic_aim)
id='ItAr_Rune_TeleportToSwampCamp';step();assert(not pickup.chain_ready and ray==2 and fx==2)
state.menu_active=true;step();assert(not state.magic_ready)
state.menu_active=false;id='ItAr_Rune_ChainLightning';step()
assert(pickup.chain_ready and ray==3 and fx==3)
""")
print('PASS travel rune/scroll transition, no projectile calls, held action, focus release and next spell')

