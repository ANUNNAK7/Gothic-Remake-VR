from pathlib import Path
from lupa import LuaRuntime
l=LuaRuntime();c=l.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
for direction,suffix in [('справа налево','Right'),('слева направо','Left'),('сверху вниз','Top'),('снизу вверх','Bottom')]:
 assert c.direct_attack_tag(direction)=='Combat.Attack.'+suffix
assert c.direct_attack_tag('не определено') is None
v=lambda x,y:l.table_from({'x':x,'y':y})
for x,y,yaw,side in [(100,0,0,'Front'),(-100,0,0,'Back'),(0,100,0,'Right'),(0,-100,0,'Left'),(0,100,90,'Front'),(100,0,90,'Left')]:
 assert c.direct_source_tag(v(x,y),v(0,0),yaw)=='Combat.Direction.'+side
assert c.direct_source_tag(v(0,0),v(0,0),0) is None
print('PASS: four attack tags, target-relative quadrants, coincident positions')
