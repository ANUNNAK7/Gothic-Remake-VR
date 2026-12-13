from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
b=s[s.index('local damage_api_probe='):s.index('local function request_contact_attack')]
assert 'get_objects_matching' not in b
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute("calls=0; saves=0; json={dump_file=function() saves=saves+1;return true end}; uevr={api={find_uobject=function(self,path) calls=calls+1; return nil end}}")
probe,state=lua.execute(b+'\nreturn probe_damage_api,damage_api_probe')
assert lua.globals().calls==0 and state.pending==False
probe()
assert lua.globals().calls==6 and lua.globals().saves==13
lua.execute("uevr.api.find_uobject=function() error('missing native API') end")
probe() # Per-entry errors do not escape into camera update.
lua.execute("json.dump_file=function() return false end; uevr.api.find_uobject=function() error('must not inspect without checkpoint') end")
probe()
assert state.status=='Не удалось сохранить отчёт API урона'
print('PASS: manual bounded probe, missing API, checkpoint failure')
