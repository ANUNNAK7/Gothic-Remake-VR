from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local w={x=0,y=0,z=0};local i={x=10,y=2,z=0};local p={x=10,y=-2,z=0}
local a=Core.magic_float(w,i,p,'r',0);assert(a.x==0 and a.y==0 and a.z==9)
local left=Core.magic_float(w,p,i,'l',0);assert(left.z==9)
for t=0,100 do
 local v=Core.magic_float(w,i,p,'r',t*.1);assert(v.z>=8.4 and v.z<=9.6)
end
local bad=Core.magic_float(w,w,w,'r',0);assert(bad.x==0 and bad.y==0 and bad.z==0)
-- Rotated palm: the float follows the palm normal, not global up.
local v=Core.magic_float(w,{x=10,y=0,z=2},{x=10,y=0,z=-2},'r',0)
assert(v.y==-9 and v.z==0)
''')
print('PASS: palm-relative float, mirrored hand, bounded bob, rotated palm, degenerate safety')
