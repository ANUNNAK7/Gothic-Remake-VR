"""Exercise the first-contact gate used by the stock bolt hit and damage callbacks."""
from pathlib import Path

from lupa import LuaRuntime


scripts = Path(__file__).resolve().parents[1] / 'native/GothicVRBridge/Script'
runtime = (scripts / 'GothicVRRuntime.as').read_text(encoding='utf8')
crossbow = (scripts / 'GothicVRCrossbow.as').read_text(encoding='utf8')
method = runtime.split('void ObserveCrossbowContact(', 1)[1].split('\n    {', 1)[1].split('\n    }', 1)[0]
for old, new in (
    ('for (int I = 0; I < VRCrossbow.Flying.Num(); I++)', 'for I=1,#VRCrossbow.Flying do'),
    ('VRCrossbow.Flying[I].Bolt != Bolt) continue;', 'VRCrossbow.Flying[I].Bolt != Bolt) then goto skip end'),
    ('        }\n        for', '        end\n        for'), ('        }', '        ::skip:: end'),
    ('float Now =', 'local Now ='), ('||', ' or '), ('&&', ' and '), ('!=', '~='), ('!', 'not '),
    (') return;', ') then return end'), (' == Bolt)\n', ' == Bolt) then\n'), ('{', ''),
    ('return;', 'do return end'), (';', ''),
):
    method = method.replace(old, new)
method = method.replace("0.20f","0.20")
lua = LuaRuntime()
lua.execute('function contact(Bolt,HitActor) ' + method + ' end')
record = runtime.split('void RecordBoltImpact(', 1)[1].split('\n    {', 1)[1].split('\n    }', 1)[0]
lua.execute('function RecordBoltImpact(Serial,HitActor,Now) ' + record.replace(';', '') + ' end')
lua.execute("""
local world={}
GetWorld=function()return world end
GetGameTimeSinceCreation=function()return 5 end
IsValid=function(x)return x~=nil end
local enabled=true
Ready=function()return enabled end
local function actor()return {GetWorld=GetWorld,GetName=function()return 'test_actor' end} end
Hero=actor()
local bolt,other,victim,wall=actor(),actor(),actor(),actor()
local finishes=0
TryBowFinish=function(target)if target.downed then finishes=finishes+1 end end
local function launch(flying)
    local f={Bolt=bolt,Until=9,ContactSeen=false,ShotSerial=17}
    VRCrossbow={Phase=flying and 0 or 2,Deadline=6,Current=flying and {} or f,Flying=flying and {f} or {}}
    return f
end
for _,flying in ipairs({false,true}) do
    local initial=finishes
    local f=launch(flying)
    victim.downed=false
    contact(bolt,Hero);contact(other,victim);assert(not f.ContactSeen)
    contact(bolt,victim);victim.downed=true;contact(bolt,victim)
    assert(VRCrossbow.LastContactSerial==17 and VRCrossbow.LastContactActor=='test_actor' and VRCrossbow.LastContactTime==5)
    assert(f.ContactSeen and finishes==initial)
    f=launch(flying);contact(bolt,wall);contact(bolt,victim);assert(finishes==initial)
    f=launch(flying);enabled=false;contact(bolt,victim);enabled=true;assert(not f.ContactSeen)
    victim.GetWorld=function()return {}end;contact(bolt,victim);victim.GetWorld=GetWorld
    assert(not f.ContactSeen)
    contact(bolt,victim);contact(bolt,victim);assert(f.ContactSeen and finishes==initial+1)
    f=launch(flying);f.Until=4;VRCrossbow.Deadline=4;contact(bolt,victim);assert(not f.ContactSeen)
end
""")
hook = crossbow.split('class ACrossBowBoltProjectileVisual_GothicVR', 1)[1]
assert hook.index('ObserveCrossbowContact(this, HitActor)') < hook.index('Close("impacted_before_redirect")')
for name in ('CanAttachArrowOnHitActor_Scriptable', 'HasBouncingWhenHit_Scriptable'):
    body = hook.split('bool ' + name + '(', 1)[1].split('\n    }', 1)[0]
    assert body.index('RecordVRBoltContact(HitActor)') < body.index('return Super::' + name)
damage = runtime.split('bool ConsumeCrossbowDamage(', 1)[1].split('\n    }', 1)[0]
assert 'Part.GetOwner() == Victim' in damage and 'if (Current || Slot >= 0) return false;' in damage
assert 'Now > Flight.Until || !Flight.MatchesDamage(' in damage
assert 'if (DamageSeen || Weapon != SourceWeapon || !IsValid(Bolt))' in crossbow
assert damage.index('VRCrossbow.Flying[Slot].DamageSeen = true') < damage.index('ObserveCrossbowContact(Bolt, Victim)')
assert 'Weapon == SourceWeapon' in crossbow and 'Current.Weapon = Definition' in crossbow
print('PASS: short and long flight, pre-defeat, expiry, foreign/world/hero hits and one stock impact')

assert "TryBowFinish(HitActor)" in record
assert "ObserveProneProjectile(Victim,true)" in runtime
