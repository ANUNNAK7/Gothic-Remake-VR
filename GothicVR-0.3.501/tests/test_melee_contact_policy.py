from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
s={active=true,peak_speed=3,elapsed=.2,travel=.35,direction={x=0,y=-1,z=0}}
right={x=1,y=0,z=0}
assert(Core.melee_contact_ready(s,2))
assert(not Core.melee_contact_ready(s,.2)) -- resting blade after an earlier swing
s.elapsed=.8;assert(not Core.melee_contact_ready(s,3));s.elapsed=.2
assert(not Core.finisher_ready(s,2,'сверху вниз',right,.5)) -- defeated grace
assert(Core.finisher_ready(s,3,'сверху вниз',right,2.1))
assert(Core.finisher_ready(s,3,'сверху вниз',right,0))
assert(not Core.finisher_ready(s,2.1,'сверху вниз',right,2.1))
s.travel=.20;assert(not Core.finisher_ready(s,3,'сверху вниз',right,2.1));s.travel=.35
assert(not Core.finisher_ready(s,1.4,'сверху вниз',right,2))
s.direction={x=1,y=0,z=0};assert(Core.finisher_ready(s,3,'слева направо',right,2))
s.direction={x=0,y=1,z=0};assert(Core.finisher_ready(s,3,'снизу вверх',right,2))
s.direction={x=0,y=0,z=-1};assert(Core.finisher_ready(s,3,'не определено',right,2))
s.direction.z=1;assert(not Core.finisher_ready(s,3,'не определено',right,2)) -- withdrawing sword
local p=Core.raw_grip_position({X=8,Y=4,Z=5},{X=-12,Y=0,Z=0},{x=0,y=0,z=0})
assert(p.X==20 and p.Y==4 and p.Z==5) -- remove previous wall correction, not feed it back
''')
# Solver and wrist correction/IK must use the same frame; it cannot run twice.
l.execute('''
for _,left in ipairs({false,true}) do
    local weapon=left and 'l' or 'r'
    local free=left and 'r' or 'l'
    assert(not Core.melee_hand_free(weapon,true,left,false))
    assert(Core.melee_hand_free(free,true,left,false))
    assert(Core.melee_hand_free(free,true,left,true)==left)
end
''')
l.execute(s[s.index('local direct_trial={'):s.index('local function request_contact_attack(')] + '''
dialogue_input={}; cfg={}; rig={}; live=function(x) return x~=nil end
local cls={}; uevr={api={find_uobject=function() return cls end}}
local actor={get_full_name=function() return 'Digger' end,is_a=function() return true end}
local pawn={}; local hand=0; local seen=0
local runtime={IsCorpse=function() return false end,IsBodyGripActive=function(_,i,a) return i==hand and a==actor end}
local bridge={IsVRFinishingTarget=function() return true end,TryVRFinishingHit=function() seen=seen+1;return 1 end}
pickup={l={},r={},runtime=runtime,inventory_bridge=function() return bridge end}
direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true
contact={swing={number=1,active=true,peak_speed=2,elapsed=.12,travel=.16},
         motion={row={swing=1,direction='справа налево'}},hand_motion={speed=1.6}}
local function hit()
    local e={swing=1}
    try_direct_trial(pawn,actor,{},e)
    if e.direct_called then try_direct_trial(pawn,actor,{},e) end
    return e.direct_called
end
assert(not hit())
pickup.l.npc={actor=actor};assert(hit() and seen==1)
contact.swing.finish_reversing=true;assert(not hit());contact.swing.finish_reversing=false
cfg.weapon_left=true;assert(not hit());pickup.r.npc={actor=actor};hand=1;assert(hit() and seen==2)
contact.hand_motion.speed=.2;assert(not hit())
''')
tick=s[s.index('        update_stable_body(pawn,dt)'):s.index('        sample_attack_input(pawn,dt)')]
assert tick.count('update_contact(pawn,dt)')==1
assert tick.index('update_contact(pawn,dt)')<tick.index('pcall(pickup.weapon_hand')<tick.index('update_right_arm_preview(pawn)')
# Apply identical physical tilt to the hand anchor and the weapon anchor.
assert 'rotate_motion(driver.motion,cfg.rhx,cfg.rhy,cfg.rhz,tilt)' in s
assert 'rotate_motion(motion,cfg.rhx,cfg.rhy,cfg.rhz,driver.tilt or 0)' in s
print('PASS: contact speed/age, fresh strong contact, four slashes and thrust, withdrawal rejected, no wall feedback, same-frame IK')

