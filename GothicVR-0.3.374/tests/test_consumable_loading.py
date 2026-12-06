from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute("pickup={};require=function() error('No module search path in callback') end")
lua.execute(s[s.index('function pickup.consumable_data()'):s.index('function pickup.consume_report(')])
lua.execute("local d=pickup.consumable_data();assert(d.items.ItFo_Soup=='Item_Food_Bowl');assert(d.items.ItMi_Joint_01=='Item_Drug');assert(pickup.consumable_data()==d)")
body=s[s.index('function pickup.menu_step('):s.index('pickup.settling={}')]
assert body.index('local edible=') < body.index('pickup.attach_menu_visual(')
print('PASS: consumption data available with require disabled; metadata resolved before spawn')
