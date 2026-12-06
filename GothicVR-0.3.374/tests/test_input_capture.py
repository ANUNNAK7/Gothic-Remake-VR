from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
g=lua.table_from(dict(wButtons=0,bLeftTrigger=0,bRightTrigger=0,sThumbLX=0,sThumbLY=0,sThumbRX=0,sThumbRY=0))
neutral=core.input_signature(g)
for key in ('sThumbLX','sThumbLY','sThumbRX','sThumbRY'):
    for value in (-32768,32767):
        g[key]=value;assert core.input_signature(g)!=neutral
    g[key]=0
    assert core.input_signature(g)==neutral
g.sThumbLX=100;assert core.input_signature(g)==neutral
g.sThumbLX=0;g.wButtons=16384;assert core.input_signature(g)!=neutral
print('PASS: independent stick directions, release, noise tolerance and buttons recorded.')
