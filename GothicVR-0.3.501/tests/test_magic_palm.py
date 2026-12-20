from pathlib import Path
import os
import re

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
script = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(script)
lua.execute("""
    live=function(v) return v and not v.dead end
    pickup={};rig={};state={magic_cast=true,ticks=0};stable_body={}
    diagnostic_vec=function(v) return {x=v.X,y=v.Y,z=v.Z} end
    engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
    sampled_base={x=0,y=0,z=0,yaw=0};snapshot={x=100,y=30,z=-9,yaw=90}
    local w=engine_vec(0,0,0);local i=engine_vec(10,-4,0);local p=engine_vec(10,4,0)
    hand={GetSocketLocation=function(self,bone) return self[bone] end,w=w,i=i,p=p}
    rig.right_driver={obj=hand,wrist='w',palm_index='i',palm_pinky='p'}
    StructObject={new=function() return {} end};uevr={api={find_uobject=function() return {} end}}
""")
lua.execute(script[script.index("function pickup.restore_magic_effects"):script.index("function pickup.magic_bridge_info")])
lua.execute(script[script.index("function pickup.spell_palm"):script.index("function pickup.magic_pose(pawn")])
lua.execute("""
    local point=pickup.spell_palm('r')
    assert(math.abs(point.x-100)<.001 and math.abs(point.y-35)<.001 and point.z==-9)
    local src={};local npc={};local mesh={};local pawn={Mesh=mesh}
    local function emitter(socket,path)
        local loc=engine_vec(4,5,6)
        return {AttachParent=mesh,AttachSocketName={to_string=function() return socket end},
            Asset={get_full_name=function() return path end},RelativeLocation=loc,
            get_class=function() return {get_full_name=function() return 'NiagaraComponent' end} end,
            GetOwner=function() return pawn end,IsActive=function() return true end,
            K2_SetWorldLocation=function(self,v) self.RelativeLocation=v;self.moves=(self.moves or 0)+1 end,
            K2_SetRelativeLocation=function(self,v) self.RelativeLocation=v;self.restores=(self.restores or 0)+1 end}
    end
    local fx=emitter('weapon_r','/Game/VFX/Magic/charge')
    local unrelated=emitter('hand_r','/Game/VFX/Character/Dust')
    local wave=emitter('pelvis','/Game/VFX/Magic/IceWave')
    mesh.AttachChildren={fx,unrelated,wave};stable_body.source=mesh
    pickup.cast_emitters(pawn);assert(fx.moves==1 and not wave.moves and not unrelated.moves)
    hand.w.X=8;pickup.cast_emitters(pawn);assert(math.abs(fx.RelativeLocation.Y-39)<.001)
    state.magic_cast=false;pickup.cast_emitters(pawn);assert(fx.RelativeLocation.X==4 and fx.restores==1)
    state.magic_cast=true;pickup.cast_emitters(pawn);fx.AttachParent=npc
    pickup.cast_emitters(pawn);assert(fx.restores==1)
""")
native = (root / "native/GothicVRBridge/Script/GothicVRSpellProjectiles.as").read_text(encoding="utf-8")
classes = dict(re.findall(r"class \w+_GothicVR : (\w+)\s*\{(.*?)\n\}", native, re.S))
assert len(classes) == native.count("UCLASS(meta=(ReplaceParentClass))")
assert not any("Wave" in name or "Summon" in name or "StormFist" in name for name in classes)
wind = ("UGA_Spell_FistOfWind", "UGA_Spell_BreathOfDeath")
aimed = ("UGA_Spell_SpawnRepeatingProjectile", "UGA_Spell_Fireball", "UGA_Spell_BallLightning", *wind)
assert {name for name, code in classes.items() if "GetSpawnPositionServer_Scriptable" in code} == set(aimed)
assert {name for name, code in classes.items() if "GetSpawnRotationServer_Scriptable" in code} == set(wind)
assert "Super::OnUpdateSpellServer_Scriptable(DeltaTime)" in classes["UGA_Spell_SpawnRechargeableProjectile"]

def method(code, name):
    return re.search(r"\b"+name+r"\([^{}]*?\)(?: const| override)?\s*\{\n(.*?)\n    \}", code, re.S).group(1)

