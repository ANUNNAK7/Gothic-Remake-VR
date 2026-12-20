"""Exercise the damage hook with an effect spec whose context getter returns a copy."""
import os
import re
from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
bridge = root / "native/GothicVRBridge/Script"
source = (bridge / "GothicVRBowDamage.as").read_text(encoding="utf-8")
runtime = (bridge / "GothicVRRuntime.as").read_text(encoding="utf-8")
resolver = runtime.split("float ResolveBowDraw(", 1)[1].split("\n    }", 1)[0]
for condition in ("Shooter != Hero", "Flight.Weapon != Weapon", "Flight.Expires < Now",
                  "Flight.Arrow == Causer", "Part.GetOwner() == Target", "Nearby != 1",
                  "return Original;", "BowFlights.RemoveAt(Candidate)"):
    assert condition in resolver
assert "BowFlights.Empty();" in runtime
assert source.count("Super::Execute(") == 1 and "ReplaceParentClass" in source
assert all(token not in source for token in ("ApplyDamage", "ApplyGameplayEffect"))


def method_body(name):
    """Translate this hook's small AS statement subset. AS out args share the harness scope."""
    method = source.split(" " + name + "(", 1)[1].split(") const\n    {", 1)[1].split("\n    }", 1)[0]
    result = []
    for line in method.splitlines():
        line = line.strip()
        if not line or line.startswith("//") or line == "{":
            continue
        if line == "}":
            result.append("end")
            continue
        if line == "else":
            assert result.pop() == "end"
            result.append("else")
            continue
        line = line.rstrip(";").replace("Super::", "Super.").replace("GameplayTag::", "GameplayTag.")
        line = line.replace("&&", " and ").replace("||", " or ").replace("!=", "~=").replace("!", "not ")
        line = re.sub(r"(?<=\d)f\b", "", line.replace("nullptr", "nil").replace("Math::Max", "math.max"))
        line = re.sub(r"Cast<\w+>\(", "Identity(", line)
        line = re.sub(r"^if \((.*)\) return false$", r"if \1 then return false end", line)
        line = re.sub(r"^if \((.*)\)$", r"if \1 then", line)
        if line == "FGameplayEffectContextHandle HitContext":
            line = "HitContext=nil"
        elif line == "FHitResult Impact":
            line = "local Impact={}"
        elif line.startswith("float PreviousDraw ="):
            line = line.removeprefix("float ")
        else:
            line = re.sub(r"^(auto|bool|float) ", "local ", line)
        result.append(line)
    return "\n".join(result)


