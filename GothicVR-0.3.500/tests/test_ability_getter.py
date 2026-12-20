from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
b=s[s.index("        stage('get_ability_system_signature')"):s.index('        report.ability=ability:get_full_name()')]
l=LuaRuntime(unpack_returned_tuples=True)
l.execute("""
calls=0; report={}; pawn={}; stage=function() end
params={{name='Actor',type='ObjectProperty'},{name='ReturnValue',type='ObjectProperty'}}
function prop(i)
 if not params[i] then return nil end
 return {get_fname=function() return {to_string=function() return params[i].name end} end,
 get_class=function() return {get_name=function() return params[i].type end} end,
 get_next=function() return prop(i+1) end}
end
library={find_function=function() return {get_child_properties=function() return prop(1) end} end,
 get_class_default_object=function() return {GetAbilitySystemComponent=function(_,a) assert(a==pawn);calls=calls+1;return {} end} end}
uevr={api={find_uobject=function() return library end}}
""")
l.execute(b)
assert l.globals().calls==1
l.execute("params[3]={name='WorldContextObject',type='ObjectProperty'}")
try: l.execute(b)
except Exception: pass
else: raise AssertionError('Unexpected signature was accepted')
assert l.globals().calls==1
print('PASS: exact getter signature accepted; extra native parameter blocks call')
