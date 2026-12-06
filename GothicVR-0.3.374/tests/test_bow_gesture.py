from pathlib import Path
from lupa import LuaRuntime
l=LuaRuntime(unpack_returned_tuples=True)
l.globals().Core=l.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
l.execute('''
local s={};local left={x=0,y=0,z=0}
local function step(x,down,valid) return Core.bow_step(s,left,{x=x,y=0,z=0},down,.02,valid~=false) end
assert(not step(.1,false));assert(not step(.1,true));assert(s.active)
for i=2,5 do assert(not step(i*.1,true)) end
assert(step(.5,false));assert(not step(.5,false))
assert(not step(.5,true));assert(not s.active);assert(not step(.5,false))
assert(not step(.1,true));assert(not step(.15,false)) -- insufficient pull
step(.1,true);step(.7,true);assert(not step(.7,false)) -- tracking jump
step(.1,true);step(.2,true,false);assert(not step(.3,false)) -- interruption
''')
print('PASS: near-hand acquisition, pull/release once, minimum draw, tracking jump and interruption')
