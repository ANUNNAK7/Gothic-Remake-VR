"""Exercise the actual Lua notification branches independently of a headset."""
from pathlib import Path
import re
from lupa import LuaRuntime

main = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
vm = LuaRuntime()
for method, condition in (
    ("wheel", "if launch and h.menu_id:lower()"),
    ("loose", "if launch and name:lower()"),
    ("caught", "if id and id:lower()=='itmi_orenugget' and live(pickup.runtime)"),
):
    branch = main[main.index(condition):]
    branch = re.match(r".*?\bend\b", branch, flags=re.S).group()
    vm.execute(f"function {method}() {branch} end")

vm.execute("""
count=0; actor={};best=actor
live=function(v) return v~=nil end
pickup={runtime={NotifyVROreReleased=function(_,target) assert(target==actor);count=count+1 end,
                 NotifyVROreGrabbed=function(_,target) assert(target==actor);count=count-1 end}}
launch={};h={menu_id='ItMi_Orenugget'};name='BP_ItMi_Orenugget_World_C';id=h.menu_id
wheel();loose();caught();assert(count==1)
launch=nil;wheel();loose();assert(count==1)
launch={};h.menu_id='ItFo_Apple';name='BP_ItFo_Apple_World_C';id=h.menu_id
wheel();loose();caught();assert(count==1)
pickup.runtime=nil;h.menu_id='ItMi_Orenugget';id=h.menu_id
wheel();caught();assert(count==1)
""")
print("PASS: physical ore release, paid wheel release and regrab use the same item")
