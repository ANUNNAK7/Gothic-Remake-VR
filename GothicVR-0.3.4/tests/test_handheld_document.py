"""Inventory -> prepare -> close -> fit, including cancellation and page-turn edges."""
from pathlib import Path
from lupa import LuaRuntime

base=Path(__file__).resolve().parents[1]
source=(base/"scripts/gothic_vr.lua").read_text("utf8")
start=source.index("function Core.take_inventory_document")
end=source.index("function pickup.paper_error",start)
lua=LuaRuntime()
lua.execute("""
local function live(x)return type(x)=='table' and not x.expired end
local Core,pickup,cfg,rig,state,menu_pointer={},{l={}},{enabled=true},{clone={},hand_driver={}},{},{}
local pawn,owner,page,row,def,d={},{},{},{},{},{}
local chart=nil
pickup.paper_ink={inventory_chart=function(item)assert(item==def);return chart end}
local rt={requests=0,RequestVRHandDocument=function(self,h,t,e,id)
  assert(h==pawn and t==def and e==row and id==4);self.requests=self.requests+1;return d end}
menu_pointer.management_owner=owner;menu_pointer.widget=page;menu_pointer.widget_menu=true
state.session_pawn=pawn
local opened=0
function pickup.open_colony_map(p,doc,id)
  assert(p==pawn and doc==d and id==chart);opened=opened+1
  pickup.l.colony_map=id and {chart_reader=doc,chart_id=id} or {document=doc} end
"""+source[start:end]+"""
local function request()return Core.take_inventory_document(pawn,def,row,4,page,rt) end
assert(request() and request() and rt.requests==1)
pickup.document_tick();assert(not menu_pointer.management_close and opened==0)
d.Ready=true;pickup.document_tick();assert(menu_pointer.management_close.page==page and opened==0)
pickup.document_tick();assert(opened==0)
menu_pointer.widget_menu=false;pickup.document_tick();assert(opened==1 and not pickup.pending_document)
assert(not request());pickup.l.colony_map=nil
d={Ready=true};assert(request());menu_pointer.widget={};pickup.document_tick()
assert(d.Closing and not pickup.pending_document and opened==1)
menu_pointer.widget=page;d={Ready=true};assert(request());state.loading=true;pickup.document_tick()
assert(d.Closing and not pickup.pending_document);state.loading=false
chart='OldCamp';d={Ready=true};assert(request() and d.InventoryChart)
pickup.document_tick();pickup.document_tick()
assert(pickup.l.colony_map.chart_reader==d and not d.Closing and opened==2)
""")
assert "held_map.turn_stick" not in source
print("PASS: inventory page handoff and cancellation; right stick free")
