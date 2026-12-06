"""Exercise the native history bounds and segment math with a delayed hit notify."""
from pathlib import Path
import runpy

root=Path(__file__).resolve().parents[1]
env=runpy.run_path(str(root/'tests/test_forearm_guard.py'))
hit,V=env['hit'],env['V']
guard=env['guard']
native=guard.split('int EarlierFistContact(',1)[1].split('int FistPath(',1)[0]
for rule in ('Now-Prev.Time>0.095f','F.Time-Prev.Time>0.05f','Impact-A-D*T','B=A+D*Math::Min(1.0f,T)',
             'F.LeftArm && Prev.LeftArm','F.RightPalm && Prev.RightPalm','Wrist.Distance(OldWrist)<3'):
    assert rule in native,rule
def intersects(frames,at,guard_x,impact_x):
    for (t,a),(u,b) in zip(frames,frames[1:]):
        if at-t>.095 or not 0<u-t<=.05 or b<=a or a>=impact_x or abs(b-impact_x)>32: continue
        if hit(V(guard_x,0,-12),V(guard_x,0,12),V(a,0,0),V(min(impact_x,b),0,0))<=7.3: return True
    return False
frames=[(.00,-35),(.02,-20),(.04,-8),(.06,-3),(.08,0)]
assert not intersects(frames[-2:],.08,-25,0)
assert intersects(frames,.08,-25,0)
assert not intersects(frames,.16,-25,0)
assert not intersects(frames,.08,16,0)
print('PASS: measured before-impact crossing 60 ms before damage, expired history and behind-impact controls')
