from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
live=function(v) return type(v)=='table' end
pickup={bow={}};visual={};oldvisual={}
stale={GetBowOrCrossbowWeapon=function() return oldvisual end}
current={GetBowOrCrossbowWeapon=function() return visual end}
carry={GetItemVisual=function() return visual end}
pawn={GetCarryComponent=function() return carry end,K2_GetComponentsByClass=function() return {stale,current} end}
uevr={api={find_uobject=function() return {} end}}
''')
l.execute(s[s.index('function pickup.bow_component('):s.index('function pickup.bow_visual(')])
l.execute('''
assert(pickup.bow_component(pawn)==current)
current.GetBowOrCrossbowWeapon=function() return oldvisual end
assert(pickup.bow_component(pawn)==nil)
carry.GetItemVisual=function() return nil end
assert(pickup.bow_component(pawn)==nil and pickup.bow.component==nil)
''')
print('PASS: skip stale first component, validate cached ownership, clear on holster')
