from pathlib import Path

from lupa import LuaRuntime


base = Path(__file__).resolve().parents[1]
source = (base / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
native = (base / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("uevr={params={vr={}}};json={dump_file=function() end}")
lua.globals().menu_pointer = lua.execute((base / 'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute("""
cb={on_xinput_get_state=function(f) poll=f end}
cfg={enabled=true,vr_walk=true,smooth_turn=true}
state={hmd_active=true,crossbow_input={},ticks=4}
dialogue_input={};wheel={};walk_input={};smooth_turn={};pickup={l={},r={},bow={}}
attack_trial={};trial_packet=function() end
function press(b,lt,rt,stick)
    local g={wButtons=b or 0,bLeftTrigger=lt or 0,bRightTrigger=rt or 0,
        sThumbLX=0,sThumbLY=0,sThumbRX=0,sThumbRY=stick or 0}
    poll(nil,0,{Gamepad=g,dwPacketNumber=11})
    return g
end
""")
a = source.index('if cb.on_xinput_get_state then')
lua.execute(source[a:source.index('local function sample_game_keys(', a)])
a = source.index('function pickup.vertical_tick(')
lua.execute(source[a:source.index('function pickup.magic_item(', a)])
lua.execute("""
local commands={};pawn={}
live=function(o) return type(o)=='table' end
pickup.runtime_pawn=pawn;pickup.runtime={QueueVRWeaponCommand=function(_,n) commands[#commands+1]=n end}
local function drain() pickup.vertical_tick(pawn); return commands[#commands] end
local function idle() press();drain() end
idle()
assert(press(32768).wButtons==16 and not state.weapon_toggle)
menu_pointer.blocking=true;menu_pointer.menu_kind='pause';menu_pointer.widget_menu=true
assert(press(32768).wButtons==0)
idle();menu_pointer.widget_menu=false;menu_pointer.blocking=false;menu_pointer.menu_kind=nil
assert(press(0,255).bLeftTrigger==0)
for _,value in ipairs({0,32,64,96,128,160,192,224,255}) do
    assert(press(0,0,value).bRightTrigger==0 and state.finger_trigger_r==value/255)
    drain();assert(#commands==0)
end
state.melee_drawn=true
assert(press(0,0,255).bRightTrigger==0 and not state.weapon_toggle)
idle();assert(press(0,0,255).bRightTrigger==0);drain();assert(#commands==0)
idle();assert(press(128).wButtons==0 and drain()==3)
state.melee_drawn=false;state.magic_holding=true;state.magic_ready=true;state.magic_fire_key='Gamepad_RightTrigger'
idle();assert(press(0,0,225).bRightTrigger==225 and not state.weapon_toggle)
idle();assert(press(32768,0,225).bRightTrigger==0);drain();assert(#commands==1)
state.magic_holding=false;state.bow_active=true;idle()
press(0,0,255);assert(state.bow_trigger and not state.weapon_toggle)
idle();press(32768,0,255);drain();assert(not state.bow_trigger and #commands==1)
state.bow_active=false;state.crossbow_active=true;pickup.crossbow_load={phase='loaded'}
idle();press(0,0,255);assert(state.crossbow_input.fire and not state.weapon_toggle)
state.crossbow_input.fire=nil;idle();press(32768,0,255);drain();assert(not state.crossbow_input.fire and #commands==1)
state.crossbow_active=false;pickup.crossbow_load=nil;idle()
pickup.r.menu_def={};pickup.r.menu_edible=true
assert(press(0,0,255).bRightTrigger==0 and state.use_held and not state.weapon_toggle)
pickup.r={};state.use_held=nil;idle()

dialogue_input.active=true
local g=press(4096+16384+512,255,255,27000)
assert(g.wButtons==4097 and g.bLeftTrigger==0 and g.bRightTrigger==0)
assert(state.wheel_toggle and state.grip_r and state.understood_pending and not state.weapon_toggle)
state.wheel_toggle=false;state.understood_pending=nil
press(4096+16384+512,255,255,27000)
assert(not state.wheel_toggle and not state.understood_pending)
dialogue_input.active=false
assert(press(16384+512,255,255).wButtons==0 and not state.weapon_toggle and not state.grip_r and not state.wheel_toggle)
idle();state.furniture_pawn=pawn;state.ui_blocked=true;state.interacting=true
state.seated=true;pickup.r.menu_edible=true;pickup.r.menu_def={}
assert(press(4096).wButtons==4096 and not state.use_held and not state.trace_interact)
idle();assert(press(0,0,230).bRightTrigger==0 and state.use_held and not state.weapon_toggle)
state.use_held=nil;press(0,0,230);assert(not state.use_held)
idle();pickup.r={}
assert(press(32768).wButtons==32768 and press(32768).wButtons==32768) -- stock wait, including hold duration
menu_pointer.widget_menu=true;menu_pointer.menu_kind='sleep';menu_pointer.blocking=true
assert(press(32768).wButtons==0) -- finish this physical press before accepting input on the clock
idle();menu_pointer.widget_menu=false;menu_pointer.menu_kind=nil;menu_pointer.blocking=false
wheel.open=true;assert(press(32768).wButtons==0)
wheel.open=false;assert(press(32768).wButtons==0);idle()
g=press(16384+256,0,255,31000)
assert(g.wButtons==0 and state.grip_l and state.wheel_toggle and not state.vertical_action and not state.weapon_toggle)
idle()
menu_pointer.widget_kind='sleep';menu_pointer.widget_menu=true;menu_pointer.blocking=true
menu_pointer.menu_kind='sleep'
g=press(16384);assert(g.wButtons==8192 and not state.wheel_toggle) -- B remains stock Back on a real screen
-- A freshly displayed save page takes precedence even before the next ASC sample.
menu_pointer.active=true;menu_pointer.close_grace=0;menu_pointer.widget_mounted=true
menu_pointer.menu_kind='saves';menu_pointer.widget_kind='saves'
dialogue_input.active=true;idle()
g=press(4096,229,0,28000)
assert(g.wButtons==4097 and menu_pointer.trigger==0 and g.bLeftTrigger==0 and not state.understood_pending)
g=press(4096,0,209,-28000)
assert(g.wButtons==4098 and menu_pointer.trigger==0 and g.bRightTrigger==0)
menu_pointer.menu_kind='modal';menu_pointer.save_stack=true
assert(press(4096).wButtons==0) -- confirm is still held while the new page opens
idle();assert(press(8192).wButtons==8192)
menu_pointer.menu_kind='pause';assert(press(8192).wButtons==0) -- one X goes back one level
idle();assert(press(8192).wButtons==8192)
menu_pointer.menu_kind=nil;menu_pointer.blocking=false;menu_pointer.active=false;dialogue_input.active=false
assert(press(8192).wButtons==0 and not menu_pointer.requested) -- same X cannot reopen inventory
idle();menu_pointer.active=true;menu_pointer.blocking=true
menu_pointer.menu_kind='inventory';menu_pointer.widget_kind='inventory';menu_pointer.over_panel=true
idle();g=press(0,220,201)
assert(menu_pointer.trigger==201 and menu_pointer.slot_held and g.bLeftTrigger==0)
""")

# Enter a chest/corpse with the physical Quest A already pressed. Gothic uses
# the same key for Take. The loot screen has only controller navigation.
lua.execute("""
state={hmd_active=true,crossbow_input={},ticks=4,world_pickup_needs_hand=false}
menu_pointer.save_buttons=nil;menu_pointer.save_lt=nil;menu_pointer.save_rt=nil
menu_pointer.blocking=false;menu_pointer.active=false;menu_pointer.menu_kind=nil
menu_pointer.widget_kind=nil;menu_pointer.widget_menu=false;menu_pointer.nav_pointer=nil
state.world_pickup_needs_hand=true
press(0);assert(press(4096).wButtons==0 and not state.trace_interact)
state.world_pickup_needs_hand=false
state.world_use_focus={} -- current corpse, checked again by the game tick
assert(press(4096).wButtons==0 and not state.trace_interact) -- moved focus while A stayed down
press(0);assert(press(4096).wButtons==0 and state.world_use_pending==state.world_use_focus)
state.world_use_pending=nil
menu_pointer.blocking=true;menu_pointer.active=false
menu_pointer.menu_kind='loot';menu_pointer.widget_kind='loot';menu_pointer.widget_menu=true
assert(press(4096).wButtons==0 and not menu_pointer.nav_pointer)
assert(press(4096).wButtons==0 and not state.trace_interact)
press(0);assert(press(0,0,204).bRightTrigger==0 and menu_pointer.trigger==0)
assert(press(4096).wButtons==4096) -- distinct press takes one item
menu_pointer.loot_quantity=true
assert(press(4096).wButtons==0) -- opening a stack does not immediately accept it
press(0);assert(press(4096).wButtons==4096)
menu_pointer.menu_kind=nil;menu_pointer.widget_kind=nil;menu_pointer.widget_menu=false
menu_pointer.blocking=false;menu_pointer.active=false
assert(press(4096).wButtons==0 and not state.trace_interact)
press(0);assert(press(4096).wButtons==0 and state.world_use_pending==state.world_use_focus);press(0)
menu_pointer.blocking=true;menu_pointer.active=false;menu_pointer.loot_quantity=false;menu_pointer.menu_kind='loot';menu_pointer.widget_menu=true
assert(press(4096).wButtons==4096) -- panel appeared while A was up
press(0);local leaving=press(16384,220,210)
assert(leaving.wButtons==8192 and leaving.bLeftTrigger==0 and leaving.bRightTrigger==0)
menu_pointer.blocking=false;menu_pointer.menu_kind=nil;menu_pointer.widget_menu=false;menu_pointer.close_grace=0
local carried=press(0,220,210);assert(carried.bRightTrigger==0 and not state.weapon_toggle)
""")

# A social grip reaches the actual wheel selection and item-hand code. No NPC,
# purse, climb, or effect API is present in this harness.
start = source.index('function pickup.step(')
lua.execute(source[start:source.index('-- Identify the input', start)])
start = source.index('function pickup.menu_step(')
lua.execute(source[start:source.index('pickup.settling={}', start)])
lua.execute(source[source.index('function wheel.target('):source.index('function wheel.report_open(')])
lua.execute("""
state={grip_r=true,ticks=2,grip_dt=.02};dialogue_input.active=true;menu_pointer={};cfg.enabled=true
local mesh={};local definition={};local nodes={{x=1,y=2,z=3}}
local hid=true;local visual={SetActorHiddenInGame=function(_,on) hid=on end}
local attached=0;local cleared=0;local attach_weapon=false
rig={};stable_body={tracker={}};wheel={target=wheel.target,tracker=stable_body.tracker,points=nodes,open=true,
    ids={'ItFo_Apple'},classes={definition},hand_point=function() return nodes[1] end,
    is_weapon=function() return attach_weapon end,close=function() wheel.open=false end}
pickup.attach_menu_visual=function(_,h) h.menu_visual=visual;attached=attached+1 end
pickup.consumable_data=function() return {items={ItFo_Apple=true}} end
pickup.at_shoulder=function() return true end
pickup.clear_menu=function(h) cleared=cleared+1;h.menu_visual=nil;h.menu_def=nil end
pickup.track_throw=function()end
local p={GetInventory=function()return {} end};local driver={wrist='w'}
pickup.step(p,'r',driver,mesh)
assert(attached==1 and pickup.r.menu_def==definition and not wheel.open)
pickup.step(p,'r',driver,mesh);assert(not hid and cleared==0 and not state.vertical_action)
state.grip_r=false;pickup.step(p,'r',driver,mesh)
assert(cleared==1 and not pickup.r.menu_visual)
wheel.open=true;attach_weapon=true;state.grip_r=true;pickup.step(p,'r',driver,mesh)
assert(wheel.open and attached==1)
wheel.open=false;state.grip_r=false;pickup.step(p,'r',driver,mesh)
local world={};local level={get_outer=function()return world end}
p.get_outer=function() return level end
local v={x=2,y=0,z=1}
mesh.GetSocketLocation=function()return v end
diagnostic_vec=function(k)return k end;engine_vec=function(x,y,z)return {x=x,y=y,z=z} end
local class={find_function=function()return false end,get_class_default_object=function(self)return self end,
    Conv_StringToName=function()return 'None' end}
uevr.api={find_uobject=function()return class end};StructObject={new=function()return {} end}
bone_named=function()return 'index' end
local root={Mobility=2,get_class=function()return class end}
local item={RootComponent=root,get_outer=p.get_outer,is_a=function()return true end,
    K2_GetActorLocation=function()return v end,get_full_name=function()return 'ItemVisualWorld ItFo_Apple' end,
    K2_SetActorLocation=function(self)self.moved=true end}
local worn={RootComponent={Mobility=2,AttachParent={}},get_outer=p.get_outer,is_a=item.is_a}
pickup.near_items=function()return {worn,item} end
pickup.can_stow=function()return false end
rig.actors={};rig.anchors={}
state.grip_r=true;pickup.step(p,'r',driver,mesh)
assert(pickup.r.actor==item and item.moved)
local dropped=false
pickup.release=function(h,drop)dropped=drop;h.actor=nil end
state.grip_r=false;pickup.step(p,'r',driver,mesh);assert(dropped and not pickup.r.actor)
""")

start = native.index('void UpdateWeaponToggle()')
commands = native[start:native.index('UPROPERTY() AActor FocusNameTarget', start)]
assert 'Hero.IsInConversation()' in commands and 'Hero.IsDefeated()' in commands
assert 'if (Command == 4) Command = Drawn ? 3 : 1;' in commands
assert commands.index('if (IsValid(WeaponUnequip))') < commands.index('Inventory.EquipItem(')
assert 'Current == WeaponUnequip && GetGameTimeSinceCreation() < WeaponWaitUntil' in commands
assert 'Clip.GetName().ToString().Contains("_Unequip")' in commands
assert 'Gameplay::IsGamePaused()' in commands and 'WeaponUnequip = nullptr' in commands
assert 'EInventoryTypes::RangedSlot : EInventoryTypes::MeleeSlot' in commands
assert 'Inventory.EquipItem(Kind, Item.m_Id)' in commands and 'if (Drawn) ASC.TryActivateAbilityByClass' in commands
assert source.index('update_dialogue_input(pawn,dt)\n        if state.understood_pending') < source.index('pickup.say_understood(pawn)',source.index('update_dialogue_input(pawn,dt)\n        if state.understood_pending'))
print('PASS: physical Quest buttons through native-command queue, stock pause and menu Back, ranged fire and social item grip')

# Simulate moving a held inventory item from the lap to the tracked mouth.
start=source.index('function pickup.menu_step(')
lua.execute(source[start:source.index('pickup.settling={}',start)])
lua.execute("""
menu_pointer.widget_menu=false;menu_pointer.menu_kind=nil;menu_pointer.close_grace=0
menu_pointer.blocking=false;menu_pointer.overlay=false;menu_pointer.trading=false;menu_pointer.requested=false
state={seated=true,furniture_pawn={},grip_l=true}
dialogue_input.active=false
local hand={menu_def={},menu_edible=true,menu_id='ItMi_Joint_01',menu_visual={}}
local x=60
stable_body={tracker={K2_GetComponentLocation=function()return {x=0,y=0,z=9}end}}
diagnostic_vec=function(v)return v end
local obj={GetSocketLocation=function()return {x=x,y=0,z=0}end}
local actor={GetInventory=function()return {}end}
local count=0
pickup.begin_consumption=function(p,h,mouth)assert(p==actor and h==hand and mouth);count=count+1 end
local function step()pickup.menu_step(actor,hand,'l',{wrist='hand_l'},obj,true,false)end
step();x=2;step();step()
assert(count==1)
""")
