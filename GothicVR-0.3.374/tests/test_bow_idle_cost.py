from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
live=function(v) return type(v)=='table' end
cfg={enabled=true};state={hmd_active=true};dialogue_input={};wheel={}
pickup={bow={},runtime={GetVRRangedTraining=function() return 2 end},bow_grab=function() grabs=grabs+1;return true end,end_bow=function() end,restore_idle_arrow=function() end}
grabs=0;reads=0;distance=.1;quiver=false;ammo=true;takes=0
pickup.take_quiver_arrow=function() takes=takes+1;return quiver and ammo end
vr={get_left_controller_index=function() return 0 end,get_right_controller_index=function() return 1 end}
pose=function(side) reads=reads+1;return {x=side=='l' and 0 or distance,y=0,z=0} end
pawn={GetCarryComponent=function() return {GetEquippedItemDefinition=function() return {get_full_name=function() return 'ItRw_Bow_Test' end} end} end}
''')
a=s.index('function pickup.bow_tick');b=s.index('    pickup.bow_projectile(dt)',a)
l.execute(s[a:b]+'return fire\nend')
l.execute('''
for i=1,100 do pickup.bow_tick(pawn,{},.02) end
assert(reads==0 and grabs==0)
assert(Core.quiver_zone(-18,22,-4) and Core.quiver_zone(-10,14,12))
assert(Core.quiver_zone(-20,-7,10) and Core.quiver_zone(-16,0,0))
assert(not Core.quiver_zone(0,0,5) and not Core.quiver_zone(-15,-36,0))
assert(not Core.quiver_zone(25,20,-5) and not Core.quiver_zone(-20,-22,0) and not Core.quiver_zone(0,12,-50))
local function step(pressed) state.bow_trigger=pressed;return pickup.bow_tick(pawn,{},.02) end
step(true);quiver=true;step(true);step(false)
assert(not pickup.bow.carried and takes==1 and reads==0)
ammo=false;step(true);step(false);assert(not pickup.bow.carried and reads==0)
ammo=true;step(true);assert(pickup.bow.carried and not pickup.bow.active and reads==2 and grabs==0)
assert(not step(false) and not pickup.bow.carried) -- drop before the string
step(true);step(true);assert(pickup.bow.active and grabs==1)
assert(not step(false) and not pickup.bow.carried) -- insufficient draw
step(true);step(true);distance=.3;step(true);assert(grabs==2)
assert(step(false)==true and not pickup.bow.carried)
local last=reads;assert(not step(false) and reads==last and grabs==2)
pickup={bow={}};state={bow_active=true,ticks=0};rig={};saved=nil
json={dump_file=function(_,v) saved=v end}
''')
l.execute(s[s.index('function pickup.bow_performance'):s.index('function pickup.end_bow')])
l.execute('''
pickup.bow_performance(.1,0,0,0)
state.bow_active=false
for i=1,31 do state.ticks=i;pickup.bow_performance(.1,0,0,0) end
assert(saved.phases.holstered.frames>=29)
''')
print('PASS: idle skips tracking/geometry, acquire once, pull/release intact, final holstered sample flushed')
