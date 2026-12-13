"""Exercise the AS contact latch rather than simulating a projectile from the HMD."""
from pathlib import Path
from lupa import LuaRuntime

src = Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script"
runtime = (src / "GothicVRRuntime.as").read_text(encoding="utf-8-sig")
visual = (src / "GothicVRArrowImpact.as").read_text(encoding="utf-8-sig")

def body(signature):
    return runtime.split(signature, 1)[1].split("\n    {", 1)[1].split("\n    }", 1)[0]

# Translate the small contact observer into Lua. Every comparison and write
# below comes from the production method. A changed method must still parse.
observe = body("void ObserveBowContact(")
for old, new in (
    ("for (int I = 0; I < BowFlights.Num(); I++)", "for I=1,#BowFlights do"),
    ("BowFlights.IsEmpty()", "(#BowFlights==0)"), ("BowFlights[I].Expires < Now) continue;", "BowFlights[I].Expires < Now) then goto skip end"),
    ("float Now =", "local Now ="), ("!= GetWorld()) return;", "~= GetWorld()) then return end"),
    ("HitActor == Hero) return;", "HitActor == Hero) then return end"),
    ("||", " or "), ("&&", " and "), ("!=", "~="), ("!", "not "), ("return;", "do return end"),
    (";", ""), ("{",""), ("}","::skip:: end"),
):
    observe = observe.replace(old, new)
observe = observe.replace("0.20f","0.20")
lua = LuaRuntime()
lua.execute("function Observe(Arrow,HitActor) " + observe + " end")
lua.execute("""
local world={}
GetWorld=function()return world end
Ready=function()return true end
IsValid=function(x)return x~=nil end
GetGameTimeSinceCreation=function()return 4 end
local function actor()return {GetWorld=GetWorld} end
Hero=actor()
local arrow,other,victim,wall=actor(),actor(),actor(),actor()
local count=0
TryBowFinish=function(a)if a.downed then count=count+1 end end
local function launch()BowFlights={{Arrow=arrow,Expires=12,ContactSeen=false}} end
launch();Observe(arrow,victim);victim.downed=true;Observe(arrow,victim)
assert(count==0 and BowFlights[1].ContactSeen)
launch();Observe(other,victim);Observe(arrow,Hero);assert(not BowFlights[1].ContactSeen)
Observe(arrow,victim);Observe(arrow,victim);assert(count==1)
launch();Observe(arrow,wall);Observe(arrow,victim);assert(count==1)
launch();BowFlights[1].Expires=3;Observe(arrow,victim);assert(count==1)
launch();victim.GetWorld=function()return {}end;Observe(arrow,victim);assert(not BowFlights[1].ContactSeen)
""")
resolve = body("float ResolveBowDraw(")
assert resolve.index("if (Candidate < 0") < resolve.index("bool FirstContact = !BowFlights[Candidate].ContactSeen")
assert resolve.index("BowFlights.RemoveAt(Candidate)") < resolve.index("if (FirstContact) TryBowFinish(Target)")
assert "Finishable(Victim) && QueueFinisher(Hero, Victim, true) == 1" in body("void TryBowFinish(")
assert "class ABowArrowProjectileVisual_GothicVR : ABowArrowProjectileVisual" in visual
for hook in ("CanAttachArrowOnHitActor_Scriptable", "HasBouncingWhenHit_Scriptable"):
    assert visual.count("return Super::" + hook + "(HitActor, surfaceHardness);") == 1
assert "ApplyDamage" not in visual and "ApplyGameplayEffect" not in visual
print("PASS: real arrow contact, one decision per flight, shooter/world/expiry gates, stock impact and damage chain")

assert "ObserveProneProjectile(Victim,true)" in body("void TryBowFinish(")
