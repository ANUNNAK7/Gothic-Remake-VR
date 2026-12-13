"""Use the real map/document opening route and both left-hand pose switches."""
from pathlib import Path
from lupa import LuaRuntime

base=Path(__file__).resolve().parents[1]
s=(base/"scripts/gothic_vr.lua").read_text("utf8")
vm=LuaRuntime()
a=s.index("function pickup.fit_colony_map(");b=s.index("-- A document is prepared",a)
vm.execute("""
local Core,pickup,state,rig={book_palm_fingers={},colony_map_fingers={}},{l={}},{},{}
function live(o)return type(o)=='table' end
local obj={GetSocketLocation=function() return {} end}
rig.clone=obj;rig.anchors={[obj]={}};rig.hand_driver={wrist='hand_l',palm_index='index_01_l',palm_pinky='pinky_01_l'}
wheel={close=function()end};dialogue_input={}
local mounted=false
function curl_fingers(o,d,src,side) assert(o==obj and side=='l' and state.item_grip_l==Core.book_palm_fingers) end
function new_visual() return {K2_AttachToComponent=function()return true end,SetVisibility=function()end,SetHiddenInGame=function()end} end
pickup.ember_asset=function()return {} end;pickup.clear_menu=function()error('unexpected close')end
json={dump_file=function()end}
"""+s[a:b]+"""
local doc={Book=true,FitBookPalm=function(_,carrier,hand,w,i,p)
 assert(carrier==pickup.l.colony_map.paper and hand==obj and w=='hand_l' and i=='index_01_l' and p=='pinky_01_l')
 mounted=true;return true end}
pickup.open_colony_map({},doc)
assert(mounted and pickup.l.colony_map.document==doc and state.item_grip_l==Core.book_palm_fingers)
""")
assert "or state.item_grip_l==Core.book_palm_fingers" in s
assert "or state.item_grip_l==Core.book_palm_fingers)) then\n        curl_fingers" in s
print("PASS: inventory book dispatches the left open-hand profile and actual rendered wrist/knuckles")
