from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute(s)
lua.globals().Core=core
lua.execute('''
assert(select(2,Core.vertical_stick(30000,0))==1)
assert(select(2,Core.vertical_stick(30000,1))==nil)
assert(select(2,Core.vertical_stick(-30000,1))==nil)
assert(Core.vertical_stick(0,1)==0)
assert(select(2,Core.vertical_stick(-30000,0))==-1)
local d=Core.climb_delta({x=0,y=0,z=10},{x=0,y=0,z=0});assert(d.z==10)
assert(Core.climb_delta({x=0,y=0,z=200},{x=0,y=0,z=0})==nil)
assert(Core.climb_delta({x=0,y=0,z=60},{x=0,y=0,z=0}).z==12)
pickup={l={},r={}};state={climbing=true};live=function(o) return o~=nil end
''')
lua.execute(s[s.index('pickup.climb={}'):s.index('function pickup.climb_tick')])
lua.execute('''
local mode=nil
pickup.climb.movement={SetMovementMode=function(self,m) mode=m end}
pickup.l.climb={};pickup.r.climb={}
pickup.end_climb()
assert(mode==3 and not state.climbing and pickup.l.climb==nil and pickup.r.climb==nil)
pickup.end_climb()
''')
print('PASS: stick hysteresis, pull direction, displacement limit, tracking discontinuity, release and repeated cleanup')
