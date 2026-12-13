import math
from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
v=lambda **kw: lua.table_from(kw)
for angle in (0,math.pi/2,math.pi,-math.pi/2):
    right=core.view_right(v(x=0,y=math.sin(angle/2),z=0,w=math.cos(angle/2)))
    assert abs(right.x-math.cos(angle))<1e-6
    assert abs(right.z+math.sin(angle))<1e-6
    for side,up,label in [(-.12,0,'справа налево'),(.12,0,'слева направо'),(0,-.12,'сверху вниз'),(0,.12,'снизу вверх')]:
        assert core.hand_direction(v(x=side*right.x,y=up,z=side*right.z),right)==label
    assert core.hand_direction(v(x=.01*right.x,y=0,z=.01*right.z),right) is None
    assert core.hand_direction(v(x=-.2*right.z,y=0,z=.2*right.x),right) is None
    assert core.hand_direction(v(x=.12*right.x,y=.12,z=.12*right.z),right) is None
assert core.view_right(v(x=0,y=0,z=math.sqrt(.5),w=math.sqrt(.5))) is None
print('PASS: HMD horizontal axes, four directions at four headings, small motions, thrusts, diagonals, degenerate axis.')
