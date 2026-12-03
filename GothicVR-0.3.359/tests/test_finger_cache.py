from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core=lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
lua.execute('''
local parents,rotations=0,0
local obj={GetParentBone=function(_,b) parents=parents+1;return 'parent_'..b end}
local km={MakeRotator=function() return {} end,TransformRotation=function(_,rest) rotations=rotations+1;return {angle=rest.angle} end}
local joints={}
for i=1,30 do joints[i]={bone=tostring(i),rest={angle=i}} end
for frame=1,90 do
 for i,joint in ipairs(joints) do
  local parent,base=Core.finger_rest(joint,obj,km)
  assert(parent=='parent_'..i and base.angle==i)
 end
end
assert(parents==30 and rotations==30) -- previously 2700 each
local newjoint={bone='1',rest={angle=70}}
local parent,base=Core.finger_rest(newjoint,obj,km)
assert(base.angle==70 and parents==31 and rotations==31) -- rebuilt driver gets fresh data
''')
print('PASS: 30 joints x 90 frames retain values; immutable setup read once; new driver refreshes')
