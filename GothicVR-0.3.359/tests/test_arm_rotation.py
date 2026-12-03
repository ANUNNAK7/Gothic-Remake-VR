from pathlib import Path
from lupa import LuaRuntime
import math
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
v=lambda x,y,z:lua.table_from(dict(x=x,y=y,z=z))
for a,b in [((1,0,0),(0,1,0)),((1,0,0),(-1,0,0)),((0,1,0),(0,-1,0)),((1,2,3),(-3,1,2)),((1,0,0),(1,0,0))]:
    q=core.turn_quat(v(*a),v(*b));p=lua.table_from(dict(x=a[0],y=a[1],z=a[2],w=0))
    inv=lua.table_from(dict(x=-q.x,y=-q.y,z=-q.z,w=q.w))
    r=core.quat_mul(core.quat_mul(q,p),inv)
    la=math.sqrt(sum(x*x for x in a));lb=math.sqrt(sum(x*x for x in b))
    for i,k in enumerate(('x','y','z')):assert abs(r[k]/la-b[i]/lb)<1e-6
assert core.turn_quat(v(0,0,0),v(1,0,0)) is None
print('PASS: bone direction rotations, opposite axes, arbitrary directions, zero-length rejection.')
