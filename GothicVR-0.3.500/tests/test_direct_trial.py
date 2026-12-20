from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
s = (root/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l = LuaRuntime()
l.globals().Core = l.execute(s)
l.execute("""
dialogue_input={};rig={};live=function(a) return a~=nil end
pawn={};npc={get_full_name=function()return 'Wolf'end,is_a=function() return true end}
dummy={get_full_name=function()return 'Character_AITestDummy-GothicVR_Training'end,is_a=npc.is_a}
stone={get_full_name=function()return 'Wall'end,is_a=function()return false end}
contact={clock=1,swing={number=1,active=true,peak_speed=3,elapsed=.12,travel=.42,direction={x=1,y=0,z=0}},
 motion={row={swing=1,direction='слева направо'},right={x=1,z=0}},hand_motion={speed=3}}
calls=0; finishes=0; corpse=false; defended=false
pickup={runtime={DefendingAgainst=function()return defended end,IsCorpse=function()return corpse end,
 QueueVRMeleeHit=function(self,p,t,h,tag) assert(h.valid and tag.TagName=='Combat.Attack.Left');calls=calls+1;return true end},
 inventory_bridge=function()return {IsVRFinishingTarget=function()return down end,
 TryVRFinishingHit=function()finishes=finishes+1;return protected and 2 or 1 end}end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return {Conv_StringToName=function(_,v)return v end}end}end}}
StructObject={new=function()return {}end};json={dump_file=function()end}
""")
l.execute(s[s.index('local direct_trial='):s.index('local function request_contact_attack(')] + """
direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true
function sample(target)
 local e={swing=contact.swing.number}
 for i=1,20 do try_direct_trial(pawn,target,{valid=true},e) end
 return e
end
function advance() contact.clock=contact.clock+1;contact.swing.number=contact.swing.number+1;contact.motion.row.swing=contact.swing.number end
assert(sample(npc).direct_called and calls==1)
advance();sample(stone);sample(pawn);assert(calls==1)
contact.parried={[npc]=contact.swing.number};local blocked=sample(npc);contact.parried=nil
try_direct_trial(pawn,npc,{valid=true},blocked);assert(blocked.damage_gate=="weapon_clash" and calls==1)
rig.clash_actor=npc;sample(npc);rig.clash_actor=nil;assert(calls==1)
corpse=true;sample(npc);corpse=false;assert(calls==1)
down=true;assert(sample(npc).finisher_result==1 and finishes==1 and calls==1)
advance();protected=true;assert(sample(npc).finisher_result==2 and finishes==2 and calls==1)
advance();sample(dummy);assert(finishes==2 and calls==1)
contact.hand_motion.speed=.3;sample(npc);assert(finishes==2)
direct_trial.ordinary=false;down=false;contact.hand_motion.speed=3;sample(npc);assert(calls==1)
sample(dummy);assert(calls==2)

-- Run tracking and the actual damage-queue gate together. Keep the same
-- target for the entire series, including when the hand moves back to reset.
direct_trial.ordinary=true; direct_trial.pawn=nil
contact.swing={}; contact.hand_motion={}; contact.clock=0
local x=0
local function move(speed,frames,touch)
    for frame=1,frames do
        contact.clock=contact.clock+1/45; x=x+speed/45
        Core.hand_swing_step(contact.swing,contact.hand_motion,{x=x,y=0,z=0},1/45,true,1.2)
        if touch and contact.swing.active then
            if Core.swing_hit(contact.swing,'Wolf') then
                contact.motion.row.swing=contact.swing.number
                contact.test_event={swing=contact.swing.number}
            end
            try_direct_trial(pawn,npc,{valid=true},contact.test_event)
        end
    end
end
move(0,9,false)
local before=calls
for strike=1,4 do
    move(2.5,10,true)
    assert(calls==before+strike,'expected one queued hit for swing '..strike)
    move(-.8,30,false)
end
move(0,45,true)
assert(calls==before+4)
""")
print('PASS: real contact, queued stock hit, training, cooldown, defeat, protection, held contact, block and corpse')
