from pathlib import Path
from lupa import LuaRuntime
import importlib.util
import json
import tempfile
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
lua.globals().M=lua.execute((root/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute('''
local q={x=0,y=0,z=0,w=1};local p={x=0,y=0,z=0};local d={x=0,y=0,z=-1}
local u,v,t=M.project(p,d,p,q,2,2,2,0,0)
assert(u==.5 and v==.5 and t==2)
u,v=M.project({x=1,y=.5,z=0},d,p,q,2,2,2,0,0)
assert(u==.75 and v==.25)
assert(M.project(p,{x=1,y=0,z=0},p,q,2,2,2,0,0)==nil)
assert(M.project(p,{x=0,y=0,z=1},p,q,2,2,2,0,0)==nil)
assert(M.project({x=10,y=0,z=0},d,p,q,2,2,2,0,0)==nil)
local r=M.rotate({x=0,y=1,z=0,w=0},d);assert(r.z==1)
''')
spec=importlib.util.spec_from_file_location('bridge',root/'mouse_bridge.py');bridge=importlib.util.module_from_spec(spec);spec.loader.exec_module(bridge)
assert bridge.valid_packet(dict(active=True,u=.5,v=.5))
for packet in ({},dict(active=True,u=float('nan'),v=0),dict(active=True,u=2,v=0),dict(active=False,u=.5,v=.5)):
    assert not bridge.valid_packet(packet)
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/'mouse.json'
    reader=bridge.MenuPackets()
    drag=dict(seq=10,active=True,u=.3,v=.7,down=True,menu=True,assign=True)
    path.write_text(json.dumps(drag),encoding='utf-8')
    assert reader.read(path,1)==drag
    path.write_text('{"seq":',encoding='utf-8')
    assert reader.read(path,1.02)==drag
    assert reader.read(path,1.26)=={}
    for i,data in enumerate(([1,2],None,{})):
        path.write_text(json.dumps(data),encoding='utf-8')
        assert reader.read(path,2+i)=={}
    drag['seq']=11
    path.write_text(json.dumps(drag),encoding='utf-8')
    assert reader.read(path,6)==drag
    path.write_text('{"seq":12,"active":false}',encoding='utf-8')
    assert not reader.read(path,6.01)['active']
print('PASS: panel projection, edges, parallel/backwards rays, quaternion rotation and packet validation')
