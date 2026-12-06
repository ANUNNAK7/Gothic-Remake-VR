"""Vertical Quest stick selects and reveals stock save slots on the game/UI tick."""
from pathlib import Path

from lupa import LuaRuntime


vm = LuaRuntime()
vm.execute("uevr={params={vr={}}}")
vm.globals().m = vm.execute((Path(__file__).resolve().parents[1] / "scripts" /
                            "gothic_menu_pointer.lua").read_text(encoding="utf-8"))
vm.execute("""
local pc,page={},{}
local focus,modal,current_page
local function widget()
    return {IsVisible=function(self)return self.shown~=false end,
        HasUserFocus=function(self,owner)assert(owner==pc);return focus==self end,
        HasUserFocusedDescendants=function()return false end,
        SetUserFocus=function(self,owner)assert(owner==pc);focus=self end}
end
local new_slot,grid=widget(),widget()
page=widget();current_page=page;page.GetOwningPlayer=function()return pc end
page.Stack_Modal={GetActiveWidget=function()return modal end}
page.Stack_Parent={GetActiveWidget=function()return current_page end}
local view=widget();view.TileView_Grid=grid;page.TileView_Saves=view;page.W_NewSaveSlot=new_slot
local index,offset,selected=0,0,nil
function view:GetNumItems()return 8 end
function view:GetCurrentIndex()return index end
function view:SetCurrentIndex(i)assert(i>=0 and i<8);index=i;selected=i end
function view:GetNumColumns()return 1 end
function view:GetViewHeight()return 3 end
function view:GetCurrentScrollOffset()return offset end
function view:SetScrollOffset(n)offset=n end
local function poll(y,buttons)
    local g={sThumbRY=y,wButtons=buttons or 0};m.route_sticks(g,'saves');return g
end
local function step(t)m.update_save_list(page,pc,t)end
m.widget=page;m.menu_kind='saves';step(0)
new_slot.shown=false -- BP_GetDesiredFocusTarget returns it even on the Load page
assert(poll(-30000).wButtons==0 and index==0);poll(0);step(.01)
assert(index==1 and selected==1 and focus==grid and offset==0) -- tap survived release between UI ticks
poll(-30000);step(.02);assert(index==2)
for i=1,20 do poll(-30000);step(.02+i*.012) end
assert(index==2) -- repeated XInput polling cannot scroll multiple rows
for _,t in ipairs({.37,.51,.65,.79,.93,1.07}) do poll(-30000);step(t) end
assert(index==7 and offset==5)
poll(0);poll(30000);step(1.1);assert(index==6)
for _,t in ipairs({1.45,1.59,1.73,1.87,2.01,2.15,2.29}) do poll(30000);step(t) end
assert(index==0 and offset==0)
-- A/Back stay native. An overwrite popup or replaced stack must never navigate behind itself.
poll(0);assert(poll(-30000,4096).wButtons==4096);step(2.30);assert(index==0)
poll(0);poll(-30000);modal={};step(2.31);assert(index==0)
modal=nil;current_page={};poll(0);poll(-30000);step(2.32);assert(index==0)
m.update_save_list(nil,pc,2.33);current_page=page;poll(0);step(2.34)
-- Save mode keeps its distinct 'new save' button above the existing rows.
new_slot.shown=true;focus=grid;poll(30000);step(2.35)
assert(index==0 and focus==new_slot and poll(0,8192).wButtons==8192)
poll(-30000);step(2.36);assert(focus==grid and index==0)
""")
print("PASS: save list selection, scrolling, new save, modal and pause/load handoff")
