from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''pickup={end_climb=function() end};cfg={hx=-73};direct_trial={};rig={};state={};walk_input={};smooth_turn={}''')
a=s.index('local working_vr_flags=');b=s.index('cfg.public_show_fps=wheel.perf.enabled',a)
l.execute(s[a:b]+'''
set_working_vr(true)
assert(GothicVR_optimizer_vr_enabled())
assert(working_vr_enabled() and direct_trial.enabled and direct_trial.series and direct_trial.ordinary)
assert(not cfg.attack_on_contact and cfg.hx==-73)
direct_trial.enabled=false;assert(not working_vr_enabled())
set_working_vr(false);assert(not direct_trial.enabled and not direct_trial.series and not pickup.climb_enabled)
assert(not GothicVR_optimizer_vr_enabled())
set_working_vr(true);assert(working_vr_enabled())
''')
print('PASS: working VR includes ordinary NPC damage, disables cleanly, preserves calibration')
