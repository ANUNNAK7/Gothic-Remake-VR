from pathlib import Path
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text('utf8')
vm=LuaRuntime()
vm.globals().Core=vm.execute(src)
vm.execute("pickup={};wheel={};state={};cfg={enabled=true};json={dump_file=function()end};live=function(v)return type(v)=='table'end")
vm.execute(src[src.index('-- VR consumption owns'):src.index('function pickup.menu_step(')])
vm.execute(src[src.index('function pickup.menu_step('):src.index('pickup.settling={}')])
vm.execute("""
local tracker={GetComponentLocation=function()end,K2_GetComponentLocation=function()return {x=0,y=0,z=9} end}
stable_body={tracker=tracker};wheel.tracker=tracker
diagnostic_vec=function(p)return {x=p.x,y=p.y,z=p.z} end
local pos={};local obj={GetSocketLocation=function()return pos end}
local driver={wrist='w'}
local pawn={GetInventory=function()return {}end,GetCurrentMontage=function()end}
local clip={GetPlayLength=function()return 1 end}
local calls,count=0,30
pickup.inventory_bridge=function()return {CountVRItem=function()return count end}end
pickup.consume_asset=function()return clip end
pickup.hide_native_item=function()end
pickup.attach_menu_visual=function(p,h)h.menu_visual={}end
pickup.clear_menu=function(h)pickup.cancel_consumption(h);h.menu_visual=nil;h.menu_def=nil end
pickup.runtime={CancelVRConsumption=function()end,QueueVRConsumption=function(self,p,d,a,n,m,fast,seated)
 assert(n==count and m==clip and fast and seated==(state.seated==true))
 calls=calls+1;self.ConsumeSerial=calls;self.ConsumeStatus=0;return calls
end}
wheel.hand_point=function()return pos end;wheel.target=function()return 2 end
wheel.is_weapon=function()return false end;wheel.close=function()wheel.open=false end
dialogue_input={};menu_pointer={}
local function tick(h,x,y,select)
 state.ticks=state.ticks+1;pos={x=x,y=y,z=0}
 pickup.menu_step(pawn,h,'r',driver,obj,true,select or false)
end
for _,id in ipairs({'ItFo_Potion_Booze','ItFo_Potion_Health_03','ItFo_Apple'}) do
 local h={};state.seated=id=='ItFo_Apple';state.furniture_pawn=state.seated and pawn or nil
 state.grip_dt=1/30;state.ticks=0;wheel.open=true;wheel.classes={[2]={}};wheel.ids={[2]=id}
 local before=calls
 tick(h,-17,20,true) -- first grasp is in the hysteresis band, 26.2 cm
 tick(h,17,20) -- both frames outside; the segment passes within 20 cm
 assert(calls==before+1 and h.consumption)
 for i=1,5 do tick(h,0,20) end
 assert(calls==before+1)
 count=count-1;pickup.runtime.ConsumeStatus=1
 for i=1,22 do if h.menu_def then tick(h,0,20) end end
 assert(not h.menu_def and calls==before+1)
end
for _,case in ipairs({{y=23,tick=1,dt=1/30},{y=20,tick=3,dt=1/30},{y=20,tick=1,dt=.3},{y=20,tick=1,dt=.005}}) do
 local h={};assert(not Core.mouth_entry(h,{x=-17,y=case.y,z=0},'ItFo_Apple',0,case.dt,false))
 assert(not Core.mouth_entry(h,{x=17,y=case.y,z=0},'ItFo_Apple',case.tick,case.dt,false))
end
for _,result in ipairs({-1,1}) do
 local h={};state.seated=false;state.furniture_pawn=nil
 state.grip_dt=1/30;state.ticks=0;wheel.open=true;wheel.classes={[2]={}};wheel.ids={[2]='ItFo_Potion_Booze'}
 local before,stack=calls,count
 tick(h,32,0,true);tick(h,15,0);assert(calls==before+1)
 pickup.runtime.ConsumeStatus=result
 for i=1,120 do tick(h,15,0) end
 assert(not h.menu_def and calls==before+1 and count==stack)
 -- A separate deliberate gesture is a new transaction, even after an earlier refusal.
 wheel.open=true;tick(h,32,0,true);tick(h,15,0)
 assert(calls==before+2 and h.consumption);pickup.runtime.ConsumeStatus=1
 for i=1,8 do tick(h,15,0) end -- accepted, debit arrives later
 count=count-1
 for i=1,90 do tick(h,15,0) end
 assert(not h.menu_def and count==stack-1 and calls==before+2)
end
for _,result in ipairs({-1,1}) do
 local h={};state.grip_dt=1/30;state.ticks=0;wheel.open=true;wheel.classes={[2]={}};wheel.ids={[2]='ItFo_Potion_Health_02'}
 local before,stack=calls,count
 tick(h,32,0,true);tick(h,15,0);pickup.runtime.ConsumeStatus=result
 for i=1,150 do tick(h,15,0) end
 assert(h.menu_def and not h.consumption and count==stack and calls==before+1)
 tick(h,32,0);tick(h,15,0);assert(h.consumption and calls==before+2)
 count=count-1;pickup.runtime.ConsumeStatus=1
 for i=1,45 do tick(h,15,0) end
 assert(not h.menu_def and count==stack-1 and calls==before+2)
end
local h={consume_rearm=true}
for i=1,10 do assert(not Core.mouth_entry(h,{x=20+i%3,y=0,z=0},'ItFo_Apple',i,.02,false)) end
assert(not Core.mouth_entry(h,{x=32,y=0,z=0},'ItFo_Apple',11,.02,false))
assert(Core.mouth_entry(h,{x=21,y=0,z=0},'ItFo_Apple',12,.02,false))
""")
print("PASS: wheel to mouth for rice schnapps, healing potion and seated food, one request/debit, pass-by and discontinuity guards")
