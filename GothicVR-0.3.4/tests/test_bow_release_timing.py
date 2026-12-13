"""Exercise actual Quest input-edge code with repeated polls, dropped polls and cancellation."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
script = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(script)
lua.execute("""
local outgoing=Core.bow_trigger_packet
for _,dt in ipairs({1/24,1/45,1/90}) do
    local input={pulse=.2}
    assert(outgoing(input,1)==0) -- nock and draw cannot spend ammo
    input.shot={time=0}
    input.shot.time=dt*2 -- two frames passed without a gamepad query
    for i=1,5 do assert(outgoing(input,9)==255) end
    input.shot.time=dt*3
    for i=1,5 do assert(outgoing(input,10)==0) end
    assert(math.abs(input.shot.up_s-input.shot.press_s-dt)<1e-7)
    assert(outgoing(input,11)==0)
    input.shot=nil;assert(outgoing(input,12)==0)
end
""")
runtime = (root / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
lease = runtime.split('int ArmVRBowRelease(', 1)[1].split('bool RememberBowFlight(', 1)[0]
for token in ('GetEquippedItemDefinition() != BowReleaseWeapon', 'Montage_GetPosition(Montage) > 0.15f',
              'Montage_GetPlayRate(BowReleaseMontage) - BowFastRate', 'Montage_SetPlayRate(BowReleaseMontage, BowNormalRate)',
              'Elapsed > 0.48f', 'Serial == BowReleaseSerial', 'if (BowReleaseDone', 'IsInConversation()'):
    assert token in lease, token
for stance in ('N', 'STL'):
    for mode in ('QuickShootReload', 'ShootReload'):
        assert f'n"Man_Bow_{stance}_{mode}_AnimMontage"' in lease
for unsafe in ('Montage_SetPosition', 'OnQuickReleaseBowString', 'SpawnActor', 'ApplyDamage', 'ServerReleaseBowString'):
    assert unsafe not in lease
projectile=script.split('function pickup.bow_projectile(dt)',1)[1].split('function pickup.bow_tick(',1)[0]
assert projectile.index('if not live(movement) then return end') < projectile.index('pickup.unassist_bow_arrow(shot,arrow,movement)') < projectile.index('if not movement:IsActive() then return end')
assert 'native_flying_s=shot.time' in script
print('PASS: one-frame observed trigger edges at 24/45/90 Hz, authored montage window and guarded rate restoration')

# Exercise the selection code from the release branch, including indeterminate
# delivery. Two transports for one physical release must never both fire.
start = script.index('                    if live(pickup.runtime) then', script.index("b.release_mode='sampled_quick_release'"))
end = script.index('                    if live(arrow) then pickup.bow_register_arrow', start)
lua.execute("function choose(b,pawn,def,id,arrow,component)\n" + script[start:end] + "\nend")
lua.execute("""
function live(x) return type(x)=='table' end
local calls,mode,known=0,true,true
local runtime={get_class=function() return {find_function=function() return known and 1 or nil end} end,
    ArmVRBowRelease=function() return 4 end,
    QueueVRNockedRelease=function(_,serial,component,arrow)
        assert(serial==4 and component.m_CurrentArcheryState==6 and live(arrow))
        calls=calls+1
        if mode=='error' then error('unknown delivery') end
        return mode
    end}
pickup={runtime=runtime}
local function run(state,arrow,disabled)
    calls=0
    local b={release_mode='sampled_quick_release',pulse=0,shot={time=0},direct_failed_item=disabled}
    choose(b,{},{},'longbow',arrow,{m_CurrentArcheryState=state})
    return b,Core.bow_trigger_packet(b,10)
end
local b,out=run(6,{})
assert(b.shot.direct and calls==1 and out==0)
b,out=run(11,{});assert(calls==0 and out==255)
b,out=run(6,nil);assert(calls==0 and out==255)
b,out=run(6,{},'longbow');assert(calls==0 and out==255)
known=false;b,out=run(6,{});assert(calls==0 and out==255);known=true
mode=false;b,out=run(6,{});assert(calls==1 and out==255)
mode='error';b,out=run(6,{});assert(calls==1 and b.shot.uncertain and out==0)
""")
assert lease.count('Bow.ChangeState(EArcheryState::QuickReleaseBowString)') == 1
assert lease.index('BowCommandAfterRelease = Elapsed;') < lease.index('Bow.ChangeState(')
assert 'if (BowCommandAccepted && BowCommandAfterRelease < 0.0f)' in lease
assert 'Bow.GetCurrentArrow() != Arrow' in lease and 'Carry.GetItemVisual() != Visual' in lease
assert 'Elapsed > 0.12f || !CanReleaseNockedVRArrow(Bow,Arrow)' in lease
assert 'ActorLocation()-Visual.GetActorLocation()' in lease and 'Bow.IsAiming()' in lease
print('PASS: already-nocked stock release, not-ready fallback, ambiguous result suppression, one native stock transition')
