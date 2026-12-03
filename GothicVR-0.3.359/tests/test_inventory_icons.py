"""A recycled inventory tile may only recover the texture of its currently bound item."""
from pathlib import Path

from lupa import LuaRuntime

base = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().Icons = vm.execute((base / 'scripts/gothic_inventory_icons.lua').read_text('utf-8'))
vm.execute("""
local function visible() return true end
local function tile(data)
    local picture={IsVisible=visible,Brush={}}
    function picture:SetBrushFromTexture(t,size)
        assert(size==false);self.Brush.ResourceObject=t
    end
    return {IsVisible=visible,Image_Picture=picture,['Inventory Slot Data']=data}
end
local function item(t) return {m_IsEmpty=false,m_Amount=1,tex=t} end
local grid={}
local panel={TileView_Items={IsVisible=visible,TileView_Grid=grid}}
local blank=tile(item('apple')); local recycled=tile(item('bread')); local hidden=tile(item('ale'))
hidden.Image_Picture.IsVisible=function(s)return s.visible==true end
hidden.Image_Picture.SetVisibility=function(s,v)s.visible=(v==4)end
local valid=tile(item('correct')); valid.Image_Picture.Brush.ResourceObject='stock'
local empty=tile({m_IsEmpty=true,m_Amount=0})
local absent=tile(item(nil))
local bridge={GetVRInventoryEntries=function(_,w)assert(w==grid);return {blank,recycled,hidden,valid,empty,absent} end,
    GetVRResidentInventoryIcon=function(_,d)return d.tex end}
local reports={}
local step=Icons.new(function(o)return o~=nil end,function()return bridge end,
    function(r)reports[#reports+1]=r end,function(w)return w==grid end)
step(panel,0,false);step(panel,.02,false);assert(#reports==1 and reports[1].blank==3)
recycled['Inventory Slot Data']=item('cabbage')
step(panel,.06,true);assert(#reports==1)
step(panel,.07,false);step(panel,.12,false)
assert(#reports==2 and reports[2].repaired==2 and blank.Image_Picture.Brush.ResourceObject=='apple')
assert(not recycled.Image_Picture.Brush.ResourceObject and hidden.Image_Picture.Brush.ResourceObject=='ale' and hidden.Image_Picture:IsVisible())
assert(valid.Image_Picture.Brush.ResourceObject=='stock' and not absent.Image_Picture.Brush.ResourceObject)
step(nil,4,false);step(panel,5,false);step(panel,5.6,false);step(panel,7,false)
assert(recycled.Image_Picture.Brush.ResourceObject=='cabbage')
""")
vm.execute("""
local function live(o)return type(o)=='table' end
local grid={};local view={TileView_Grid=grid,IsVisible=function()return true end,offset=0}
local panel={TileView_Items=view}
local function texture(name) return {get_full_name=function()return 'Texture2D /Game/UI/Textures/ItemIcons/Icons.'..name end,get_class=function()
    return {get_full_name=function()return 'Class /Script/Engine.Texture2D' end} end} end
local old,correct,override=texture('T_ItemIcon_ItFo_Apple'),texture('T_ItemIcon_ItMi_Lute'),texture('LuteSlotVariant')
local data={m_IsEmpty=false,m_Amount=2,m_CanBeUsedByPlayer=true}
local image={Brush={ResourceObject=old},ColorAndOpacity={A=0},IsVisible=function()return true end,
    GetRenderOpacity=function()return 1 end,SetOpacity=function(s,v)s.ColorAndOpacity.A=v end,
    SetBrushFromTexture=function(s,v)s.Brush.ResourceObject=v end}
local entry={Image_Picture=image,['Inventory Slot Data']=data,IsVisible=function()return true end}
function view:GetNumItems()return 50 end
function view:GetItemAt()return data end
function view:GetCurrentScrollOffset()return self.offset end
local updates=0;function entry:UpdateItemIcon(t)
    assert(t==correct);updates=updates+1;image.Brush.ResourceObject=override -- stock icon override table
end
local bridge={GetVRInventoryEntries=function()return {entry}end,GetVRResidentInventoryIcon=function()return correct end}
local step=Icons.new(live,function()return bridge end,function(r)stats=r end,function(v)return v==grid end)
step(panel,0,false);step(panel,.06,false)
assert(updates==1 and stats.transparent==1 and image.ColorAndOpacity.A==1 and image.Brush.ResourceObject==override)
step(panel,.2,false);assert(updates==1)
view.offset=4;image.Brush.ResourceObject=old;step(panel,3,false);step(panel,3.2,false);step(panel,4.3,false)
assert(updates==2 and stats.different==1 and image.Brush.ResourceObject==override)
view.offset=6;step(panel,5,false);step(panel,5.2,false);step(panel,6.3,false)
assert(updates==2 and stats.different==1 and stats.repaired==0 and image.Brush.ResourceObject==override)
""")

vm.execute("""
local data={m_IsEmpty=false,m_Amount=1}
local image={visible=false,IsVisible=function(s)return s.visible end,
    SetVisibility=function(s,v)assert(v==4);s.visible=true end,
    SetBrushFromTexture=function(s,v)s.texture=v end}
local binds=0
local entry={['Inventory Slot Data']=data,Image_Picture=image,IsVisible=function()return true end,
    OnListItemObjectSet=function(_,item)assert(item==data);binds=binds+1 end}
local grid={}
local screen={TileView_Items={TileView_Grid=grid,IsVisible=function()return true end,
    GetCurrentScrollOffset=function()return 0 end,GetNumItems=function()return 1 end,GetItemAt=function()return data end}}
local texture={}
local bridge={GetVRInventoryEntries=function()return {entry}end,
    GetVRResidentInventoryIcon=function(_,d)assert(d==data);return texture end}
local phase
local step=Icons.new(function(v)return v~=nil end,function()return bridge end,
    function(r)phase=r end,function(v)return v==grid end)
step(screen,0,false,true);step(screen,.26,false,true);step(screen,.80,false,true)
assert(binds==1 and phase.page=='loot' and phase.hidden==1)
assert(phase.repaired==1 and image:IsVisible() and image.texture==texture)
step(screen,1.8,false,true);assert(binds==1)
""")
