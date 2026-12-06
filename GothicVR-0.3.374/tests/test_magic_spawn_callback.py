"""Run the launch state transitions from the AngelScript bodies using Lua mocks."""
import re
from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
native = root / "native/GothicVRBridge/Script"
primary = (native / "GothicVRFirebolt.as").read_text(encoding="utf-8")
others = (native / "GothicVRSpellProjectiles.as").read_text(encoding="utf-8")
bridge = (native / "GothicVRInventoryBridge.as").read_text(encoding="utf-8")

def body(source, name):
    return re.search(r"\b" + name + r"\([^{}]*?\)(?: const)?\s*\{\n(.*?)\n    \}", source, re.S).group(1)

def mock_method(name):
    lines = []
    for line in body(primary, name).splitlines():
        s = line.strip().rstrip(";")
        if not s or s.startswith("//"):
            continue
        s = s.replace("auto Bridge = UGothicVRInventoryBridge.GetDefaultObject()", "local Bridge = bridge")
        s = re.sub(r"^(?:float|AActor) ", "local ", s)
        s = re.sub(r"([\w.]+) \+= (.+)", r"\1 = \1 + \2", s)
        s = re.sub(r"\b(Ball|Bridge)\.(\w+)\(", r"\1:\2(", s)
        s = re.sub(r"([.\d])f\b", r"\1", s)
        s = s.replace("||", " or ").replace("!=", "~=").replace("!", "not ").replace("nullptr", "nil")
        s = s.replace("System::ClearAndInvalidateTimerHandle(Timer)", "timer_cleared=true")
        s = re.sub(r"^if \((.*?)\) (.*)$", r"if \1 then \2 end", s)
        lines.append(s)
    return f"function {name}(Ball)\n" + "\n".join(lines) + "\nend"

lua = LuaRuntime()
for method in ("Begin", "Finish", "End"):
    lua.execute(mock_method(method))
lua.execute("""
    bridge={VRMagicHookCount=0,PlaceVRSpell=function(self,b,late,age)
        if not b.owner or b.m_HasCollided then return false end
        b.pos=b.palm;b.moves=b.moves+1;b.late=late;return true
    end,VRSpellCaster=function(_,b) return b.owner end,
    ApplyVRProjectileLaunch=function(_,b) b.aims=b.aims+1 end}
    b={GetGameTimeSinceCreation=function(self) return self.time end,
       time=40,owner=true,palm=120,pos=-30,moves=0,aims=0}
    assert(Begin(b));assert(not Begin(b));assert(b.pos==120 and b.moves==1 and not b.late)
    b.time=40.02;b.pos=150;b.palm=90;Finish(b);assert(b.pos==150 and b.moves==1 and b.aims==1)
    End(b);assert(timer_cleared and not Active)
    b.time=100;b.owner=nil;assert(Begin(b));b.owner=true;b.time=100.02;Finish(b)
    assert(b.pos==90 and b.moves==2 and b.late);End(b)
    b.time=130;b.owner=nil;assert(Begin(b));b.time=130.5;b.owner=true;Finish(b);assert(b.moves==2);End(b)
    b.time=150;b.owner=nil;assert(Begin(b));b.owner=true;b.m_HasCollided=true;Finish(b);assert(b.moves==2);End(b)
""")
for text in (primary, others):
    assert text.count("if (!VRStart.Begin(this)) return;\n        Super::OnProjectileBeginPlay();") == text.count("void OnProjectileBeginPlay()")
    assert text.count("VRStart.End();") == text.count("void OnProjectileEndPlay()")
assert "VRMagicStartAfter = Projectile.GetActorLocation();" in body(bridge, "PlaceVRSpell")
assert "SetActorLocation" not in body(bridge, "ApplyVRProjectileLaunch")
assert "Projectile.GetWorld() != VRMagicOwner.GetWorld()" in body(bridge, "VRSpellCaster")
assert "Instigator != nullptr && Instigator != VRMagicOwner" in body(bridge, "VRSpellCaster")
print("PASS: early spawn once, late owner, no rewind, reused actor, late/collided suppression, caster/world checks")
