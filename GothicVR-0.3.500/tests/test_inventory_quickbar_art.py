from pathlib import Path

from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
lua = LuaRuntime()
lua.globals().icons = lua.execute((scripts / 'gothic_inventory_icons.lua').read_text('utf-8'))
pointer_source = (scripts / 'gothic_menu_pointer.lua').read_text('utf-8')
start = pointer_source.index('function M.visible(')
stop = pointer_source.index('\nend\n', start) + len('\nend\n')
lua.globals().pointer = lua.execute('local M={}\n' + pointer_source[start:stop] + 'return M')
lua.execute("""
local pc,foreign={},{}
local function object(id) return {get_full_name=function()return id end} end
local lute,herb,frame,native=object('lute'),object('herb'),object('empty-mark'),object('native-art')
local function live(v)return type(v)=='table' and not v.destroyed end
local function widget(parent,owner)
    return {parent=parent,owner=owner or pc,IsVisible=function(s)return not s.hidden end,
        GetOwningPlayer=function(s)return s.owner end,GetParent=function(s)return s.parent end,
        IsInViewport=function(s)return s.parent==nil end}
end
local function image(parent,resource)
    local w=widget(parent);w.Brush={ResourceObject=resource,Color='.7',Size=22}
    w.SetBrushResourceObject=function(s,v)s.Brush.ResourceObject=v;s.writes=(s.writes or 0)+1 end
    return w
end
local function tile(panel)
    local t=widget(panel)
    t.Image_Picture=image(t,nil);t.Image_EmptyIcon=image(t,frame)
    return t
end
local row=widget(nil);row.HorizontalBox_QuickSlots=widget(row)
local unrelated=widget(nil,foreign);unrelated.HorizontalBox_QuickSlots=widget(unrelated)
for _,panel in ipairs({row,unrelated}) do
 for i=0,7 do panel['Slot_Equipable'..i]=tile(panel.HorizontalBox_QuickSlots) end
 panel.Slot_Melee=tile(panel.HorizontalBox_QuickSlots);panel.Slot_Ranged=tile(panel.HorizontalBox_QuickSlots)
end
local menu={menu_kind='inventory',blocking=true,scan_pc=pc,visible=pointer.visible,
    candidates={{info={'quickslot'},widget=row},{info={'quickslot'},widget=unrelated}}}
local items={[1]=herb,[3]=lute}
local n
local tick=icons.quickbar(live,function(kind,slot)if kind==5 then return items[slot] end end,
    function(cls)return cls end,function(ids,count,err)assert(not err,err);n=count;assert(#ids==10)end)
local a,b=row.Slot_Equipable1,row.Slot_Equipable3
a.Image_Picture.Brush.ResourceObject=native  -- already painted by Gothic
local full=b.Image_Picture
tick(menu,0)
assert(n==1 and not a.Image_Picture.writes and b.Image_Picture.Brush.ResourceObject==lute)
assert(b.Image_Picture==full and b.Image_Picture.Brush.Color=='.7' and b.Image_Picture.Brush.Size==22)
assert(not b.Image_EmptyIcon.writes and not unrelated.Slot_Equipable3.Image_Picture.writes)
tick(menu,1);assert(full.writes==1)
-- A refresh cleared an existing native image on the inventory/editor transition.
full.Brush.ResourceObject=nil;menu.menu_kind='quickslot';menu.widget=row
tick(menu,1.01);assert(full.Brush.ResourceObject==lute and full.writes==2)
items[3]=nil;tick(menu,2);assert(not full.Brush.ResourceObject and n==0)
-- Fixed tile with only empty art: keep its authored dimensions, tint and input.
b.Image_Picture=nil;items[3]=lute;tick(menu,3)
assert(b.Image_EmptyIcon.Brush.ResourceObject==lute and n==1)
b.Image_EmptyIcon:SetBrushResourceObject(native);tick(menu,4)
assert(b.Image_EmptyIcon.Brush.ResourceObject==native and n==0)
items[3]=nil;tick(menu,5);assert(b.Image_EmptyIcon.Brush.ResourceObject==native)
-- Picture exists on the inactive branch of a switcher, placeholder is rendered.
local sw=widget(b);sw.GetActiveWidget=function(s)return s.active end
b.Image_Picture=image(sw,nil);b.Image_EmptyIcon=image(sw,frame);sw.active=b.Image_EmptyIcon
items[3]=lute;menu.menu_kind='quickslot';menu.widget=row;menu.widget_mounted=true
tick(menu,6)
assert(not b.Image_Picture.writes and b.Image_EmptyIcon.Brush.ResourceObject==lute)
sw.active=b.Image_Picture;tick(menu,7)
assert(b.Image_EmptyIcon.Brush.ResourceObject==frame and b.Image_Picture.Brush.ResourceObject==lute)
tick(nil,8);assert(not b.Image_Picture.Brush.ResourceObject)
row.HorizontalBox_QuickSlots=nil
tick(menu,9);assert(b.Image_Picture.Brush.ResourceObject==lute)
tick(nil,10,true);assert(b.Image_Picture.Brush.ResourceObject==lute) -- outgoing world: never touch it
-- Cached horizontal row reports IsVisible on the inactive branch. The visible
-- gamepad branch still has its own occupied tile to repair.
local mode=widget(row);mode.GetActiveWidget=function(s)return s.active end
row.HorizontalBox_QuickSlots=widget(mode);row.CrossA_Equip=widget(mode)
mode.active=row.CrossA_Equip
row.CrossA_Equip.SlotRight=tile(row.CrossA_Equip)
tick(menu,11);assert(row.CrossA_Equip.SlotRight.Image_Picture.Brush.ResourceObject==herb)
local owner=widget(nil);local inactive=widget(mode);local current=widget(owner)
local function make_page(grid)
    local page=widget(owner);page.TileView_Items=widget(page);page.TileView_Items.TileView_Grid=grid
    return page
end
local old,page=make_page(inactive),make_page(current)
local m={menu_kind='inventory',widget_kind='inventory',widget=old,widget_mounted=false,scan_pc=pc,
    visible=pointer.visible,candidates={{info={'inventory'},widget=old},{info={'inventory'},widget=page}}}
assert(icons.screen(m,live,function()return true end)==page)
-- The same W_Hotbar can reopen with its horizontal row left collapsed.
row.CrossA_Equip=nil;local slots=widget(row);row.HorizontalBox_QuickSlots=slots
slots.GetVisibility=function(s)return s.hidden and 1 or 4 end
slots.SetVisibility=function(s,v)s.hidden=(v==1) end
for slot=0,7 do row['Slot_Equipable'..slot]=tile(slots) end
row.GetOpenedFromState=function()return 4 end
for opening=1,3 do
    slots.hidden=true;local time=20+opening*3
    tick(menu,time);assert(slots.hidden)
    tick(menu,time+.5);assert(not slots.hidden and row.Slot_Equipable3.Image_Picture.Brush.ResourceObject==lute)
    tick(nil,time+1);assert(slots.hidden)
end
row.GetOpenedFromState=function()return 0 end
tick(menu,40);tick(menu,40.5);assert(slots.hidden)
row.GetOpenedFromState=function()return 4 end
local slot=row.Slot_Equipable3
local pic=slot.Image_Picture;slot.Image_EmptyIcon.hidden=true;pic.hidden=true
pic.GetVisibility=slots.GetVisibility;pic.SetVisibility=slots.SetVisibility
tick(menu,41);tick(menu,42)
assert(not pic.hidden and pic.Brush.ResourceObject==lute)
local writes=pic.writes;pic.hidden=true;tick(menu,42.5)
assert(not pic.hidden and pic.Brush.ResourceObject==lute and pic.writes==writes)
tick(nil,43);assert(pic.hidden)
local wip=object('Texture2D /Game/UI/Textures/ItemIcons/T_ItemIcon_WIP.T_ItemIcon_WIP')
pic.Brush.ResourceObject=wip
tick(menu,44);tick(menu,44.5)
assert(pic.Brush.ResourceObject==lute and not pic.hidden)
tick(nil,45);assert(pic.Brush.ResourceObject==wip and pic.hidden)
""")
print('PASS: native slot image, blank and missing pictures, inactive switcher, tint, ownership and world change')
