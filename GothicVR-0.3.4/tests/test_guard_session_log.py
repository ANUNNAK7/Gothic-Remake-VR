"""The last combat sample should survive idle reports, a failed write and level travel."""
from pathlib import Path

from lupa.lua54 import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
sample = source[source.index("function pickup.record_guard_sample("):source.index("function pickup.voice_diagnostic(")]
lua = LuaRuntime()
lua.execute("pickup={}; contact={}; state={ticks=1}; writes=0; fail=false")
lua.execute("""
json={dump_file=function(path, row)
    assert(path=='gothic_vr_guard_session.json')
    if fail then return false end
    writes=writes+1
    saved={incoming=row.observed.incoming,blocks=row.observed.blocks,parries=row.observed.parries,
           source=row.last_sampled_source,part=row.last_sampled_part}
end}
""")
lua.execute(sample)
lua.execute("""
local first,second={},{}
local report={guard_incoming_melee=0,guard_contacts=0,parry_contacts=0,guard_last_source='',guard_last_part=0}
pickup.record_guard_sample(first,report)
assert(writes==0)
report.guard_incoming_melee=1; report.parry_contacts=1
report.guard_last_source='Digger'..string.char(0); report.guard_last_part=4
fail=true; pickup.record_guard_sample(first,report); assert(writes==0)
fail=false; pickup.record_guard_sample(first,report); pickup.record_guard_sample(first,report)
assert(writes==1 and saved.incoming==1 and saved.parries==1 and saved.part==4 and saved.source=='Digger')
report.guard_incoming_melee=0; report.parry_contacts=0; report.guard_last_source=''
pickup.record_guard_sample(second,report); assert(writes==1)
report.guard_incoming_melee=2; report.guard_contacts=1; report.guard_last_part=3
pickup.record_guard_sample(second,report)
assert(writes==2 and saved.incoming==3 and saved.parries==1 and saved.blocks==1 and saved.part==3)
""")
print("PASS observed guard totals, idle samples, retry and replacement runtime")
