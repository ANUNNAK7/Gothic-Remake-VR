"""Reproduce UEVR unloading the profile package.path before post-engine-tick."""
from pathlib import Path
import os
from lupa.lua54 import LuaRuntime


root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text('utf-8')
start=src.index("do\n    package.loaded['gothic_recipe_cards']")
init=src[start:src.index('\nend',start)+4]
tick=src[src.index('    if pickup.recipe_cards and (pickup.recipe_cards.root'):src.index('    if not menu_ok then pcall(menu_pointer.fail,menu_error) end')]
vm=LuaRuntime()
os.chdir(root)
vm.globals().module_path='./scripts/?.lua'
vm.execute("""
package.path=module_path
state={};pickup={ember_asset=function()end};json={dump_file=function() reports=reports+1 end}
uevr={api={}};live=function(o)return type(o)=='table' end;reports=0;resumed=0
cfg={enabled=true};dialogue_input={active=false};controller_now={};dt=.02
menu_pointer={widget_kind='crafting',menu_kind='crafting',widget={}}
""")
vm.execute(init)
vm.execute("package.path='';package.loaded.gothic_recipe_cards=nil")
vm.execute('function run(menu_ok)\n'+tick+'\nresumed=resumed+1\nend')
vm.execute("""
assert(pickup.recipe_cards);state.station_session={kind='pan'}
run(true);run(true)
assert(resumed==2 and reports==0)
pickup.recipe_cards.tick=function()error('widget unavailable')end
run(true);run(true)
assert(resumed==4 and reports==1 and state.recipe_ui_error:find('widget unavailable',1,true))
pickup.recipe_cards=nil
""")
vm.execute(init)
vm.execute('run(true);assert(resumed==5 and reports==2)')
print('PASS: recipe module retained through UEVR path reset, fallback never aborts gameplay tick')
