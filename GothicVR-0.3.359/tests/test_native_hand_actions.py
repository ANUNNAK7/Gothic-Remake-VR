from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute(src[src.index('function Core.sample_hand_action'):src.index('function menu_pointer.native_dialogue(')])
vm.execute("""
local strings={Conv_StringToName=function(_,s) return s end}
local ability={}
uevr={api={find_uobject=function(_,s)
    if s:find('Kismet') then return {get_class_default_object=function() return strings end} end
    if s:find('GameplayAbilitySpec') then return {find_property=function(_,k) return k=='ActiveCount' end} end
    if s:find('GA_Human_Pick') then return ability end
    return {}
end}}
StructObject={new=function() return {} end}
local cl={find_function=function() return {} end}
function live(obj) return obj~=nil end
local asc={get_class=function() return cl end,HasGameplayTag=function(self,t) return self.tag==t.TagName end,
    GetCurrentMontage=function(self) return self.montage end,FindAbilitySpecFromClass=function(self,cls,out)
        assert(cls==ability);out.result={ActiveCount=self.count or 0};return true
    end}
local cache={}
for _,v in ipairs({{'Action.Pick.ToInventory','pickup'},{'Action.Pick.ToCarry','pickup'},
                  {'Action.Pick.ToEquip','pickup'},{'Action.Open.Container','chest'},{'Action.Crafting.Cook','cooking'}}) do
    asc.tag=v[1];assert(Core.sample_hand_action(cache,asc)==v[2])
end
for _,v in ipairs({'Action.Crafting','Action.EffectStation.Rostisserie','Action.Crafting.Cook.Pan','Action.Crafting.Alchemy'}) do
    asc.tag=v;local _,tools,occupied=Core.sample_hand_action(cache,asc)
    assert(occupied and (v~='Action.Crafting' or tools==nil))
end
asc.tag=nil;assert(Core.sample_hand_action(cache,asc)==nil)
asc.count=1;assert(Core.sample_hand_action(cache,asc)=='pickup');asc.count=0
asc.montage={get_full_name=function() return '/Man/Living/Cook/Man_Digger_Cook_Pan_Montage' end}
assert(Core.sample_hand_action(cache,asc)=='cooking')
asc.montage=nil;assert(Core.sample_hand_action(cache,asc)==nil)
assert(Core.montage_hand_action('pt_nh_interact_openlockedchest_montage')=='chest')
assert(Core.montage_hand_action('nh_interact_openlockedchestwater_montage')=='chest')
assert(Core.montage_hand_action('man_idle_scratchchest_montage')==nil)
""")
# Execute the actual left/right IK entry points. Neither hand nor sleeve is visible
# while Gothic owns them, and diagnostic/stale physics frames are discarded.
vm.execute(src[src.index('function Core.native_pick_visual('):src.index('local right_arm_preview=')])
start = src.index('local function update_right_arm_preview(')
vm.execute(src[start:src.index('\nlocal ', start+1)] + '\nright_update=update_right_arm_preview')
start = src.index('local function update_arm_preview(')
vm.execute(src[start:src.index('\nlocal ',start+1)]+'\nleft_update=update_arm_preview')
vm.execute("""
local function part() return {bVisible=true,SetVisibility=function(self,v) self.bVisible=v end} end
rig={clone=part(),right_driver={obj=part()}}
arm_preview={model=part(),contact_pose={}};right_arm_preview={model=part(),contact_pose={}}
stable_body={ready=true};state={ticks=5};cfg={}
for _,kind in ipairs({'pickup','chest','cooking'}) do
    state.native_hands=kind;left_update({});right_update({})
    assert(not rig.clone.bVisible and not rig.right_driver.obj.bVisible and not arm_preview.contact_pose)
    assert(not arm_preview.model.bVisible and not right_arm_preview.model.bVisible)
end
state.native_hands=nil;state.arm_preview_retry=20;state.right_arm_preview_retry=20
left_update({});right_update({})
assert(rig.clone.bVisible and rig.right_driver.obj.bVisible and arm_preview.model.bVisible and right_arm_preview.model.bVisible)
""")
print('Both native arms, GAS pickup/chest/cook and montage fallback, controller restoration OK')
vm.execute('pickup={l={},r={}};wheel={open=false};dialogue_input={active=false};cfg.enabled=true')
for name in ['update_palm_box','step']:
    start=src.index('function pickup.'+name+'(')
    end=src.index('\nend\n',start+1)+4
    vm.execute(src[start:end])
vm.execute("""
local writes=0
local h=pickup.l
h.palm_box={SetCollisionEnabled=function(self,mode) assert(mode==0);writes=writes+1 end};h.box_active=true
state.native_hands='chest';state.grip_l=true
pickup.update_palm_box('l',{},{});pickup.update_palm_box('l',{},{})
assert(not h.box_active and writes==1)
pickup.step({},'l',{},{});assert(h.down and not h.actor)
""")
