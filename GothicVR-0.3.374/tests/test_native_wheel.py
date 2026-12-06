from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
wheel={nodes={},icons={}};state={ticks=1};json={dump_file=function() end}
live=function(x) return type(x)=='table' end
local function cls(id) return {get_full_name=function() return 'ASClass /Script/Angelscript.'..id end} end
local function item(id,slot) return {m_Id=slot,m_SlotData={m_ItemDefinition=cls(id),m_ItemCount=1}} end
items={[3]={item('ItMw_Sword',0)},[4]={},[5]={item('ItFo_Apple',0),item('ItAr_Rune_Fire',2)}}
container={GetItemsInConst=function(_,kind) return nil end} -- Actual UEVR struct-array limitation
bridge={GetSlotItem=function(_,actor,kind,slot)
 for _,v in ipairs(items[kind]) do if kind~=5 or v.m_Id==slot then return v.m_SlotData.m_ItemDefinition end end
end,GetSlotID=function(_,actor,kind,slot)
 for _,v in ipairs(items[kind]) do if kind~=5 or v.m_Id==slot then return v.m_Id end end
 return -1
end}
library={GetContainerDataModule=function() return container end}
uevr={api={find_uobject=function(_,name)
 if (name=='ASClass /Script/Angelscript.GothicVRInventoryBridge' or name=='Class /Script/Angelscript.GothicVRInventoryBridge') then return {get_class_default_object=function() return bridge end} end
 if name=='Class /Script/G1R.DataModuleLibrary' then return {find_function=function() return true end,get_class_default_object=function() return library end} end
 return {}
end}}
for i=1,10 do
 wheel.nodes[i]={SetVisibility=function(self,v) self.visible=v end,CreateDynamicMaterialInstance=function(self)
  return {SetTextureParameterValue=function(_,key,tex) self.texture=tex.name end}
 end}
end
calls=0;closed=false
pawn={GetInventory=function() return {EquipItem=function(_,kind,slot) calls=calls+1;last_kind=kind;last_slot=slot;return true end} end}
''')
lua.execute(s[s.index('function wheel.container(pawn)'):s.index('function wheel.read_icons(pawn)')])
lua.execute('''
wheel.icon=function(id) if not id then return nil,'' end;return {name=id},id end
wheel.close=function() closed=true end
wheel.read_native(pawn)
assert(wheel.ids[1]=='ItMw_Sword' and wheel.ids[3]=='ItFo_Apple' and wheel.ids[5]=='ItAr_Rune_Fire')
assert(wheel.ids[2]==nil and wheel.ids[4]==nil)
items[5][1].m_SlotData.m_ItemDefinition={get_full_name=function() return 'ASClass /Script/Angelscript.ItFo_Carrot' end}
items[5][2]=nil
wheel.read_native(pawn)
assert(wheel.ids[3]=='ItFo_Carrot' and wheel.nodes[3].texture=='ItFo_Carrot')
assert(wheel.ids[5]==nil and not wheel.nodes[5].visible)
local ok=pcall(wheel.draw_weapon,pawn,3,'ItFo_Apple');assert(not ok and calls==0)
assert(wheel.draw_weapon(pawn,1,'ItMw_Sword'));assert(calls==1 and last_kind==3 and last_slot==0 and closed)
closed=false
local already_drawn={GetInventory=function() return {EquipItem=function() assert(closed);return false end} end}
assert(not wheel.draw_weapon(already_drawn,1,'ItMw_Sword') and closed)
wheel.ids[2]='ItRw_Bow'
local empty_ok=pcall(wheel.draw_weapon,pawn,2,'ItRw_Bow');assert(not empty_ok and calls==1)
items[5][2]={m_Id=4,m_SlotData={m_ItemDefinition={get_full_name=function() return 'ASClass /Script/Angelscript.HumanFists' end},m_ItemCount=1}}
wheel.read_native(pawn)
assert(wheel.ids[3]=='ItFo_Carrot' and wheel.ids[7]==nil)
wheel.native_entries=function() error('Unavailable reflected slot payload') end
wheel.ids[1]='ItRw_Bow'
assert(wheel.draw_weapon(pawn,1,'ItRw_Bow'));assert(last_kind==4 and last_slot==0)
wheel.ids[6]='ItAr_Rune_Fire'
assert(wheel.draw_weapon(pawn,6,'ItAr_Rune_Fire'));assert(last_kind==5 and last_slot==3)
local mismatch=pcall(wheel.draw_weapon,pawn,6,'ItMw_Sword');assert(not mismatch)
''')
print('PASS: authoritative inventory, sparse quickslots, replacement icon, emptied slot and verified native draw without item duplication')