def compile_method(code, name):
    # Execute the branches and arguments from the shipped AS method with fake actors.
    body = method(code, name).strip()
    body = body.replace("auto Bridge = UGothicVRInventoryBridge.GetDefaultObject();", "local Bridge = bridge")
    body = body.replace("FVector Origin =", "local Origin =").replace("FVector Target =", "local Target =")
    body = re.sub(r"if \((.*?)\)\s*\{(.*?)\}", r"if \1 then \2 end", body, flags=re.S) if "{" in body else body
    if "then" not in body:
        body = re.sub(r"if \(([^\n]+)\)\s+return ([^;]+);", r"if \1 then return \2 end", body)
    body = body.replace("||", " or ").replace("!", "not ").replace("Super::", "Super.").replace("MagicScript::","MagicScript.")
    body = body.replace("Origin.Distance(Target)","distance(Origin,Target)").replace(";", "")
    return lua.eval("function(owner,actorToSpawnClass)\n"+body+"\nend")

lua.execute("""
    bridge={VRMagicOrigin=20,VRMagicTarget=90,HasVRMagicPose=function(owner) return owner=='hero' and fresh end,
      GetVRProjectileSpawnOrigin=function() return bridge.VRMagicOrigin end}
    Super={UpdateRayPosition=function() stock=stock+1 end,
      GetSpawnPositionServer_Scriptable=function(owner,cls) assert(cls=='def');return -7 end,
      GetSpawnRotationServer_Scriptable=function(owner,cls) assert(cls=='def');return -9 end}
    IsValid=function(x) return x~=nil end;GetTargetPosition=function() return m_Target end
    MagicScript={FindLookAtRotation=function(p,t) return t-p end};distance=function(p,t)return math.abs(t-p)end
    SetActorLocation=function(p) pos=p end;SetActorRotation=function(r) rot=r end
    FVector=function(x,y,z) assert(y==0 and z==0);return x end
    ParticleEndPositionParameterName='Final_Pos'
    Particle={SetVectorParameter=function(k,v) assert(k=='Final_Pos');length=v end};fresh=true;stock=0
""")
for name in aimed:
    f = compile_method(classes[name], "GetSpawnPositionServer_Scriptable")
    assert f("hero", "def") == 20 and f("npc", "def") == -7
    if name in wind:
        f = compile_method(classes[name], "GetSpawnRotationServer_Scriptable")
        assert f("hero", "def") == 70 and f("npc", "def") == -9
ray = compile_method(classes["ALightningRayVisual"], "UpdateRayPosition")
lua.execute("m_Source='hero';m_Target=55");ray()
assert lua.eval("pos==20 and rot==35 and length==35 and stock==0")
lua.execute("bridge.VRMagicOrigin=38");ray()
assert lua.eval("pos==38 and length==17")
lua.execute("m_Source='next target'");ray()
lua.execute("m_Source='hero';fresh=false");ray()
assert lua.eval("stock==2")
game = Path(os.getenv("GOTHIC_SCRIPT_ROOT", "G1R/Script")) / "GAS/Abilities/Spells"
if game.is_dir():
    ray_source = (game / "Visuals/Electric/LightningRayVisual.as").read_text(encoding="utf-8-sig")
    assert "UpdateRayPosition();" in method(ray_source, "Initialize")
    assert "UpdateRayPosition();" in method(ray_source, "Tick")
    assert "void UpdateRayPosition()" in ray_source
    for rel, expected in (("Fire/GA_Spell_Firebolt.as","UGA_Spell_SpawnRepeatingProjectile"),
                          ("Ice/GA_Spell_IceBolt.as","UGA_Spell_SpawnRepeatingProjectile"),
                          ("Wind/GA_Spell_FistOfWind.as","UGA_Spell_Wind"),
                          ("Wind/GA_Spell_BreathOfDeath.as","UGA_Spell_Wind")):
        assert ": "+expected in (game/"Spells"/rel).read_text(encoding="utf-8-sig")
print("PASS: tracked palm and emitters, spell-specific spawn overrides, first ray and moving beam, NPC/chained fallback")