from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
parent={IsVisible=function() return true end,IsInViewport=function() return true end,GetParent=function() return nil end}
w={get_full_name=function() return 'W_Trading_Main_C /Game/UI/TradingNew' end,
IsVisible=function() return true end,IsInViewport=function() return false end,
get_class=function() return {find_function=function() return nil end} end,
GetParent=function() return parent end}
uevr={params={vr={}},api={find_uobject=function() return {get_objects_matching=function() return {w} end} end}}
''')
l.globals().M=l.execute(s)
l.execute('''assert(M.scan({}) and M.trading)
M.requested=true;parent.IsVisible=function() return false end
assert(not M.scan({}) and not M.trading and M.requested)
assert(not M.scan({}) and not M.scan({}) and not M.requested)
''')
l.execute('''
parent.IsVisible=function() return true end
local enumerations=0;local slots=0;local pc={};local objects={w}
for i=1,200 do objects[#objects+1]={get_full_name=function() return 'W_Inventory_Slot_C /Game/W_ManagementUI_Main.WidgetTree.W_Inventory_Main.Slot' end,IsVisible=function()slots=slots+1;return true end} end
uevr.api.find_uobject=function()return {get_objects_matching=function()enumerations=enumerations+1;return objects end}end
M.candidates=nil
for i=1,10 do assert(M.scan(pc)) end
assert(enumerations==1 and slots==0 and #M.candidates==1)
parent.IsInViewport=function()return false end
assert(not M.scan(pc) and not M.trading) -- a still-visible pooled child cannot claim the cursor
''')
print('PASS: embedded Trading_Main detected; collapsed ancestor excluded')
