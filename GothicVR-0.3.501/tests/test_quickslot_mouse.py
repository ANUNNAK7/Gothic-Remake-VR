from pathlib import Path

from lupa import LuaRuntime


lua = LuaRuntime()
lua.execute("""
clock=0; os={clock=function()return clock end}
pc={}; output={}; reports={}
json={dump_file=function(k,p)
    if k=='gothic_vr_mouse.json' then output=p end
    if k=='gothic_vr_menu_transitions.json' then reports=p.events end
end}
function page(class,source)
    local w={visible=true,source=source}
    function w:get_full_name()return class..' /Game/CurrentScreen' end
    function w:GetOwningPlayer()return pc end
    function w:IsVisible() return self.visible end
    function w:IsInViewport() return true end
    function w:GetOpenedFromState() return self.source end
    return w
end
local function v()return {x=0,y=0,z=0,w=1}end
UEVR_Vector3f={new=v};UEVR_Quaternionf={new=v}
local vr={is_hmd_active=function()return true end,is_runtime_ready=function()return true end,
    get_pose=function(_,p,q)p.z=-.1;q.w=1 end,get_mod_value=function()end,set_mod_value=function()end,
    get_rotation_offset=function()end,get_standing_origin=function()end,
    get_right_controller_index=function()return 2 end,get_hmd_index=function()return 0 end,
    get_ui_width=function()return 1200 end,get_ui_height=function()return 900 end}
uevr={params={vr=vr,functions={is_drawing_ui=function()return false end}},api={
    get_player_controller=function()return pc end,
    find_uobject=function()return {get_objects_matching=function()return widgets end} end}}
""")
lua.globals().m = lua.execute((Path(__file__).resolve().parents[1] / 'scripts' /
                               'gothic_menu_pointer.lua').read_text('utf8'))
lua.globals().icons = lua.execute((Path(__file__).resolve().parents[1] / 'scripts' /
                                   'gothic_inventory_icons.lua').read_text('utf8'))
