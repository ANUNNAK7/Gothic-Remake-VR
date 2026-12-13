from pathlib import Path
from lupa import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
forward=lua.table_from(dict(x=1,y=0,z=0))
back=lua.table_from(dict(x=-1,y=0,z=0))
def step(s, speed, frames, direction=forward, dt=.01):
    for _ in range(frames): core.swing_step(s,speed,dt,True,direction)
# Isolated speed spikes and alternating tracking jitter never start attacks.
s=lua.table()
for _ in range(20):
    step(s,4,1);step(s,.1,2)
assert not s.active and s.number is None
for _ in range(30):
    step(s,3,1,forward);step(s,3,1,back)
assert s.number is None
step(s,2.95,100)
assert s.number is None
# Four deliberate strokes, each followed by a slow return: exactly four attacks.
for i,d in enumerate((forward,back,forward,back),1):
    step(s,4,20,d)
    assert s.active and s.number==i
    assert core.swing_hit(s,'target-a')
    assert not core.swing_hit(s,'target-a')
    assert core.swing_hit(s,'target-b')
    step(s,.7,40,back if d==forward else forward)
    step(s,.1,20)
    assert not s.active and s.number==i
# A single reversed frame cannot reset per-target deduplication.
s=lua.table();step(s,4,40)
assert s.number==1 and core.swing_hit(s,'target-a')
step(s,3,1,back);step(s,4,10)
assert s.number==1 and not core.swing_hit(s,'target-a')
# A sustained deliberate reversal still supports a fast follow-up attack.
step(s,4,10,back)
assert s.number==2 and core.swing_hit(s,'target-a')
core.swing_step(s,100,1,False,back)
assert not s.active and not core.swing_hit(s,'target-a')
# Comparable results across representative headset frame rates.
for hz in (72,90,120):
    s=lua.table();step(s,4,round(hz*.2),dt=1/hz)
    assert s.number==1
print('PASS: jitter, four strokes with slow returns, deduplication, sustained reversal, tracking reset, frame rates.')
for yaw in (0,90,180,-90):
    import math
    angle=math.radians(yaw)
    for side,up,label in [(-15,0,'справа налево'),(15,0,'слева направо'),(0,-15,'сверху вниз'),(0,15,'снизу вверх')]:
        delta=lua.table_from(dict(x=-side*math.sin(angle),y=side*math.cos(angle),z=up))
        assert core.blade_direction(delta,yaw)==label
assert core.blade_direction(lua.table_from(dict(x=20,y=1,z=2)),0) is None
assert core.blade_direction(lua.table_from(dict(x=0,y=15,z=15)),0) is None
print('PASS: four blade directions at four headings; thrusts and diagonals are not forced into a direction.')
