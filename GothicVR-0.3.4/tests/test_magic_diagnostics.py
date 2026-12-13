from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parent
if root.name=='tests': root=root.parent
else: root=root/'GothicVR-0.3.207'
s=(root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
pickup={};state={ticks=0};versions=0;hooks=0;launches=0
bridge={get_class=function() return {find_function=function() return true end} end,
GetVRBridgeVersion=function() versions=versions+1;return 204 end,
GetVRMagicHookCount=function() hooks=hooks+1;return 14 end,
GetVRMagicLaunchCount=function() launches=launches+1;return 14 end}
''')
start=s.index('function pickup.magic_bridge_info')
l.execute(s[start:s.index('\nend\n',start)+5])
l.execute('''
for frame=0,119 do state.ticks=frame;local v,h,n=pickup.magic_bridge_info(bridge,false);assert(v==204 and h==14 and n==14) end
assert(versions==1 and hooks==4 and launches==4)
pickup.magic_bridge_info(bridge,true);assert(hooks==5)
''')
assert 'function pickup.magic_effects(' not in s and 'pickup.magic_effects(pawn' not in s
print('PASS: FX reparent scan removed; bridge version once, counters throttled with cast transitions immediate')
