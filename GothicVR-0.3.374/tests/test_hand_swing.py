from pathlib import Path
import json
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
rows=json.loads((root/'tests/trajectory_hand_0359.json').read_text())['samples']
s=lua.table();m=lua.table();starts=[]
for r in rows:
    before=s.number
    core.hand_swing_step(s,m,lua.table_from(r['view']['relative']),r['dt'],r['valid'],1.2)
    if s.number!=before:
        delta=lua.table_from({k:s.start_delta[k]/100 for k in ('x','y','z')})
        starts.append((r['tick'],core.hand_direction(delta,lua.table_from(r['view']['right']))))
assert len(starts)==1 and starts[0][1]=='справа налево',starts
assert not s.active
for hz in (72,90,120):
    s=lua.table();m=lua.table();x=0
    def frames(speed,seconds):
        global x
        for _ in range(round(hz*seconds)):
            x+=speed/hz
            core.hand_swing_step(s,m,lua.table_from(dict(x=x,y=0,z=0)),1/hz,True,1.2)
    frames(.2,.5);assert s.number is None
    frames(2,.3);assert s.number==1 and core.swing_hit(s,'npc')
    frames(2,.1);assert not core.swing_hit(s,'npc')
    frames(-2,.3);assert s.number==2 and core.swing_hit(s,'npc')
    frames(0,.3);assert not s.active
    core.hand_swing_step(s,m,None,.01,False,1.2)
    assert m.previous is None and not s.active
    frames(0,.1);assert s.number==2
print('PASS: real recorded strike counted once with correct direction; slow setup, follow-up, deduplication, tracking reset at three frame rates.')

# An 0.8 m/s recovery lasts long enough to expire the damage window, but
# never reaches the old near-standstill threshold. Restart a deliberate swing.
for hz in (24,45,90):
    s=lua.table();m=lua.table();x=0
    frames(0,.2)
    for i in range(1,5):
        frames(2.5,.22)
        assert s.number==i and core.melee_contact_ready(s,m.speed)
        assert core.swing_hit(s,'BridgeGuard') and not core.swing_hit(s,'BridgeGuard')
        frames(-.8,.65)
        assert not s.active
    frames(0,1)
    assert s.number==4 and not core.swing_hit(s,'BridgeGuard')
print('PASS: four same-direction contacts after a moving recovery at 24/45/90 Hz')
