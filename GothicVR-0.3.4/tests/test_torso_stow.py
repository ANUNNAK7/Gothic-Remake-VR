from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
c=LuaRuntime().execute(s)
for lateral in (-20,0,20):
    for z in (-30,-50,-75):
        assert c.stow_zone(0,lateral,z), (lateral,z)
for point in ((10,0,-10),(0,0,0),(0,0,-100),(35,0,-45),(0,40,-45),(-40,0,-45)):
    assert not c.stow_zone(*point), point
assert c.stow_zone(-25,25,-20) # original shoulder gesture
assert not c.stow_zone(-25,-25,-20) # opposite shoulder unchanged
print('PASS: both sides of torso, chest/abdomen, mouth/ground/reach excluded, old shoulder preserved')