lua.execute("""
inventory=page('W_Inventory_Main_C');widgets={inventory}
local item={m_Pos=77,m_Amount=3,m_CanBeClicked=true,m_IsEmpty=false,definition='ItPo_Mana'}
local grid={};local view={TileView_Grid=grid,IsHovered=function()return true end,IsVisible=function()return true end}
function view:GetHoveredOrSelectedItem() return item end
function view:GetIndexForItem()return 3 end
inventory.TileView_Items=view
inventory.IsWearableEquipmentMode=function()return false end
local occupied,observed={},{}
local bar=nil;local selected=nil;local previous={};local next_class='W_Hotbar_C'
local editor_hover=true
local function native_row_screen()
    local w=page(next_class,4)
    local slot=page('W_Inventory_Slot_C');slot.IsHovered=function()return editor_hover end
    if next_class=='W_Crossbar_C' then w.CrossA_Show={SlotRight=slot} else w.Slot_Equipable1=slot end
    return w
end
m.inventory_assignment=icons.assignment(function(o)return o~=nil end,function(x)return x==grid end,
    function(panel,v,g,data)assert(g==grid);return data.definition end,
    function(kind,slot)assert(kind==5 and slot==1);return occupied[slot] end,
    function(r) observed[#observed+1]=r end)
local function frame(rt,lt,buttons,natural_scan)
    local g={wButtons=buttons or 0,bRightTrigger=rt or 0,bLeftTrigger=lt or 0,
        sThumbLX=0,sThumbLY=0,sThumbRX=21500,sThumbRY=0}
    m.slot_input(g);m.click_input(g);m.route_sticks(g,m.menu_kind);m.input_age=0
    if not natural_scan then m.scan_time=1 end
    clock=clock+.04;m.update(.04,true,false)
    -- The simulated stock UI sees exactly the helper's ordering: mouse-up
    -- selects/commits, then keyboard B-down/B-up opens/closes the native editor.
    if previous.down and not output.down and output.active then
        if bar and editor_hover then occupied[1]=selected
        elseif not bar then selected=item.definition;inventory.LastItemClicked=item.m_Pos end
    end
    if output.assign and not previous.assign and selected then
        bar=native_row_screen();table.insert(widgets,bar)
    elseif previous.assign and not output.assign and bar then
        bar.visible=false;bar=nil
    end
    previous=output
    return output
end
frame();frame();assert(m.widget==inventory)
for _,class in ipairs({'W_Hotbar_C','W_Hotbar_Controlled_C','W_Crossbar_C'}) do
    next_class=class;occupied[1]=nil
    assert(frame(210,0,4096).down);assert(not frame().down)
    for i=1,4 do frame() end
    assert(bar and output.assign and m.widget==bar and m.menu_kind=='quickslot')
    assert(output.active and pc.bShowMouseCursor and not m.nav_pointer)
    assert(frame(230,0,4096).down and output.assign) -- select the empty slot, never touched LT
    assert(not frame().down and pc.bShowMouseCursor)
    for i=1,4 do frame() end
    local result=observed[#observed];assert(result.slot==1 and result.selected_matches and result.after==item.definition)
    assert(m.widget==inventory and not m.slot_held)
end
-- An unknown slot or click on the background must still release the auto B.
frame(220);frame();for i=1,4 do frame() end;assert(bar and output.assign)
editor_hover=false;frame(220);frame();assert(not output.assign and not bar);frame()
editor_hover=true
-- Historical gesture physically holds B until LT release.
assert(frame(0,200).assign);assert(frame(0,200).assign and bar)
frame();assert(not output.assign and not bar)
frame();frame()
-- The editor is already visible in Gothic but the latest periodic scan still
-- points at the inventory. Route this first raw RT edge to the new page now.
next_class='W_Hotbar_C';bar=native_row_screen();table.insert(widgets,bar)
local native_calls=0
bar.Slot_Equipable1.ItemPos=3
function bar:IsSlotActive(p)return p==3 end
function bar:EquipInSlot(p)assert(p==3);native_calls=native_calls+1;occupied[1]=selected end
occupied[1]=nil;m.scan_time=0
assert(frame(230,0,0,true).down and m.widget==bar)
assert(frame(230,0,0,true).down and native_calls==0)
frame(0,0,0,true);assert(native_calls==0 and occupied[1]==item.definition) -- ordinary Slate handles an external opening
bar.visible=false;bar=nil;frame()
inventory.visible=false
for i=1,20 do frame() end
assert(not m.blocking and not output.active)
for _,e in ipairs(reports) do assert(e.input~='stick') end
-- The ordinary always-mounted gameplay HUD must never open a modal editor.
local hiddenRow={IsVisible=function()return false end}
local editor=page('W_Hotbar_C',4);editor.HorizontalBox_QuickSlots=hiddenRow
editor.HasUserFocus=function()return false end;editor.HasUserFocusedDescendants=editor.HasUserFocus
table.insert(widgets,editor);m.candidates=nil
assert(not m.scan(pc))
m.slot_held=true;m.inventory_transition='inventory'
assert(m.scan(pc) and m.widget==editor and m.widget_mounted)
m.slot_held=false;m.inventory_transition=nil
editor.HasUserFocus=function()return true end
assert(m.scan(pc) and m.widget==editor)
editor.source=0;assert(not m.scan(pc));editor.visible=false
table.insert(widgets,page('W_Hotbar_C',1));m.candidates=nil;assert(not m.scan(pc))
""")
print('PASS: actual pointer packets open a fresh native editor, click the intended slot, verify its ID and restore physical LT')

