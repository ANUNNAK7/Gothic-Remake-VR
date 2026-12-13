"""Exercise the actual A handler, VR item picker and B-wheel deferred dispatch on both hands."""
from pathlib import Path
import re
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text("utf8")
icons = (root / "scripts/gothic_inventory_icons.lua").read_text("utf8")
stools = (root / "native/GothicVRBridge/Script/GothicVRStools.as").read_text("utf8")
vm = LuaRuntime()
vm.execute("Core={};pickup={};wheel={};stable_body={};state={};cfg={enabled=true};dialogue_input={}")
vm.execute(src[src.index("function Core.pipe_button("):src.index("function Core.world_pickup_button(")])
vm.execute(src[src.index("function pickup.pipe_target("):src.index("\nfunction ", src.index("function pickup.menu_step(")+10)])
vm.execute(icons[icons.index("local function needs_owned_picker("):icons.index("function Icons.assignment(")] + "is_owned=needs_owned_picker")
vm.execute("function flush(pawn)\n" + src[src.index("        if state.pipe_place then"):src.index("        local owns_slots=cfg.enabled",src.index("        if state.pipe_place then"))] + "end")
vm.execute("""
json={dump_file=function()end}
local pawn={K2_GetActorLocation=function()return {X=30,Y=9,Z=10}end,GetInventory=function()return {}end}
local actor={}
local active=actor
function live(obj)return type(obj)=='table'end
function engine_vec(x,y,z)return {X=x,Y=y,Z=z}end
pickup.gaze={focus=function()return active end}
local queried,used,packed,placed=0,0,0,0
pickup.runtime={
 GetVRPipeFocus=function(_,p) assert(p==pawn);queried=queried+1;return active end,
 QueueVRUsePipe=function(_,p,a) assert(p==pawn and a==actor);used=used+1 end,
 QueueVRCollectPipe=function(_,p,a) assert(p==pawn and a==actor);packed=packed+1 end,
 QueueVRPlaceStool=function(_,p,s,v,n)
  assert(p==pawn and s==wheel.slot-3 and n==wheel.variant and math.abs(v.X-30)<.001 and v.Y==109 and v.Z==10)
  placed=placed+1
 end}
for i=1,90 do pickup.pipe_target(pawn,true,1/90) end
assert(queried<=13 and state.pipe_focus==actor)
local function press(t,down)
 local pad={wButtons=16+(down and 4096 or 0)}
 Core.pipe_button(pad,state,true,t)
 pickup.pipe_target(pawn,true,.016)
 assert(pad.wButtons==16)
end
press(0,true);press(.15,false)
press(1,true);press(1.64,true);assert(used==1 and packed==0)
press(1.66,true);press(2,true);press(2.5,false);assert(packed==1 and used==1)
press(3,true);active=nil;press(3.1,true);press(4,false);assert(packed==1)
state.hmd_active=true
stable_body.tracker={K2_GetComponentRotation=function()return {Yaw=90}end}
wheel.tracker=stable_body.tracker
wheel.target=function()return wheel.slot end
wheel.hand_point=function()return {}end
wheel.close=function()wheel.open=false end
local expected=0
for _,side in ipairs({'l','r'}) do
 for index=1,4 do
  wheel.variant=index
  local id='ItMi_VRStool'..index
  assert(is_owned('/Script/Angelscript.'..id))
  for i=3,10 do
   wheel.ids={[i]=id};wheel.slot=i;wheel.open=true
   assert(pickup.menu_step(pawn,{},side,{},nil,true,true))
   assert(not wheel.open and state.pipe_place.id==id)
   flush(pawn);flush(pawn);expected=expected+1
   assert(not state.pipe_place and placed==expected)
  end
 end
end
for _,v in ipairs({'0','5','11','1a',''}) do assert(not is_owned('/Script/Angelscript.ItMi_VRStool'..v)) end
for _,blocked in ipairs({'menu_active','loading_menu','changed'}) do
 wheel.open=true
 pickup.menu_step(pawn,{},'r',{},nil,true,true)
 state.menu_active=blocked=='menu_active';dialogue_input.active=blocked=='loading_menu'
 flush(blocked=='changed' and {} or pawn)
 assert(placed==expected and not state.pipe_place)
end
""")
origins = re.findall(r'Name==n"([^"]+)"',stools.split("bool FreeOrigin(")[1].split("FString MeshPath(")[0])
assert len(set(origins)) == len(origins)==90
assert "IO_NC_CHAIR_33" in origins and "IO_NC_CHAIR_32" not in origins
assert not any("RoundStool4" in name or "Entry" in name for name in origins)
assert "Interactive_Chair_RoundStool4_C" not in stools and "SM_Cutting_Stump" not in stools
print("PASS 392 stool: 64 wheel transfers, A short/hold/change focus, 90 origins, unchanged poll cadence")

