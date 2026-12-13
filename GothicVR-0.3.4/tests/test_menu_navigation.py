from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
pointer_source = (root / 'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8')
game_source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().M = lua.execute(pointer_source)
lua.globals().Core = lua.execute(game_source)
lua.execute("""
function packet(x,y,buttons)
    return {sThumbLX=-30000,sThumbLY=12000,sThumbRX=x,sThumbRY=y,wButtons=buttons or 4096,bRightTrigger=0,bLeftTrigger=0}
end
for _,kind in ipairs({'sleep','pause','lockpick','modal','crafting'}) do
    for _,input in ipairs({{0,30000,1},{0,-30000,2},{-30000,0,4},{30000,0,8}}) do
        local g=packet(input[1],input[2]);M.route_sticks(g,kind)
        assert(g.wButtons==4096+input[3] and g.sThumbLX==0 and g.sThumbLY==0 and g.sThumbRX==0 and g.sThumbRY==0)
        g=packet(input[1],input[2],input[3]);M.route_sticks(g,kind);assert(g.wButtons==input[3])
    end
end
local g=packet(0,-32768);M.route_sticks(g,'inventory')
assert(g.sThumbLY==0 and g.sThumbRX==0 and g.sThumbRY==0)
g=packet(26000,100,16384+8192+512+256);g.bRightTrigger=220;g.bLeftTrigger=220
M.route_sticks(g,'crafting')
assert(g.wButtons==8192+8 and g.sThumbRX==0 and g.sThumbLY==0 and g.sThumbRY==0)
assert(g.bRightTrigger==0 and g.bLeftTrigger==0)
M.menu_kind='crafting';M.click_input(g);assert(not M.pointer_wanted(.5,.5) and M.trigger==0);M.menu_kind=nil
g=packet(26500,26800);M.route_sticks(g,'lockpick');assert(g.wButtons==4104) -- jitter around a diagonal
M.trigger=0;assert(not M.pointer_wanted(.5,.5))
g=packet(0,0);M.route_sticks(g,'lockpick');assert(not M.pointer_wanted(.508,.5))
assert(not M.pointer_wanted(.55,.5))
g=packet(0,-30000);M.route_sticks(g,'sleep')
M.menu_kind='sleep';M.trigger=150;assert(not M.pointer_wanted(.55,.5))
g=packet(0,-30000);M.route_sticks(g,nil)
assert(g.sThumbRX==0 and g.sThumbRY==0 and g.sThumbLX==0)
g=packet(0,4000);g.sThumbLX=1000;g.sThumbLY=0;M.route_sticks(g,nil)
g=packet(-27000,28000);M.route_sticks(g,nil);assert(g.sThumbRX==-27000 and g.sThumbRY==28000 and g.sThumbLX==-30000)
""")

