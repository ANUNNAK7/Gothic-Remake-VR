from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8')
lua=LuaRuntime(unpack_returned_tuples=True);m=lua.execute(s)
assert m.scroll_step(30000,.02)==1
assert m.scroll_step(30000,.1)==0
assert m.scroll_step(30000,.23)==1
assert m.scroll_step(30000,.05)==0
assert m.scroll_step(30000,.08)==1
assert m.scroll_step(0,.02)==0
assert m.scroll_step(-30000,.02)==-1
assert m.scroll_step(30000,.02)==1
assert m.scroll_step(8000,.02)==0
print('PASS: scroll threshold, immediate step, initial delay, repeat rate, neutral and direction reversal')
