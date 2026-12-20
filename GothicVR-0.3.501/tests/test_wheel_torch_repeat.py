"""Exercise adjacent empty slot 6, assigned torch slot 7, three releases and the empty reserve."""
from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text('utf-8')
vm=LuaRuntime()
vm.execute("""
wheel={};pickup={};Core={social_hands=function()return false end}
function Core.distance(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
""")
vm.execute(source[source.index('function wheel.target('):source.index('function wheel.report_open(')])
vm.execute(source[source.index('function pickup.menu_step('):source.index('pickup.settling={}')])
vm.execute("""
local qty,drops,debited=3,0,0
local held,deny,hand={},false,{x=4.5,y=0,z=0}
local name='ItMw_1H_Torch'
local def={get_full_name=function()return name end,get_class_default_object=function()return {} end}
local inv={CountItemsOfClass=function(_,c,k)assert(c==def);return k==4 and qty or 0 end,
    RemoveItemOfClass=function(_,c,n,k)assert(c==def and n==1 and k==4 and qty>0);qty=qty-1;debited=debited+1;return 1 end}
local pawn={GetInventory=function()return inv end}
local hero_tracker={}
local function reopen()
 wheel.open=true;wheel.tracker=hero_tracker;wheel.ids={[7]=name,[8]='ItFo_Apple'}
 wheel.classes={[7]=def};wheel.points={}
 for i=1,11 do wheel.points[i]={x=100*i,y=0,z=0} end
 wheel.points[6].x=0;wheel.points[7].x=10;wheel.points[8].x=20;wheel.points[11].x=40
end
state={};cfg={enabled=true};dialogue_input={};menu_pointer={}
stable_body={tracker=hero_tracker};wheel.hand_point=function()return hand end
wheel.close=function()wheel.open=false end;wheel.is_weapon=function()return false end
local bridge={GetSlotItem=function(_,p,k,s)assert(p==pawn and k==5 and s==4);return qty>0 and def or nil end}
pickup.inventory_bridge=function()return bridge end
local last
json={dump_file=function(file,event)if file:find('wheel_grip') then last=event end end}
live=function(o)return type(o)=='table' end
pickup.consumable_data=function()return {items={}} end
pickup.attach_menu_visual=function(_,h)
 h.menu_visual={RootComponent={K2_GetComponentToWorld=function()return {} end}}
 if deny then error('unavailable held visual')end
end
pickup.clear_menu=function(h)h.menu_def=nil;h.menu_visual=nil end
pickup.at_shoulder=function()return false end;pickup.torch_class=function()return {}end
pickup.torch_stage=function()end;pickup.transfer_torch_flame=function()return true end
pickup.torch=function(_,is_held,lit)assert(not is_held and lit)end
pickup.drop_item=function()drops=drops+1 end
rig={actors={}}
local stats={BeginDeferredActorSpawnFromClass=function()return {
 get_class=function()return {find_function=function()return true end}end,
 GetItemDefinition=function()return nil end,
 SetActorHiddenInGame=function()end,SetActorEnableCollision=function()end,
 K2_DestroyActor=function()error('unexpected rejected world spawn')end
}end,FinishSpawningActor=function()end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return stats end}end}}
local function click()return pickup.menu_step(pawn,held,'r',{wrist='w'},{},true,true) end
reopen()
assert(wheel.target({x=.5,y=0,z=0},10)==nil)
assert(wheel.target({x=15.5,y=0,z=0},10)==8)
assert(wheel.target({x=40,y=0,z=0},10)==11)
deny=true;click()
assert(wheel.open and not held.menu_visual and qty==3 and last.stage=='torch_attach_error')
deny=false
for i=1,3 do
 reopen();click()
 assert(not wheel.open and held.menu_def==def and held.menu_origin==7 and qty==4-i)
 pickup.menu_step(pawn,held,'r',{},{},false,false)
 assert(drops==i and debited==i and qty==3-i)
end
reopen();click() -- stale icon after the last world drop
assert(wheel.open and last.stage=='torch_slot_changed' and not held.menu_visual and drops==3 and qty==0)
""")
print("PASS: empty neighbor, occupied neighbor, map, failed held spawn, three torch drops, exhausted reserve")
