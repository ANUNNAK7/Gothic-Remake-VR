from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
s=(root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core=lua.execute(s)
assert lua.globals().Core.mouth_zone(21,'ItFo_Apple') == (True,False)
assert lua.globals().Core.mouth_zone(25,'ItPo_Water') == (False,False)
assert lua.globals().Core.mouth_zone(30,'ItPo_Water') == (False,True)
assert lua.globals().Core.mouth_zone(19,'ItMi_Joint_01') == (False,False)
lua.execute('''
pickup={l={}};state={grip_dt=.1};wheel={};json={dump_file=function() end}
live=function(x) return type(x)=='table' end
uevr={api={find_uobject=function() return {get_class_default_object=function() return {Conv_StringToName=function(_,s) return s end} end} end}}
''')
lua.execute(s[s.index('-- VR consumption owns'):s.index('function pickup.menu_step(')])
lua.execute('''
montage={GetPlayLength=function() return 1 end};def={};count=3;requests=0;cancels=0
pickup.consume_asset=function() return montage end
pickup.smoke=function() return 1 end
pickup.consumable_data=function() return {items={bottle='Item_Drink',ItMi_Joint_01='Item_Drug'},animations={Item_Drink={Standing='drink'},Item_Drug={Standing='smoke'}}} end
pickup.inventory_bridge=function() return {CountVRItem=function() return count end} end
pickup.runtime={QueueVRConsumption=function(self,pawn,item,actor,before,clip,wheel_food)
 assert(before==count and item==def and clip==montage);requests=requests+1;self.ConsumeSerial=requests
 self.ConsumeStatus=0;self.world=actor;self.fast=wheel_food;return requests end,
 ConsumeSwampweedBefore=0,ConsumeSwampweedAfter=40,
 CancelVRConsumption=function(self,n) if n==self.ConsumeSerial and self.ConsumeStatus==0 then cancels=cancels+1 end end}
pawn={GetCurrentMontage=function(self) return self.current end}
pickup.clear_menu=function(h) pickup.cancel_consumption(h);h.menu_def=nil;h.menu_visual=nil end
wheel.native_entries=function() return {[3]={id=count>0 and 'ItMi_Joint_01' or nil}} end
function hand(id) return {menu_id=id,menu_def=def,menu_visual={},menu_origin=3} end
function step(h,n) for i=1,n do if h.consumption then pickup.step_consumption(pawn,h,true) end end end
h=hand('bottle');assert(pickup.begin_consumption(pawn,h));local visual=h.menu_visual
assert(pickup.runtime.fast and h.consumption.duration==.5)
assert(not pickup.begin_consumption(pawn,h));assert(not pickup.begin_consumption(pawn,hand('bottle')))
step(h,2);assert(h.menu_visual==visual and requests==1)
-- An early montage exit cannot discard an outstanding request.
pawn.current=nil;step(h,2);assert(h.consumption and requests==1)
pickup.runtime.ConsumeStatus=1;step(h,2);assert(h.consumption and requests==1)
count=2;step(h,12);assert(not h.menu_def and requests==1)
-- One refill only after a verified debit from the same wheel slot.
h=hand('ItMi_Joint_01');assert(pickup.begin_consumption(pawn,h));assert(not pickup.runtime.fast and h.consumption.duration==1)
count=1;pickup.runtime.ConsumeStatus=1;step(h,12)
assert(h.menu_def and not h.consumption and h.consume_rearm and not pickup.begin_consumption(pawn,h))
h.consume_rearm=false;assert(pickup.begin_consumption(pawn,h));count=0;pickup.runtime.ConsumeStatus=1;step(h,12);assert(not h.menu_def)
-- World consumption credits then debits the same definition, including when no stock existed.
h=hand('ItMi_Joint_01');h.menu_origin=nil;h.actor={};assert(pickup.begin_consumption(pawn,h))
assert(pickup.runtime.world==h.actor and h.consumption.expected==0)
pickup.runtime.ConsumeStatus=1;step(h,12);assert(not h.menu_def and count==0)
count=3;h=hand('bottle');assert(pickup.begin_consumption(pawn,h))
pickup.step_consumption(pawn,h,false);assert(cancels==1 and not h.menu_def and count==3)
-- Native acceptance with no debit eventually clears the visual without auto-refill or retry.
h=hand('ItMi_Joint_01');assert(pickup.begin_consumption(pawn,h));local issued=requests
pickup.runtime.ConsumeStatus=1;step(h,45);assert(not h.menu_def and count==3 and requests==issued)
-- A pre-existing debit without a matching native receipt also must not refill.
h=hand('ItMi_Joint_01');assert(pickup.begin_consumption(pawn,h));issued=requests
count=2;pickup.runtime.ConsumeStatus=2;step(h,2);assert(not h.menu_def and requests==issued)
-- The observed 19 -> 19 rejection must preserve the same unlit, held unit.
count=19;h=hand('ItMi_Joint_01');local held=h.menu_visual
assert(pickup.begin_consumption(pawn,h));issued=requests
pickup.runtime.ConsumeStatus=-1;step(h,1)
assert(h.menu_visual==held and h.menu_def==def and not h.consumption and h.consume_rearm)
assert(not pickup.begin_consumption(pawn,h) and count==19 and requests==issued)
-- A puff requires withdrawal. Holding at the lips cannot emit on a timer.
h.consume_rearm=false;puffs=0;pickup.breath=function() puffs=puffs+1 end
local range=12;local old=pickup.joint_distance
pickup.joint_distance=function() return range end
local embers=0;pickup.start_ember=function() embers=embers+1 end
assert(pickup.begin_consumption(pawn,h,true));assert(embers==1)
pickup.runtime.ConsumeStatus=1;count=18
step(h,4);assert(h.menu_visual==held and h.consumption and puffs==0)
range=19;step(h,1);assert(puffs==0)
range=30;step(h,2);assert(puffs==1)
range=10;step(h,16);assert(puffs==1 and embers==1 and requests==issued+1 and h.menu_visual==held and not h.consumption)
assert(h.last_draw==pawn)
range=19;pickup.finish_draw(h,pawn);assert(puffs==1 and h.last_draw==pawn)
range=30;pickup.finish_draw(h,pawn);pickup.finish_draw(h,pawn)
assert(puffs==2 and not h.last_draw)
-- Last unit can vanish while still near the mouth. No repeat or debit on withdrawal.
h.consume_rearm=false;count=1;range=10
assert(pickup.begin_consumption(pawn,h,true));pickup.runtime.ConsumeStatus=1;count=0
step(h,16);assert(not h.menu_visual and h.last_draw==pawn)
range=30;pickup.finish_draw(h,pawn);assert(puffs==3 and count==0)
h.last_draw=pawn;pickup.finish_draw(h,{});assert(puffs==3 and not h.last_draw)
-- A button press away from the head must not ignite the cigarette.
count=1;h=hand('ItMi_Joint_01')
assert(pickup.begin_consumption(pawn,h));step(h,1);assert(not h.consumption.lit)
range=12;step(h,1);assert(h.consumption.lit and embers==3)
range=29;step(h,1);assert(puffs==3) -- withdrawal just before the native receipt
pickup.runtime.ConsumeStatus=1;count=0;step(h,2);assert(puffs==4)
pickup.cancel_consumption(h);pickup.joint_distance=old
''')
lua.execute(s[s.index('function pickup.menu_step('):s.index('pickup.settling={}')])
lua.execute('''
cfg={enabled=true};dialogue_input={active=false};menu_pointer={}
pawn.GetInventory=function() return {} end
count=3;local h=hand('bottle');local issued=requests;local visual=h.menu_visual
assert(pickup.begin_consumption(pawn,h))
pickup.runtime.ConsumeStatus=1;count=2
for i=1,4 do
 pickup.menu_step(pawn,h,'r',nil,nil,false,false)
 assert(h.menu_visual==visual and h.consumption and requests==issued+1)
end
pickup.menu_step(pawn,h,'r',nil,nil,false,false)
assert(not h.menu_visual and not h.consumption and count==2 and requests==issued+1)
''')
lua.execute(s[s.index('function pickup.track_throw('):s.index('function pickup.drop_item(')])
# Exercise the physical-hand entry with an already attached loose item.
lua.execute(s[s.index('function pickup.step(pawn,side,driver,obj)'):s.index('    if h.attached and live(h.actor) then return end',s.index('function pickup.step(pawn,side,driver,obj)'))]+'end')
lua.execute('''
rig={}  -- The extracted pickup.step shares the production hand rig.
cfg={enabled=true};dialogue_input={active=false};stable_body={tracker={K2_GetComponentLocation=function()return {x=0,y=0,z=9}end}}
state.grip_r=true;state.ticks=10;diagnostic_vec=function(v)return v end
local distance=40;local obj={GetSocketLocation=function()return {x=distance,y=0,z=0}end}
pickup.attach_menu_visual=function(p,h,side,driver,o,id,d,slot)
 assert(id=='bottle' and d==def and slot==nil);h.menu_visual={SetActorHiddenInGame=function()end}
end
pickup.r={actor={},loose_def=def,loose_id='bottle',down=true,attached=true}
local old=requests
pickup.step(pawn,'r',{wrist='w'},obj);assert(requests==old)
distance=12;pickup.step(pawn,'r',{wrist='w'},obj)
assert(requests==old+1 and pickup.r.consumption.world and pickup.r.menu_origin==nil)
assert(not pickup.runtime.fast and pickup.r.consumption.duration==1)
pickup.step(pawn,'r',{wrist='w'},obj);assert(requests==old+1)
''')
data=lua.execute((root/'scripts/gothic_consumable_data.lua').read_text(encoding='utf-8'))
assert data['items']['ItFo_Soup']=='Item_Food_Bowl'
assert data['items']['ItMi_Joint_01']=='Item_Drug'
native=(root/'native/GothicVRBridge/Script/GothicVRInventoryBridge.as').read_text(encoding='utf-8')
bowls=native[native.index('void EnableVRBowls()'):native.index('TSubclassOf<UItemDefinition> GetSlotItem')]
assert sum('UItFo_' in line and '.AddItemSpec(GameplayTag::Item_Property_QuickConsumable);' in line
           for line in bowls.splitlines())==9
assert data['items']['ItMi_Lute'] is None
assert not (root/'native/GothicVRBridge/ScriptPatches/vr_bowl_quickslots.patch').exists()
runtime=(root/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
dispatch=runtime[runtime.index('void DispatchConsumeOnce('):runtime.index('void ConsumptionTick()')]
tick=runtime[runtime.index('void ConsumptionTick()'):runtime.index('UPROPERTY() TArray<FGothicVRBodyInput> FistHits;')]
assert (dispatch+tick).count('ConsumeItemOfKind(')==1
assert dispatch.index('ClearConsumeRequest(')<dispatch.index('Now == Available - 1')<dispatch.index('Now != Available')<dispatch.index('ConsumeItemOfKind(')
assert tick.index('AddItemOfClass')<tick.index('ConsumeBefore + 1')<tick.index('RemoveForever()')
joint=tick[tick.index('if (ItemClass == UItMi_Joint_01'):tick.index('Hero.PlayAnimMontage(')]
assert all('UItMi_Joint_0'+str(i)+'::StaticClass()' in joint for i in range(1,4))
assert joint.index('GetVRSwampweedLevel()')<joint.index('DispatchConsumeOnce(')<joint.index('return;')
assert joint.index('DispatchConsumeOnce(')<joint.index('ConsumeSwampweedAfter = GetVRSwampweedLevel()')
assert 'ConsumeSwampweedSampleAt = GetGameTimeSinceCreation() + 1.0f;' in joint
owner_change=runtime.split('if (Hero != Player)',1)[1].split('Hero = Cast<AGothicCharacter>(Player)',1)[0]
assert 'ConsumeSwampweedSampleAt = -1.0f;' in owner_change.split('}')[0]
assert 'ConsumeSwampweedAfter = GetVRSwampweedLevel();' in runtime[runtime.index('void Tick(float DeltaSeconds)'):runtime.index('void SuspendOwner()')]
assert 'Hero.GetCurrentMontage() == ConsumeMontage' in tick
assert 'Hero.PlayAnimMontage(ConsumeMontage, ConsumePlayRate,' in tick
print('PASS: serialized inventory and loose consumption, delayed debit, interrupted montage, cancellation, same-slot refill, no duplicate debit')
