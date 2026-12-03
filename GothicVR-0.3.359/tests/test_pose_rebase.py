from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
c=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
v=lambda **kw:lua.table_from(kw)
old=v(x=100,y=200,z=300,yaw=0);new=v(x=110,y=220,z=305,yaw=90)
r=c.rebase_point(v(x=103,y=204,z=302),old,new)
assert abs(r.x-106)<1e-6 and abs(r.y-223)<1e-6 and abs(r.z-307)<1e-6
r=c.rebase_point(v(x=103,y=204,z=302),old,old)
assert abs(r.x-103)<1e-6 and abs(r.y-204)<1e-6
for key in ('x','y','z'):
    axis=dict(x=0,y=0,z=0);axis[key]=-30
    scale=c.longitudinal_scale(v(**axis),1.4)
    for k in ('x','y','z'):assert scale[k]==(1400 if k==key else 1000)
print('PASS: translation/yaw frame compensation and longitudinal-only stretch on all bone axes.')
