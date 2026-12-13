from pathlib import Path
import json, math
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
core=lua.execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
rows=json.loads((root/'tests/trajectory_0357.json').read_text())['samples']
def replay(threshold):
    state=lua.table(); starts=[]
    for prev,row in zip(rows,rows[1:]):
        delta={k:(row['tip'][k]-row['player'][k])-(prev['tip'][k]-prev['player'][k]) for k in ('x','y','z')}
        length=math.sqrt(sum(v*v for v in delta.values()))
        direction=lua.table_from({k:v/length for k,v in delta.items()}) if length>.01 else None
        before=state.number
        core.swing_step(state,row['speed'],row['dt'],row['valid'],direction,threshold)
        if state.number!=before: starts.append(row['tick'])
    return starts
assert len(replay(1.2))==2
starts=replay(3.0)
assert len(starts)==1 and 1961<=starts[0]<=1970,starts
print('PASS: recorded preparation excluded; actual strike retained:',starts)
