from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
c=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
assert c.follow_body_yaw(0,40,0,.02,65)==0
assert 0<c.follow_body_yaw(0,90,0,.02,65)<=2.4+.00001
assert abs(c.follow_body_yaw(170,-170,0,.02,65)-170)<.001
assert c.follow_body_yaw(0,90,90,.02,65)==90
assert c.turn_input(0)==0 and c.turn_input(1000)==0
assert c.turn_input(32767)==1 and c.turn_input(-32768)==-1
v=lambda x,y,z:lua.table_from(dict(x=x,y=y,z=z))
r=c.reachable_arm(v(0,0,0),v(70,0,0),v(0,-1,-.7),32,27)
assert c.distance(r.wrist,v(70,0,0))<.02 and 1<r.stretch<1.5
r=c.reachable_arm(v(0,0,0),v(400,0,0),v(0,-1,-.7),32,27)
assert r.stretch==1.5 and r.error>300
angle=0
for _ in range(500):angle=c.wrap_angle(angle+90*.01)
assert abs(angle-90)<.00001
print('PASS: head deadzone, threshold follow, angle wrapping, stick deadzone/full revolutions, hand reach and tracking limit.')
