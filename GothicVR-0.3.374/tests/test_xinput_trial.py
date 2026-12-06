from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
driver = source[source.index('local attack_trial='):source.index('if cb.on_xinput_get_state then')]
LuaRuntime().execute(driver + """
attack_trial.hold=0.15; attack_trial.polls=0
local function poll(i,bits)
    local p={Gamepad={wButtons=bits,sThumbLX=1234},dwPacketNumber=19}
    trial_packet(i,p)
    assert(p.Gamepad.sThumbLX==1234)
    return p.Gamepad.wButtons,p.dwPacketNumber
end
assert(poll(1,32)==32)
local bits,n=poll(0,32);assert(bits==16416 and n==20)
assert(poll(0,16416)==16416)
release_attack_key(0.16)
bits,n=poll(0,32);assert(bits==32 and n==21 and attack_trial.released)
assert(poll(0,16384)==16384) -- never clear the player's own button
""")
print('PASS: timed XInput press, packet numbers, physical buttons, stick and other controller.')
