from pathlib import Path
from lupa import LuaRuntime


def main():
    source = (Path(__file__).resolve().parents[1]/"scripts/gothic_vr.lua").read_text(encoding="utf-8")
    vm = LuaRuntime(unpack_returned_tuples=True)
    vm.execute(source)  # compile the complete module, including the actual engine-tick closure
    clock = source[source.index("    local phase_start=phases"):source.index("    local player=uevr.api:get_local_pawn",source.index("    local phase_start=phases"))]
    block = source[source.index("        local wheel_phase_start,wheel_phase"):source.index("        local bow_time=Core.profile_clock()")]
    vm.execute("""
        cfg={enabled=true};dialogue_input={active=false};dt=.02
        Core={profile_clock=function() clock_calls=clock_calls+1;return elapsed end,
              at_station=function() return false end}
        wheel={step=function() elapsed=elapsed+.220;trace=trace..'W' end}
        function sample_attack_input() elapsed=elapsed+.002;trace=trace..'A' end
        function run_attack_trial() elapsed=elapsed+.003;trace=trace..'T' end
        pickup={r={menu_def=true,menu_edible=true},
            magic_tick=function() elapsed=elapsed+.004;trace=trace..'M' end,
            begin_consumption=function() elapsed=elapsed+.007;trace=trace..'C' end}
        function run(sample,open,toggle)
            state={use_held=true,wheel_toggle=toggle}
            wheel.open=open;elapsed=0;clock_calls=0;trace=''
            local phases=sample and {}
    """ + clock + block + """
            return phases,clock_calls,trace
        end
    """)
    for is_open, toggle, key in ((False,False,"closed_tick"),(True,False,"open_tick"),
                                 (True,True,"close_requested"),(False,True,"open_requested")):
        phases,calls,trace = vm.globals().run(True,is_open,toggle)
        assert calls == 5 and trace == "WATMC"
        for field,ms in (("wheel_b_"+key,220),("wheel_attack_input",5),("wheel_magic_tick",4),
                         ("wheel_consume_input",7),("wheel_magic_input",236)):
            assert abs(phases[field]-ms)<1e-8
    _,calls,trace=vm.globals().run(False,False,False)
    assert calls==0 and trace=="WATMC"
    print("PASS: wheel timing accounts for a single delayed operation and preserves unsampled input")


if __name__=="__main__":
    main()
