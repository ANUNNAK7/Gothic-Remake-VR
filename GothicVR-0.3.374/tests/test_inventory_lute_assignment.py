"""The ray selects the already-assigned lute while CommonUI's cursor points at a herb."""
from pathlib import Path

from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
main = (scripts / "gothic_vr.lua").read_text("utf-8")
resolver = main[main.index("        local function get_source(panel,view,grid,data)"):
                main.index("        local projected,mouse,slate")]
vm = LuaRuntime()
vm.globals().icons = vm.execute((scripts / "gothic_inventory_icons.lua").read_text("utf-8"))
vm.globals().resolve = vm.execute(resolver + "\nreturn get_source")
vm.execute("""
local pc,pawn={},{}
function live(obj)return type(obj)=='table' end
local function definition(id)
    return {get_full_name=function()return id end,get_class_default_object=function()
        return {HasItemSpec=function()return true end}
    end}
end
local lute,herb,joint=definition('ASClass /Script/Angelscript.ItMi_Lute'),definition('ItFo_Plants_Seraphis_01'),definition('ItMi_Joint_03')
local slots={[1]=joint,[3]=lute}
local resident={get_full_name=function()return 'Texture2D /Game/UI/Textures/ItemIcons/T_ItemIcon_ItMi_Lute.T_ItemIcon_ItMi_Lute' end}
local bridge={GetVRResidentInventoryIcon=function()return resident end,
    GetSlotItem=function(_,hero,k,s)assert(hero==pawn and k==5);return slots[s] end}
pickup={inventory_bridge=function()return bridge end};state={session_pawn=pawn}
uevr={api={find_uobject=function(_,name)
    if name:find('ItMi_Lute') then return lute end
    return {get_class_default_object=function()return {Conv_StringToName=function(_,n)return n end}end}
end}};StructObject={new=function()return {}end}
local lute_data={m_Pos=0,m_InventoryType=0,m_Amount=1,m_CanBeClicked=true,m_IsEmpty=false}
local origin_type,origin_pos=5,3
function bridge:GetVRLuteSource(owner,d)
    assert(owner==pawn and d==lute_data)
    return {X=origin_type,Y=origin_pos}
end
function bridge:GetVRBedrollSource()return {X=-1,Y=-1} end
local herb_data={m_Pos=2,m_InventoryType=0,m_Amount=1,m_CanBeClicked=true,m_IsEmpty=false}
local grid={};local tile={IsVisible=function()return true end,['Inventory Slot Data']=lute_data}
local view={TileView_Grid=grid,IsVisible=function()return true end,
    GetHoveredOrSelectedItem=function()return herb_data end,GetIndexForItem=function(_,d)assert(d==lute_data);return 0 end,
    GetItemAt=function(_,i)if i==0 then return lute_data else return herb_data end end}
local selected=herb;local first_clicks=0
function view:GetNumItems() return 6 end
function view:SetCurrentIndex(i)assert(self:GetItemAt(i)==lute_data);self.index=i end
local panel={TileView_Items=view,GetOwningPlayer=function()return pc end,IsWearableEquipmentMode=function()return false end,
    LastItemClicked=2,GetItemVirtualDataByPos_Implementation=function()
        return {m_Id=82,m_InventoryType=0,m_SlotData={m_ItemDefinition=herb}}
    end}
local handler='BndEvt__W_Inventory_Main_TileView_Items_K2Node_ComponentBoundEvent_0_ItemClickedEventBP__DelegateSignature'
panel.get_class=function()return {find_function=function(_,name)return name==handler end}end
panel[handler]=function(self,button,i,data)
    assert(self==panel and button==1 and i==view.index and data==lute_data)
    selected=lute;first_clicks=first_clicks+1
end
local dest={ItemPos=3,IsVisible=function()return true end};local calls=0
local bar={Slot_Equipable1=dest,GetOpenedFromState=function()return 4 end,IsSlotActive=function(_,p)return p==3 end}
function bar:ReceiveInventoryItemClicked(pos,kind)assert(kind==origin_type and pos==origin_pos);selected=lute end
function bar:EquipInSlot(pos)
    assert(pos==3 and selected==lute);slots[1]=selected;slots[3]=nil;calls=calls+1
end
local logs={};local hit=tile
local queued,cancelled=0,0
local quantities={}
local replaced,stack
local expected_picker=lute:get_full_name()
local picker_enabled,picker_visible,picker_closed=false,false,0
local assign=icons.assignment(live,function(g)return g==grid end,resolve,function(kind,slot)
    assert(kind==5);return slots[slot] and slots[slot]:get_full_name(),quantities[slot]
end,function(r)logs[#logs+1]=r end,function(w)return w==hit or w==grid end,function()return {tile} end,
    function(_,_,id)assert(id==expected_picker);return origin_pos,origin_type end,function(editor,kind,pos,target,button,id,before,count)
        assert(editor==bar and kind==origin_type and pos==origin_pos and target==1 and button==3)
        assert(id==expected_picker)
        replaced,stack=before,count
        queued=queued+1;return true
    end,function()cancelled=cancelled+1 end,{
        request=function(page,kind,pos,id)
            assert(page==panel and kind==origin_type and pos==origin_pos)
            assert(id==expected_picker)
            picker_visible=picker_enabled;return picker_visible
        end,
        ready=function()return picker_visible end,
        matches=function(w)return picker_visible and w==bar end,
        close=function()picker_visible=false;picker_closed=picker_closed+1 end})
local menu={menu_kind='inventory',scan_pc=pc,candidates={{info={'inventory'},widget=panel}}}
local function frame(button)
    local packet={active=true,down=button,u=.3,v=.6}
    assign(menu,packet,.04);return packet
end
-- X was recognized before menu.widget became mounted. Do not use the OS hover
-- (herb) or the stale virtual row (herb) in place of the ray's real grid item.
frame(false);assert(not frame(true).down);assert(not frame(false).down and first_clicks==1)
assign(nil,{controller=pc,at=os.clock()})
assign({scan_pc=pc,menu_kind=nil},{active=false},.04) -- final packet of the same closed-stack tick
menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
-- The desktop pointer moves again. The source must be resupplied on commit.
selected=herb;assert(not frame(true).down);frame(false);for _=1,8 do frame(false) end
local r=logs[#logs]
assert(calls==1 and r.stage=='slot_changed' and r.selected_matches and r.source_route=='ray_tile')
assert(r.expected==lute:get_full_name() and r.before=='ItMi_Joint_03' and r.after==r.expected)
assert(r.source_type==5 and r.source_pos==3 and r.editor_pos==3 and r.slot==1 and r.wheel_index==4)
-- The live 307 report places the instrument in MeleeSlot/0. The row is
-- allowed to bind even when native use-on-click is disabled.
for step,origin in ipairs({{3,0},{0,37}}) do
    origin_type,origin_pos=origin[1],origin[2]
    view.GetIndexForItem=function() return -1 end -- virtualized grid has no index yet
    assign(nil);menu.menu_kind='inventory';menu.widget=panel
    hit=tile;slots[1]=joint;selected=herb;lute_data.m_CanBeClicked=false
    frame(false);assert(not frame(true).down)
    for _=1,25 do assert(not frame(true).down) end -- ordinary 1 s trigger hold
    frame(false)
    for _=1,4 do frame(false) end
    menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
    assert(not frame(true).down);frame(false);for _=1,8 do frame(false) end
    local result=logs[#logs]
    assert(result.selected_matches and result.source_type==origin_type and result.source_pos==origin_pos)
    assert(first_clicks==1+step)
end
-- Actual 309 transition: inventory lost focus for 1.12 s and the editor
-- still had ragout selected when the second trigger press arrived.
local clock=100;os.clock=function() return clock end
local function capture()
    assign(nil);menu.menu_kind='inventory';menu.widget=panel;menu.input_age=0
    hit=tile;slots[1]=joint;selected=herb
    frame(false);frame(true);frame(false)
    menu.input_age=.4;frame(false);frame(false)
    assign(nil,{controller=pc,at=clock,stale=true})
    clock=clock+1.12;menu.input_age=0
end
capture()
menu.widget=nil;frame(false) -- transient inventory shell with no row
menu.menu_kind='quickslot';menu.widget=bar;hit=dest
local trusted=false
function bar:GetOpenedFromState() return trusted and 4 or 0 end
assert(not frame(true).down);assert(not frame(false).down and slots[1]==joint)
trusted=true;frame(false)
assert(not frame(true).down);frame(false);for _=1,8 do frame(false) end
assert(logs[#logs].selected_matches and slots[1]==lute)
-- A later reopening of inventory must not inherit this request.
capture();menu.assign_cancel=true;frame(false)
menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
assert(frame(true).down);frame(false);for _=1,8 do frame(false) end
assert(not logs[#logs].expected and slots[1]==joint)
-- An explicit LT while the pointer rests on the lute can open CommonUI's
-- editor during a gap in pad polling, even with no prior RT item click.
assign(nil);menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=false
menu.input_age=0;hit=tile;frame(false)
menu.slot_held=true;frame(false)
menu.input_age=.4;frame(false)
assign(nil,{controller=pc,at=clock,stale=true})
clock=clock+1.1;menu.input_age=0;menu.slot_held=false
menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
assert(not frame(true).down);frame(false);for _=1,8 do frame(false) end
assert(logs[#logs].selected_matches and slots[1]==lute)
-- A real replacement under the ray must cancel even at the same UV.
assign(nil);menu.menu_kind='inventory';menu.widget=panel;hit=tile
frame(false);frame(true)
local other={m_IsEmpty=false,m_Amount=1,m_CanBeClicked=false}
local get_lute=bridge.GetVRLuteSource
function bridge:GetVRLuteSource(owner,data)
    if data==other then return {X=-1,Y=-1} end
    return get_lute(self,owner,data)
end
tile['Inventory Slot Data']=other
frame(false);assert(logs[#logs].stage=='ray_tile_cancelled' and logs[#logs].reason=='source_changed')
tile['Inventory Slot Data']=lute_data
-- Build106 reported ray_tile_cancelled after a genuine hit on the lute in
-- display index 2. Recycle the UMG widget, row UObject and index on release.
assign(nil);menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=false
menu.input_age=0;slots[1]=joint;hit=tile;frame(false)
function view:GetIndexForItem()return 2 end
function view:GetItemAt(i)return i==2 and lute_data or herb_data end
assert(not frame(true).down)
local old=tile
lute_data={m_Pos=12,m_InventoryType=0,m_Amount=1,m_CanBeClicked=false,m_IsEmpty=false}
tile={IsVisible=function()return true end,['Inventory Slot Data']=lute_data};hit=tile
old['Inventory Slot Data']=herb_data
function view:GetItemAt(i)return i==5 and lute_data or herb_data end
local count_before=first_clicks
local out=frame(false)
assert(logs[#logs].stage=='lute_tile_selected' and logs[#logs].route=='release_row')
-- Feed the emitted binding request to the editor only if Gothic actually
-- received the source-row click. Native equip may already have moved its ID.
assert(first_clicks==count_before+1 and view.index==5 and selected==lute and out.assign)
origin_type,origin_pos=3,0
if out.assign and selected==lute then menu.menu_kind='quickslot';menu.widget=bar end
hit=dest;frame(false)
assert(not frame(true).down);frame(false);for _=1,8 do frame(false) end
assert(logs[#logs].selected_matches and slots[1]==lute and logs[#logs].source_type==3)
function bar:EquipInSlot() end
local function request(before)
    assign(nil);menu.menu_kind='inventory';menu.widget=panel
    hit=tile;slots[1]=before;frame(false);frame(true);frame(false)
    menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
    frame(true);frame(false)
    for _=1,4 do frame(false) end
end
request(joint)
for _=1,10 do frame(false) end
assert(queued==0 and slots[1]==joint)
request(nil)
assert(queued==1)
assign(nil)
assert(cancelled==1)
for _=1,12 do frame(false) end
assert(queued==1 and slots[1]==nil)
request(nil)
assert(queued==2)
slots[1]=lute
for _=1,12 do frame(false) end
assert(queued==2 and logs[#logs].native_move_requested and logs[#logs].selected_matches)
-- The inventory click now requests the owned native editor directly. Only
-- present the quickslot screen if that production callback actually fired.
local function open_picker()
    assign(nil);menu.menu_kind='inventory';menu.widget=panel;menu.assign_cancel=nil
    menu.candidates=nil;slots[1]=nil;hit=tile;picker_enabled=true
    frame(false);frame(true);local release=frame(false)
    assert(picker_visible and not release.assign and logs[#logs].picker_requested)
    menu.menu_kind='quickslot';menu.widget=bar;hit=dest;frame(false)
end
open_picker()
frame(true);frame(false);for _=1,4 do frame(false) end
assert(queued==3)
slots[1]=lute
for _=1,8 do frame(false) end
assert(picker_closed==1 and not picker_visible and logs[#logs].selected_matches)
open_picker()
menu.assign_cancel=true;frame(false)
assert(picker_closed==2 and not picker_visible and queued==3)
open_picker()
assign(nil)
assert(picker_closed==3 and not picker_visible)
-- The pipe shares the editor with the lute, but the normal clicked inventory
-- row and every callback must keep its own item class and bag address.
for i,name in ipairs({'ItMi_VRWaterPipe','ItMi_VRBedroll','ItMi_VRWaterPipe'}) do
local pipe=definition('ASClass /Script/Angelscript.'..name)
expected_picker=pipe:get_full_name()
origin_type,origin_pos=1,4
lute_data.m_CanBeClicked=true;lute_data.m_InventoryType=1
function bridge:GetVRLuteSource()return {X=-1,Y=-1} end
function bridge:GetVRBedrollSource()
    return name=='ItMi_VRBedroll' and {X=origin_type,Y=origin_pos} or {X=-1,Y=-1}
end
function bridge:GetVRResidentInventoryIcon()return nil end
function panel:GetItemVirtualDataByPos_Implementation()
    return {m_Id=4,m_InventoryType=1,m_SlotData={m_ItemDefinition=pipe}}
end
open_picker()
for slot=0,7 do slots[slot]=herb;quantities[slot]=slot+3 end
-- Mutating the selected stack during a held click invalidates the request.
local previous=queued
frame(true);quantities[1]=7;frame(false);for _=1,8 do frame(false) end
assert(queued==previous)
frame(true);frame(false)
for _=1,4 do frame(false) end
assert(queued==3+i and slots[1]==herb and replaced==herb:get_full_name() and stack==7)
slots[1]=pipe
for _=1,8 do frame(false) end
assert(picker_closed==3+i and logs[#logs].selected_matches and logs[#logs].expected==expected_picker)
end
""")
print("PASS: ray-selected lute relocates to wheel slot 4 despite stale herb selection")
