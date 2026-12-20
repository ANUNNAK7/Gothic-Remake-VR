from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute(src[src.index('function Core.native_pick_visual('):src.index('local function update_arm_preview(')])
vm.execute("""
function live(c) return c and not c.destroyed end
local function part(visible)
    return {bVisible=visible,writes=0,SetVisibility=function(self,v,children)
        assert(children==false and not self.destroyed)
        self.writes=self.writes+1;self.bVisible=v
    end}
end
local hand,sleeve=part(true),part(true)
local arm={model=sleeve,contact_pose={}}
for i=1,30 do assert(Core.native_pick_visual(arm,hand,true)) end
assert(hand.writes==1 and sleeve.writes==1 and not arm.contact_pose)
assert(not Core.native_pick_visual(arm,hand,false))
assert(hand.bVisible and sleeve.bVisible and hand.writes==2 and sleeve.writes==2)
hand.bVisible=false
assert(Core.native_pick_visual(arm,hand,true))
sleeve.destroyed=true;arm.model=part(true)
assert(not Core.native_pick_visual(arm,hand,false))
assert(not hand.bVisible and arm.model.writes==0)
assert(Core.native_pick_side('a_man_t1h_n_pickandequip_up_r_montage')=='r')
assert(not Core.native_pick_side('lockpick') and not Core.native_pick_side('pickpocket'))
""")
print('Native arm presentation preserves prior visibility and excludes lockpicking/telekinesis')
