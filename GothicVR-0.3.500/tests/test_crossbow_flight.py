from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
native = (root / "native/GothicVRBridge/Script/GothicVRCrossbow.as").read_text(encoding="utf-8")
runtime = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.execute("""
cfg={enabled=true};state={hmd_active=true};dialogue_input={};wheel={}
live=function(x) return type(x)=='table' end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
hero={};controller={};visual={};other={};comp={GetBowOrCrossbowWeapon=function() return visual end}
rig={weapon={},crossbow_fitted=2};Core={crossbow_nocks={[2]={1,2,3,4,5,6}}}
hero.GetCarryComponent=function()return {GetItemVisual=function()return equipped end}end
hero.K2_GetComponentsByClass=function()return {{GetBowOrCrossbowWeapon=function()return other end},comp}end
equipped=visual;uevr={api={find_uobject=function()return {}end}}
release=0;primes=0;cancel=0;clean=0;serial=0
rt={PrimeVRCrossbow=function(_,owner,c)assert(owner==hero and c==comp);primes=primes+1;phase=3;serial=serial+1;return serial end,
 QueueVRCrossbowShot=function(_,owner,c,o,d,rail,n)assert(c==comp and owner==hero and o.Y==12 and d.Z==1)
 assert(rail==rig.weapon and n.X==5 and n.Y==7 and n.Z==9)
 release=release+1;phase=1;serial=serial+1;return serial end,
 GetVRCrossbowPhase=function(_,s) return s==serial and phase or 0 end,
 WasVRCrossbowReleaseIssued=function(_,s) return s==issued end,
 CancelVRCrossbowShot=function(_,p,s) assert(p==hero and serial==s);cancel=cancel+1;if phase==1 or phase==3 then phase=0 end end}
pickup={runtime=rt,crossbow_preview=function(p,mode) assert(p==hero and mode=='handoff');clean=clean+1 end}
point={x=3,y=12,z=7};axis={X=0,Y=0,Z=1}
""")
start = source.index("function pickup.cancel_crossbow_shot(")
lua.execute(source[start:source.index("-- Only the player's", start)])
lua.execute("""
assert(pickup.prime_crossbow(hero));assert(not pickup.prime_crossbow(hero));assert(primes==1 and release==0)
assert(pickup.fire_crossbow(hero,controller,point,axis))
for i=1,20 do assert(not pickup.fire_crossbow(hero,controller,point,axis));pickup.crossbow_flight_tick(hero,controller,.02) end
assert(clean==1 and release==1 and pickup.crossbow_shot.pending)
state.menu_active=true;pickup.crossbow_flight_tick(hero,controller,0);assert(cancel==1 and not pickup.crossbow_shot.pending)
assert(pickup.crossbow_shot.pressed and pickup.crossbow_shot.retry_loaded)
assert(not pickup.fire_crossbow(hero,controller,point,axis));state.menu_active=false
assert(pickup.prime_crossbow(hero));equipped=other;pickup.crossbow_flight_tick(hero,controller,.02)
assert(cancel==2 and not pickup.crossbow_shot.priming)
equipped=visual;assert(pickup.fire_crossbow(hero,controller,point,axis));phase=2;issued=serial
state.menu_active=true;pickup.crossbow_flight_tick(hero,controller,0);assert(cancel==2 and pickup.crossbow_shot.pending)
phase=0;pickup.crossbow_flight_tick(hero,controller,.02);assert(not pickup.crossbow_shot.pending)
assert(pickup.crossbow_shot.retry_loaded==false)
state.menu_active=false;assert(pickup.prime_crossbow(hero));pickup.crossbow_flight_tick({},controller,.02)
assert(not pickup.crossbow_shot and cancel==2)
for i=1,8 do
 assert(pickup.prime_crossbow(hero))
 assert(pickup.fire_crossbow(hero,controller,point,axis))
 assert(not pickup.fire_crossbow(hero,controller,point,axis))
 issued=serial;phase=0;pickup.crossbow_flight_tick(hero,controller,.02)
 assert(pickup.crossbow_shot.retry_loaded==false)
end
-- A rejected native request has no side effects on the prepared rail.
local handoffs=clean
rt.QueueVRCrossbowShot=function()return 0 end
assert(not pickup.fire_crossbow(hero,controller,point,axis) and clean==handoffs)
""")

# Contracts against the actual native/game entry points. The stock engine and
# its inventory ledger are not emulated by this test.
assert "if (!ContinuePrime && !HasFreshNotch(Hero) && !Component.IsNotchingArrowOntoBow()" in native
assert 'if (Component.IsNotchingArrowOntoBow()) return;' in native
assert native.index("if (!NotchIssued)") < native.index("Component.ChangeState(Component.IsWaitingToFinishRelease()")
assert "EArcheryState::NotchArrowOntoBowFromQuickRelease : EArcheryState::NotchArrowOntoBowFromRelax" in native
assert 'if (!Equipped(Hero) || Component.IsWaitingToFinishRelease())' not in native
assert native.index("IssuedSerial = Serial;") < native.index("Component.OnQuickReleaseBowString();")
assert 'Deadline = Now + (Prime ? 1.5f : 0.60f)' in native and 'Deadline = Now + 0.75f' in native
assert 'Hero.StopAnimMontage(StaleClip)' in native
assert 'Montage_SetPlayRate' in native and 'Montage_SetPosition' not in native and 'Montage_JumpToSection' not in native
assert 'Actual.GetOwner() == Hero || Actual.GetOwner() == Visual' in native
assert native.count("Component.OnQuickReleaseBowString();") == 1
assert native.count("Component.OnReleaseBowStringOrCrossbow();") == 1
assert native.index('if (Phase == 3) { Close("primed"); return; }') < native.index("Phase = 2;")
assert native.index("Phase = 2;") < native.index("Component.OnQuickReleaseBowString();")
assert "Cast<ACrossBowBoltProjectileVisual>(Component.GetCurrentArrow())" in native
assert "Current.FreeAim();" in native and "Bolt.SetVelocity(Axis * Speed);" in native
assert "Runtime.VRCrossbow.Current.Bolt == this" in native and native.count("return Super::") == 2
assert "VRCrossbow.Reset();" in runtime
assert all(name not in native for name in ("SpawnActor", "RemoveItem", "ApplyDamage", "WantToShoot()", "SetControlRotation"))
print("PASS: crossbow-only ownership, one request per trigger, reload/prime, cancellation, accepted shot survival and stock single release contracts")
