from pathlib import Path
from lupa import LuaRuntime
source=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core=lua.execute(source)
driver=source[source.index('local attack_trial='):source.index('if cb.on_xinput_get_state then')]
lua.execute("dialogue_input={active=false}")
lua.execute("local json={dump_file=function() end}\n"+driver+"""
for direction,mask in pairs({['справа налево']=16384,['слева направо']=8192,['сверху вниз']=4096,['снизу вверх']=32768}) do
    assert(Core.attack_mask(direction)==mask)
    assert(begin_attack_press(direction))
    assert(not begin_attack_press(direction))
    local p={Gamepad={wButtons=32,sThumbLX=123,sThumbRY=-456},dwPacketNumber=10}
    trial_packet(0,p)
    assert(p.Gamepad.wButtons==mask+32)
    assert(p.Gamepad.sThumbLX==123 and p.Gamepad.sThumbRY==-456)
    release_attack_key(.16)
    p.Gamepad.wButtons=32;trial_packet(0,p)
    assert(p.Gamepad.wButtons==32 and attack_trial.released)
end
assert(not begin_attack_press('не определено'))
assert(not attack_trial.hold)
""")
print('PASS: all four observed button mappings, press/release, busy guard, unknown direction rejection, stick preservation.')