lua = LuaRuntime()
lua.execute("function SetVRBowDraw(ExecutionParams)\n" + method_body("SetVRBowDraw") + "\nend")
lua.execute("function Execute(ExecutionParams, OutExecutionOutput)\n" + method_body("Execute") + "\nend")
lua.execute("""
function Identity(a) return a end
function IsValid(a) return a~=nil end
local hero={IsPlayerControlled=function() return true end}
local npc={IsPlayerControlled=function() return false end}
local target={}
local weaponTag='bow'
local weapon={GetItemType=function() return {MatchesTag=function(tag) return tag==weaponTag end} end}
local def={Get=function() return {GetDefaultObject=function() return weapon end} end}
GameplayTag={Item_Weapon_Bow='bow',Item_Weapon_Crossbow='crossbow'}
local bowEmpty=false
local runtime={Hero=hero,BowFlights={IsEmpty=function() return bowEmpty end},
    VRCrossbow={Phase=0,Flying={IsEmpty=function() return true end}}}
UGothicVRInventoryBridge={GetDefaultObject=function() return {Runtime=runtime} end}
local pending,actor,source,draw,other,super_calls,writes
local observations=0
runtime.ObserveProneProjectile=function(victim)
    assert(victim==target and super_calls==0)
    observations=observations+1
end
local arrow={}
runtime.ResolveBowDraw=function(shooter,w,causer,victim,impact,old)
    assert(shooter==hero and victim==target and w==weapon)
    if causer==arrow and pending then local d=pending;pending=nil;return d end
    return old
end
local function context()
    local snapshot={BowStretch=draw,WeaponUsed=def,Other=other}
    return {EffectCauser=actor,GetHitResult=function() end,
        GetHitContext=function() return snapshot end,
        SetHitContext=function(data) snapshot=data end}
end
local spec={GetContext=context,SetContext=function(handle)
    local hit=handle.GetHitContext()
    writes=writes+1;draw=hit.BowStretch;other=hit.Other
end}
local args={GetOwningSpec=function() return spec end,
    GetOwningSpecForPreExecuteMod=function() return spec end,
    GetSourceAbilitySystemComponent=function() return {GetAvatar=function() return source end} end,
    GetTargetAbilitySystemComponent=function() return {GetAvatar=function() return target end} end}
Super={Execute=function(_,out)
    super_calls=super_calls+1
    out.seen=context().GetHitContext().BowStretch
    other=38
end}
local function check(expected,expected_writes)
    draw=1;other=32;super_calls=0;writes=0;observations=0
    local out={};Execute(args,out)
    assert(out.seen==expected and super_calls==1 and writes==expected_writes)
    assert(draw==1 and other==38)
    assert(observations==(expected_writes>0 and 1 or 0))
end
pending=.42;actor=arrow;source=npc;check(1,0);assert(pending==.42)
source=hero;actor={};check(1,0);assert(pending==.42)
actor=arrow;check(.42,2);assert(pending==nil)
check(1,0)
pending=.5;check(.5,2);assert(pending==nil)
pending=1;check(1,2);assert(pending==nil)
pending=0;check(.2,2)
weaponTag='crossbow';bowEmpty=true
runtime.VRCrossbow.Phase=2
local boltContacts=0
runtime.ConsumeCrossbowDamage=function(w,b,v,hit)
    assert(w==weapon and b==arrow and v==target and super_calls==0)
    boltContacts=boltContacts+1
    return boltContacts~=2
end
check(1.2,2);assert(boltContacts==1)
runtime.VRCrossbow.Phase=0;check(1,0);assert(boltContacts==1)
runtime.VRCrossbow.Flying.IsEmpty=function()return false end
source=npc;check(1,0);assert(boltContacts==1)
source=hero;check(1,0);assert(boltContacts==2)
""")

script_root = Path(os.getenv("GOTHIC_SCRIPT_ROOT", "G1R/Script"))
damage = script_root / "GAS/Calculations/Damage.as"
if damage.is_file():
    game = damage.read_text(encoding="utf-8-sig")
    assert "float BowStretch = Math::Max(0.2f,hitData.BowStretch);" in game
    assert "weaponUsed.m_DamageBase" in game and "hitData.WeaponUsed.Get().GetDefaultObject()" in game
    expression = re.search(r"physicalDamage \+= ([^;\n]+\* BowStretch);", game)[1]
    damage_at = lua.eval("function(weaponDmg, sourceDexterty, targetResistance, BowStretch) "
                         "local attackMult,criticalMulti,targetDamageMultiplier=1,1,1; "
                         "return " + expression + " end")
    items = (script_root / "Items/GenericItems/RangedGeneric.as").read_text("utf-8-sig")
    def base_damage(name):
        block = re.search(r"class UItRw_Bow_" + name + r"\s*:\s*UBow\s*\{([^}]*)\}", items)[1]
        return float(re.search(r"Item_Damage_Physical_Point,\s*([\d.]+)f", block)[1])
    small, horn = base_damage("Small_01"), base_damage("Long_08")
    assert (small, horn) == (20, 68)
    assert damage_at(horn, 60, 10, 1) - damage_at(small, 60, 10, 1) == 48
    assert damage_at(horn, 60, 10, .5) - damage_at(small, 60, 10, .5) == 24
print("PASS: one stock damage call, NPC and unmatched shot passthrough, matched VR draw and scoped restore")