lua.execute("""
local function live(x) return type(x)=='table' end
local data={m_Pos=77,m_CanBeClicked=true,m_Amount=2,m_IsEmpty=false}
local tile={['Inventory Slot Data']=data,IsVisible=function()return true end}
local grid={}
local view={TileView_Grid=grid,IsVisible=function()return true end,IsHovered=function()return false end,
    GetHoveredOrSelectedItem=function()return nil end,GetIndexForItem=function()return 2 end}
local panel={TileView_Items=view,LastItemClicked=77,IsWearableEquipmentMode=function()return false end}
local stale={IsVisible=function()return true end,IsHovered=function()return true end,ItemPos=0}
local empty={IsVisible=function()return true end,IsHovered=function()return false end,ItemPos=6}
local bar={Slot_Melee=stale,Slot_Equipable4=empty,GetOpenedFromState=function()return 4 end}
local hero_slot,updates,selects=nil,0,0
function bar:ReceiveInventoryItemClicked(pos,kind) assert(pos==504 and kind==0);selects=selects+1 end
function bar:IsSlotActive(pos)return pos==6 end
function bar:EquipInSlot(pos) assert(pos==6 and selects==1);updates=updates+1;hero_slot='Potion' end
local hit,near=tile,nil
local assign=icons.assignment(live,function(x)return x==grid end,
    function(p,v,g,source)assert(source==data);return 'Potion',504,0,false end,
    function(kind,slot)assert(kind==5 and slot==4);return hero_slot end,
    function(row)last_assignment=row end,function(widget,packet,pc,margin)
        return widget==hit or margin==3 and widget==near
    end,function()return {tile} end)
local menu={menu_kind='inventory',widget=panel,scan_pc={},input_age=0,slot_held=false}
local function frame(down)
    local packet={active=true,down=down,u=.6,v=.4}
    assign(menu,packet,.05)
    return packet
end
-- A stock item outside automatic quickslot categories keeps its ordinary click.
frame(true);frame(false);for i=1,8 do assert(not frame(false).assign) end
menu.slot_held=true
frame(false) -- manual LT, no prior RT click, stale hover on a different item
menu.menu_kind='quickslot';menu.widget=bar;hit=empty;frame(false)
frame(true);frame(false)
for i=1,12 do frame(false) end
assert(updates==1 and last_assignment.selected_matches and last_assignment.editor_applied and last_assignment.slot==4)
assign(nil);hero_slot=nil;updates=0;selects=0
menu.menu_kind='inventory';menu.widget=panel;hit=tile;frame(false)
menu.menu_kind='quickslot';menu.widget=bar;hit=empty;frame(false);frame(true);hit=nil;frame(false)
for i=1,12 do frame(false) end
assert(updates==0 and not last_assignment.released_over_slot)

-- A verified inventory source survives the stock slot control being recycled.
assign(nil);hero_slot=nil;updates=0;menu.menu_kind='inventory';menu.widget=panel;hit=tile;menu.slot_held=true
frame(false)
function bar:EquipInSlot(p) assert(p==6);updates=updates+1;hero_slot='Potion' end
empty['Inventory Slot Data']={m_IsEmpty=true}
menu.menu_kind='quickslot';menu.widget=bar;hit=empty;menu.slot_held=false;frame(false)
assert(frame(true).down==false,'desktop must not receive this slot press')
assert(frame(true).down==false and updates==0)
-- The native inventory refresh can recycle the visual between press and release.
local replacement={ItemPos=6,IsVisible=empty.IsVisible,IsHovered=empty.IsHovered}
bar.Slot_Equipable4=replacement;hit=replacement
assert(frame(false).down==false and updates==1)
for i=1,8 do frame(false) end
assert(last_assignment.released_over_slot and last_assignment.editor_applied)
assert(last_assignment.stage=='slot_changed' and last_assignment.after=='Potion' and updates==1)

-- Small trigger wobble over the gutter still clicks the captured control.
hero_slot=nil;frame(true);hit=nil;near=replacement;frame(false)
for i=1,8 do frame(false) end
assert(updates==2 and last_assignment.editor_applied)
-- Releasing on a neighbour always takes priority over the margin.
hero_slot=nil;hit=replacement;frame(true);hit=stale;frame(false);near=nil
for i=1,8 do frame(false) end
assert(updates==2 and not last_assignment.released_over_slot)

-- Releasing outside cancels the gesture, and another inventory or pause
-- cannot inherit the captured native slot.
hero_slot=nil;hit=replacement;frame(true);hit=nil;frame(false)
for i=1,8 do frame(false) end
assert(updates==2 and not last_assignment.released_over_slot)
hit=replacement;frame(true);menu.scan_pc={};frame(false)
assert(updates==2)
""")