# Drive the actual XInput callback through menu open, B cancel, held stick and
# dialogue handoff. This catches interception *after* jump/sneak was queued.
lua.execute("""
uevr={params={vr={}}};json={dump_file=function()end}
""")
lua.globals().menu_pointer = lua.execute(pointer_source)
lua.execute("""
local M=menu_pointer
local diagnostics={}
json.dump_file=function(_,row)diagnostics[#diagnostics+1]=row end
local pc={}
local hits={}
local page={GetOwningPlayer=function()return pc end,IsInViewport=function()return true end,
    IsVisible=function()return true end,get_class=function()return {find_function=function()return true end}end}
local handlers={{'MoveUp','MoveUp',3},{'MoveDown','MoveDown',4},{'MoveLeft','XAxis_1',1},{'MoveRight','MoveRight',2}}
for _,a in ipairs(handlers) do
    page['Button_'..a[1]]={IsVisible=function()return true end,GetIsEnabled=function()return true end}
    page['BndEvt__W_LockPickUI_Button_'..a[2]..'_K2Node_ComponentBoundEvent_'..a[3]..'_ClickedEventBP__DelegateSignature']=
        function(self)assert(self==page);hits[#hits+1]=a[1] end
end
M.menu_kind='lockpick';M.widget_mounted=true;M.widget=page
local function tick()M.lockpick_tick(pc,os.clock(),true)end
local function poll(x,y,buttons)
    local g=packet(x,y,buttons or 0);M.route_sticks(g,'lockpick');assert(g.wButtons==(buttons or 0))
end
tick();poll(30000,0);tick();assert(#hits==0)
for i,xy in ipairs({{0,30000},{0,-30000},{-30000,0},{30000,0}}) do
    poll(0,0);poll(xy[1],xy[2]);poll(xy[1],xy[2]);tick();tick()
    assert(#hits==i and hits[i]==handlers[i][1] and diagnostics[#diagnostics].result=='handler_returned')
end
poll(0,0);poll(0,30000,1);tick();assert(#hits==4)
poll(0,0);poll(0,30000);M.lockpick_tick(pc,os.clock()+.3,true);assert(#hits==4)
poll(0,0);poll(0,30000);page['Is Fading Out']=true;tick();assert(#hits==4)
page['Is Fading Out']=false;poll(0,0);poll(0,30000);M.lockpick_tick(pc,os.clock(),false);tick();assert(#hits==4)
M.lockpick_input=nil;M.menu_kind=nil;M.widget=nil;M.widget_mounted=false
""")
lua.execute("""
cb={on_xinput_get_state=function(fn)poll=fn end}
cfg={enabled=true,smooth_turn=true,vr_walk=true};state={hmd_active=true};dialogue_input={}
wheel={};walk_input={active=true};smooth_turn={};pickup={l={},r={}};attack_trial={}
trial_packet=function()end
function tick(g) poll(nil,0,{dwPacketNumber=1,Gamepad=g});return g end
""")
a = game_source.index('if cb.on_xinput_get_state then')
b = game_source.index('local function sample_game_keys(', a)
lua.execute(game_source[a:b])
lua.execute("""
menu_pointer.blocking=true;menu_pointer.active=true;menu_pointer.menu_kind='lockpick';menu_pointer.widget_menu=true
local g=tick(packet(0,30000));assert(g.wButtons==4097 and state.vertical_action==nil and walk_input.x==0 and smooth_turn.axis==0)
g=tick(packet(-28000,0,16384));assert(g.wButtons==8192 and not state.wheel_toggle)
menu_pointer.blocking=false;menu_pointer.active=false;state.ui_blocked=false;menu_pointer.close_grace=0
g=tick(packet(0,30000,0));assert(state.vertical_action==nil and walk_input.x==0 and smooth_turn.axis==0)
g=packet(0,0,0);g.sThumbLX=0;g.sThumbLY=0;tick(g)
g=tick(packet(0,29000,0));assert(state.vertical_action==1 and walk_input.x==-30000)
state.vertical_action=nil;state.ui_blocked=true;g=tick(packet(0,-30000));assert(g.sThumbRY==0 and state.vertical_action==nil)
state.ui_blocked=false;dialogue_input.active=true;g=tick(packet(0,-30000));assert(g.wButtons==2) -- A started in the world
tick(packet(0,0,0));g=tick(packet(0,-30000));assert(g.wButtons==4098) -- fresh dialogue selection
dialogue_input.active=false;g=tick(packet(0,-30000));assert(state.vertical_action==nil)
menu_pointer.requested=false;menu_pointer.menu_kind=nil;menu_pointer.blocking=false;menu_pointer.widget_menu=false
g=tick(packet(0,0,8192));assert(g.wButtons==32 and menu_pointer.requested)
menu_pointer.widget_menu=true;menu_pointer.widget_kind='inventory'
g=tick(packet(0,0,8192));assert(g.wButtons==0 and menu_pointer.requested)
tick(packet(0,0,0))
g=tick(packet(0,0,8192));assert(g.wButtons==8192 and not menu_pointer.requested)
menu_pointer.menu_kind=nil;menu_pointer.widget_menu=false
g=tick(packet(0,0,8192));assert(g.wButtons==0 and not menu_pointer.requested) -- held close cannot reopen or reach gameplay
tick(packet(0,0,0));menu_pointer.close_grace=0
menu_pointer.widget_menu=false;menu_pointer.blocking=true;menu_pointer.menu_kind='inventory'
g=tick(packet(30000,0));assert(g.sThumbLX==0 and g.sThumbRX==0 and walk_input.x==0)
""")
lua.execute("""
local top={IsVisible=function() return true end,IsInViewport=function() return true end}
local switch={IsVisible=function() return true end,IsInViewport=function() return false end,
    GetParent=function()return top end}
local function page(name,parent)
    return {get_full_name=function()return name..' /Game/UI/Tree' end,IsVisible=function()return true end,
        IsInViewport=function()return not parent end,GetParent=function()return parent end}
end
local journal=page('W_Quests_Main_C',switch)
local inv=page('W_Inventory_Main_C',switch)
local shell=page('W_SleepUI_Base_C')
local current=journal
switch.GetActiveWidget=function()return current end
local widgets={shell,inv,journal}
uevr.api={find_uobject=function()return {get_objects_matching=function()return widgets end}end}
local pc={};assert(menu_pointer.scan(pc) and menu_pointer.widget_kind=='journal')
current=inv;assert(menu_pointer.scan(pc) and menu_pointer.widget_kind=='inventory')
current=nil;assert(not menu_pointer.scan(pc)) -- clock shortcut shell and inactive pages aren't modal
widgets[4]=page('W_LockPickUI_C');menu_pointer.candidates=nil
assert(menu_pointer.scan(pc) and menu_pointer.widget_kind=='lockpick')

local other={};local screen=page('W_MainMenu_C');screen.GetOwningPlayer=function()return other end
local hidden_inventory=page('W_Inventory_Main_C');hidden_inventory.GetOwningPlayer=function()return pc end
widgets={screen,hidden_inventory};menu_pointer.candidates=nil
uevr.api.find_uobject=function(_,path)
    assert(not path:find('/Script/UMG.UserWidget',1,true))
    if path:find('W_MainMenu.W_MainMenu_C',1,true) then
        return {get_objects_matching=function()return {screen} end}
    end
end
assert(not menu_pointer.scan(pc,true)) -- neighbouring controller plus out-of-scope screen
screen.GetOwningPlayer=function()return pc end
local found=false
for i=1,7 do found=menu_pointer.scan(pc,true) or found end
assert(found and menu_pointer.widget_kind=='main')
local panel=nil;local wrote=0
uevr.params.functions={is_drawing_ui=function()return false end}
uevr.params.vr.is_runtime_ready=function()return true end
uevr.params.vr.is_hmd_active=function()return true end
menu_pointer.placement={close=function()panel=nil end,panel=function(k)panel=k;wrote=wrote+1 end}
menu_pointer.enabled=false;menu_pointer.close_grace=0
menu_pointer.update(.04,true,false,true,pc)
assert(not menu_pointer.active and menu_pointer.blocking and panel=='main')
screen.IsVisible=function()return false end;menu_pointer.requested=true;menu_pointer.context_menu=true
menu_pointer.scan_time=1;menu_pointer.update(.04,true,false,true,pc)
assert(not menu_pointer.active and not menu_pointer.blocking and not panel and wrote==1)
""")
lua.execute("""
local m=menu_pointer
local pc={};local bench={IsInViewport=function()return true end,IsVisible=function()return true end,
    get_full_name=function()return 'W_Crafting_Main_C /Game/UI/Craft' end,GetOwningPlayer=function()return pc end}
uevr.api.get_player_controller=function()return pc end
uevr.api.find_uobject=function()return {get_objects_matching=function()return {bench} end} end
local placed
m.placement={close=function()placed=nil end,panel=function(kind)placed=kind end}
m.enabled=true;m.trigger=200;m.active=false;m.menu_kind=nil;m.blocking=false;m.context_menu=false;m.requested=false
local g=packet(0,0,4096);m.input(g,true,false) -- opening the bench while A is held
g=packet(0,0,4096);m.input(g,true,false,true);assert(g.wButtons==0 and not m.requested and not m.menu_kind)
g=packet(0,0,8192+4096);m.input(g,true,false,true);assert(g.wButtons==8192 and not m.requested)
g=packet(0,0,4096);m.input(g,true,false,true);assert(g.wButtons==0)
m.update(.05,true,false)
assert(placed=='crafting' and m.blocking and not m.active and m.widget==bench)
g=packet(0,0,4096);m.input(g,true,false);assert(g.wButtons==0 and not m.pointer_wanted(.6,.4))
g=packet(0,0,0);m.input(g,true,false)
for i=1,12 do
    g=packet(0,0,4096);m.input(g,true,false);m.route_sticks(g,'crafting');assert(g.wButtons==4096)
end
g=packet(0,0,16384);assert(m.back(g) and g.wButtons==16384 and m.close_grace==0)
g=packet(0,0,8192+4096);m.input(g,true,false);m.route_sticks(g,'crafting')
assert(g.wButtons==8192 and not m.requested) -- X closes, A cannot start another recipe on the way out
bench.IsVisible=function()return false end;m.scan_time=1;m.update(.05,true,false)
assert(not m.blocking and not m.active and not placed)
for i=1,8 do
    g=packet(0,0,8192+4096);m.input(g,true,false);assert(g.wButtons==0 and not m.requested)
end
g=packet(0,0,0);m.input(g,true,false);g=packet(0,0,8192);m.input(g,true,false);assert(g.wButtons==32 and m.requested)
""")
print('PASS: four-way stock lockpick, sleep, menus, grids, pointer takeover, stick release and dialogue handoff')
