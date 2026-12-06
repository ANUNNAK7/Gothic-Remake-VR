from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
v=lambda x,y,z:lua.table_from(dict(x=x,y=y,z=z))
for origin in ((0,0,0),(122000,-86000,-4900)):
    a=v(*origin)
    for offset in ((40,0,0),(10,-20,10),(100,0,0),(1,0,0),(0,0,45)):
        t=v(*(origin[i]+offset[i] for i in range(3)))
        result=core.arm_ik(a,t,v(0,-1,-.7),32,27)
        assert result is not None
        assert abs(core.distance(a,result.elbow)-32)<1e-5
        assert abs(core.distance(result.elbow,result.wrist)-27)<1e-5
        if 5.001<=core.distance(a,t)<=58.999: assert core.distance(result.wrist,t)<1e-5
assert core.arm_ik(v(0,0,0),v(0,0,0),v(0,-1,0),32,27) is None
assert core.arm_ik(v(0,0,0),v(40,0,0),v(1,0,0),32,27) is None
print('PASS: two-bone lengths, reachable targets, extension/fold limits, large world coordinates, degenerate poses.')