lua.execute("""
-- 301 report: matched press/release on an occupied ranged slot, no captured
-- source, editor_pos omitted, same longbow before and after.
local controller=pc
local bow={m_Pos=42,m_Amount=1,m_CanBeClicked=true,m_IsEmpty=false}
local grid={};local tile={['Inventory Slot Data']=bow,IsVisible=function()return true end}
local panel={TileView_Items={TileView_Grid=grid,IsVisible=function()return true end}}
local ranged={ItemPos=0,IsVisible=function()return true end}
local bar={Slot_Ranged=ranged}
local native_selected,assigned,activated,commits,rebinds,report
local opened_from=4
function bar:GetOpenedFromState()return opened_from end
function bar:IsSlotActive(p)return p==0 and activated end
function bar:ReceiveInventoryItemClicked(id,kind)
    assert(id==888 and kind==0);native_selected='Crossbow';activated=true;rebinds=rebinds+1
end
function bar:EquipInSlot(p)
    assert(self:IsSlotActive(p) and native_selected);assigned=native_selected;commits=commits+1
end
local editor=icons.assignment(function(v)return type(v)=='table' end,function(v)return v==grid end,
    function()return 'Crossbow',888,0,true end,
    function(k,s)assert(k==4 and s==0);return assigned end,
    function(r)report=r end,function(w)return w==tile or w==ranged end,function()return {tile} end)
local menu={scan_pc=controller,input_age=0}
local function frame(pressed)
    local out={active=true,down=pressed,u=.32,v=.66};clock=clock+.04
    editor(menu,out,.04);return out
end
local function check(from_gap)
    native_selected=not from_gap and 'Crossbow' or nil
    activated=not from_gap;assigned='ItRw_Bow_Long_04';commits=0;rebinds=0
    menu.menu_kind='quickslot';menu.widget=bar;menu.slot_held=false;frame(false)
    assert(frame(true).down==not from_gap and commits==0)
    frame(false);for i=1,6 do frame(false) end
    if not from_gap then
        assert(commits==0 and assigned=='ItRw_Bow_Long_04' and report.reason=='no_verified_source');return
    end
    assert(commits==1 and assigned=='Crossbow' and report.released_over_slot)
    assert(report.before=='ItRw_Bow_Long_04' and report.after=='Crossbow' and report.editor_applied)
    assert(report.source_route==(from_gap and 'inventory_gap' or 'native_editor'))
    if from_gap then assert(rebinds==1 and report.selected_matches and report.active_on_press==false)
    else assert(rebinds==0 and not report.expected) end
end
check(false)
editor(nil);menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=true;frame(false)
-- Detach/recreate produces closed → quickslot on adjacent packets.
local old_scan=m.scan;m.scan=function()return false end
m.inventory_assignment=editor;m.active=true;m.menu_kind='inventory';m.scan_pc=pc;m.mode='game'
m.close_grace=0;m.scan_time=1;m.input_age=0;m.requested=false;m.inventory_transition=nil
m.open_wait=nil;m.assign_cancel=nil;m.bridge_foreground=true;m.update(.04,true,false)
m.scan=old_scan;assert(not m.active);check(true)

-- State 1 = HotkeyBinding. It is actionable inside the confirmed inventory
-- only with a known item and a still-held stock binding key.
opened_from=1;editor(nil);menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=true;frame(false)
menu.menu_kind='quickslot';menu.widget=bar;menu.widget_menu=true;menu.widget_kind='quickslot'
menu.widget_mounted=true;menu.inventory_transition='quickslot';menu.native_assign_requested=true
native_selected=nil;assigned='ItRw_Bow_Long_04';activated=false;rebinds=0;commits=0
frame(false);assert(not frame(true).down);frame(false);for i=1,6 do frame(false) end
assert(report.selected_matches and report.opened_from==1 and rebinds==1 and commits==1)
-- The same on-screen binding HUD without a proven inventory source cannot equip.
editor(nil);menu.slot_held=false;menu.native_assign_requested=false;menu.inventory_transition=nil;activated=true
frame(false);assert(frame(true).down);frame(false);for i=1,6 do frame(false) end
assert(report.reason=='not_inventory_editor' and commits==1)
opened_from=4
-- A normal close/reopen must never transfer the previous source or replace
-- anything when the real editor reports that the selected slot is ineligible.
editor(nil);menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=true;frame(false)
editor(nil);activated=false;rebinds=0;commits=0
menu.menu_kind='quickslot';menu.widget=bar;menu.slot_held=false;frame(false)
assert(frame(true).down);frame(false);for i=1,6 do frame(false) end
assert(not report.expected and report.active_on_press==false and commits==0 and rebinds==0)
-- An editor opened later, or for another local player, owns another source.
for _,change in ipairs({'timeout','controller'}) do
    editor(nil);menu.scan_pc=controller;menu.menu_kind='inventory';menu.widget=panel;menu.slot_held=true;frame(false)
    editor(nil,{controller=controller,at=clock})
    if change=='timeout' then clock=clock+1 else menu.scan_pc={} end
    menu.menu_kind='quickslot';menu.widget=bar;menu.slot_held=false;frame(false)
    assert(frame(true).down);frame(false);for i=1,6 do frame(false) end
    assert(report.source_route=='native_editor' and not report.expected and commits==0 and rebinds==0)
end
""")
