from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.execute('''
clock=0;os={clock=function()return clock end};packets={}
json={load_file=function()return {}end,dump_file=function(name,p)packets[name]=p end}
UEVR_Vector3f={new=function()return {x=0,y=0,z=0}end}
UEVR_Quaternionf={new=function()return {x=0,y=0,z=0,w=1}end}
pc={SetMouseLocation=function(_,x,y)mouse_x=x;mouse_y=y end}
vr={get_mod_value=function()return nil end,set_mod_value=function()end,is_runtime_ready=function()return true end,
is_hmd_active=function()return true end,get_pose=function(_,p,q)p.z=-.1;q.w=1 end,get_standing_origin=function()end,
get_rotation_offset=function()end,get_right_controller_index=function()return 2 end,
get_hmd_index=function()return 0 end,get_ui_width=function()return 1920 end,get_ui_height=function()return 1080 end}
uevr={params={vr=vr,functions={is_drawing_ui=function()return false end}},api={get_player_controller=function()return pc end,find_uobject=function()return nil end}}
''')
l.globals().M=l.execute(s)
l.globals().CloseMenu=l.execute(s)
l.execute('''
local m=CloseMenu
local attached,closes=true,0
local function widget(class)
    return {get_full_name=function()return class..' /Engine/Transient.Widget' end,
        IsVisible=function()return attached end,IsInViewport=function()return attached end,
        GetOwningPlayer=function()return pc end,GetParent=function()return nil end}
end
local page=widget('W_Inventory_Main_C')
local root=widget('W_ManagementUI_Main_C')
root.WidgetSwitcher_Content={GetActiveWidget=function()return page end}
function root:CloseWidget()closes=closes+1 end
local find=uevr.api.find_uobject
uevr.api.find_uobject=function(_,path)
    if path=='Class /Script/UMG.UserWidget' then return {get_objects_matching=function()return {page,root} end} end
end
m.scan_pc=pc;m.mode='game';m.runtime=true;m.hmd=true
m.widget_menu=m.scan(pc);m.menu_kind=m.widget_kind
assert(m.widget==page and m.management_owner==root)
local g={wButtons=8192};m.input(g,true,false)
assert(g.wButtons==0 and m.management_close and m.close_grace==0 and not m.requested)
m.close_management_tick(pc,0);m.close_management_tick(pc,.55);assert(closes==1)
-- The original 0.5 s timer elapsed here, while the stock page still owned input.
m.input({wButtons=0},true,false);m.menu_kind=nil;g.wButtons=8192;m.input(g,true,false)
assert(g.wButtons==0 and not m.requested)
m.close_management_tick(pc,.62);assert(closes==1)
attached=false;m.widget_menu=m.scan(pc);m.close_management_tick(pc,.7)
assert(not m.management_close and packets['gothic_vr_inventory_close.json'].result=='page_left')
-- A held X cannot reopen after the native removal.
g.wButtons=8192;m.input(g,true,false);assert(g.wButtons==0 and not m.requested)
m.input({wButtons=0},true,false);g.wButtons=8192;m.input(g,true,false);assert(g.wButtons==32 and m.requested)
attached=true;m.widget_menu=m.scan(pc);m.menu_kind=m.widget_kind
m.input({wButtons=0},true,false);local back={wButtons=16384};m.back(back)
assert(back.wButtons==0 and m.management_close and m.close_grace==0)
m.close_management_tick(pc,.8);assert(closes==2)
-- An inventory amount selector can take ownership on the frame of the press.
local popup={IsVisible=function()return true end}
page.Stack_GeneralPopup={GetActiveWidget=function()return popup end}
m.widget_menu=m.scan(pc);m.close_management_tick(pc,.9);assert(not m.management_owner and not m.management_close)
m.back({wButtons=0});g.wButtons=8192;m.input(g,true,false)
assert(g.wButtons==8192 and not m.management_close and closes==2)
uevr.api.find_uobject=find
''')
l.execute('''
M.close_grace=.6;M.input({wButtons=8192},true,false);assert(M.close_grace==0 and M.requested)
for i=1,8 do clock=clock+.02;M.update(0,true,false) end
local p=packets['gothic_vr_mouse.json'];assert(p.active and p.u==.5 and p.v==.5)
assert(mouse_x==960 and mouse_y==540)
M.trigger=0;clock=clock+.04;M.update(0,true,false)
M.trigger=200;clock=clock+.04;M.update(0,true,false);assert(packets['gothic_vr_mouse.json'].down)
M.trigger=0
M.widget_kind='inventory';M.widget_menu=true
M.slot_input({bLeftTrigger=200});assert(not M.slot_held)
M.slot_input({bLeftTrigger=0});M.slot_input({bLeftTrigger=200});assert(M.slot_held)
M.input_age=0;M.scan_time=0
clock=clock+.03;M.update(0,true,false)
assert(packets['gothic_vr_mouse.json'].assign)
M.slot_input({bLeftTrigger=160});assert(M.slot_held)
M.slot_input({bLeftTrigger=0});assert(not M.slot_held)
M.over_panel=false;M.slot_input({bLeftTrigger=0});M.slot_input({bLeftTrigger=200});assert(not M.slot_held)
M.menu_kind='trade';M.widget_kind='trade';M.slot_input({bLeftTrigger=0});M.slot_input({bLeftTrigger=200});assert(not M.slot_held)
M.menu_kind='inventory'
-- Once Gothic has mounted inventory, the X-open request has been consumed.
-- Keep an actual page throughout this scroll test, just like a long session.
local scan_inventory=M.scan
local opened_page={IsVisible=function()return true end}
M.scan=function()
    M.widget=opened_page;M.widget_kind='inventory';M.widget_mounted=true;return true
end
M.widget_kind='inventory';M.widget_menu=true;M.widget_mounted=true;M.widget=opened_page;M.over_panel=true
local function scroll(y,kind)
    local g={sThumbRX=0,sThumbRY=y,sThumbLX=0,sThumbLY=0,wButtons=0}
    M.route_sticks(g,kind);M.input_age=0;clock=clock+.04;M.update(0,true,false)
    return packets['gothic_vr_mouse.json'],g
end
local packet,g=scroll(-15000,'inventory')
assert(packet.active and packet.wheel_seq==1 and packet.wheel_delta==-1 and g.sThumbLY==0)
for i=1,25 do packet=scroll(-32000,'inventory') end
assert(packet.wheel_seq>=10 and packet.wheel_seq<=16 and packet.u==.5)
local serial=packet.wheel_seq;packet=scroll(0,'inventory');assert(packet.wheel_seq==serial)
packet=scroll(28000,'inventory');assert(packet.wheel_seq==serial+1 and packet.wheel_delta==1)
-- Paused tick continues, but unplugged/inactive controllers cannot autoscroll.
M.input_age=1
for i=1,12 do clock=clock+.04;M.update(0,true,false) end
assert(packets['gothic_vr_mouse.json'].wheel_seq==packet.wheel_seq)
M.over_panel=false;g={sThumbRX=0,sThumbRY=26000,sThumbLX=0,sThumbLY=0,wButtons=0}
M.route_sticks(g,'inventory');assert(g.sThumbLY==0 and M.scroll_y==0)
local w={IsVisible=function()return true end,IsInViewport=function()return true end,IsActivated=function()return false end}
assert(M.visible(w)) -- CommonUI activation flag alone cannot veto a shown viewport.
M.scan=scan_inventory;M.widget_menu=false;M.widget=nil;M.widget_mounted=false
M.requested=false;M.active=false;M.close_grace=.6
for i=1,40 do clock=clock+.02;M.update(0,true,false) end
assert(M.close_grace==0)
-- A stale request without an open deadline must never create a second
-- inventory after the stock page closes; the next real X can still open it.
M.requested=true;M.open_wait=nil;M.scan_pc=pc;M.mode='game';M.mouse_status_at=nil
clock=clock+.04;M.update(0,true,false);assert(not M.active and not M.blocking)
M.requested=false;M.input({wButtons=0},true,false);M.input({wButtons=8192},true,false)
os.time=function()return 1000 end
json.load_file=function(name)if name=='gothic_vr_mouse_bridge_status.json' then return {time=1000} end;return {} end
M.mouse_status_at=nil
mouse_x=nil;clock=clock+.04;M.update(0,true,false)
assert(packets['gothic_vr_mouse.json'].active and mouse_x==nil) -- desktop window differs from the VR render target
os.time=function()return 1010 end
clock=clock+1.1;M.update(0,true,false);assert(mouse_x==960)
local kind,root
local invalidations,prepasses=0,0
M.scan=function()
    M.widget=root;M.widget_kind=kind;M.widget_mounted=root~=nil
    return root~=nil
end
M.requested=false;M.close_grace=0
local function frame()
    M.scan_time=1;M.input_age=0;clock=clock+.04
    M.update(0,true,true) -- the previous gameplay sample still says conversation
    return packets['gothic_vr_mouse.json']
end
for i=1,8 do
    kind='inventory';root={InvalidateLayoutAndVolatility=function()invalidations=invalidations+1 end,
        ForceLayoutPrepass=function()prepasses=prepasses+1 end}
    frame();M.click_input({bRightTrigger=0,bLeftTrigger=0});frame()
    M.click_input({bRightTrigger=200,bLeftTrigger=0});assert(frame().down and prepasses==i)
    for _,page in ipairs({'pause','settings','saves','modal','saves','pause'}) do
        local focused=0
        kind=page;root={HasUserFocus=function()return false end,HasUserFocusedDescendants=function()return false end,
            GetDesiredFocusTarget=function()return {IsVisible=function()return true end,
                SetUserFocus=function(_,owner)assert(owner==pc);focused=focused+1 end}end}
        pc.bShowMouseCursor=true
        local off=frame();assert(M.blocking and not off.active and not M.active and not pc.bShowMouseCursor)
        M.click_input({bRightTrigger=225,bLeftTrigger=245})
        assert(not frame().down and not M.pointer_wanted(.47,.36) and M.trigger==0 and focused==1)
    end
    kind=nil;root=nil;frame();assert(not M.blocking and not M.active)
end
assert(invalidations==8 and prepasses==8)
-- Only the management window and its own tabs get a desktop click or a ray.
local function page(k)
    kind=k
    root={GetOwningPlayer=function()return pc end,HasUserFocus=function()return true end,
        HasUserFocusedDescendants=function()return true end}
    return frame()
end
for _,k in ipairs({'inventory','stats','glossary','journal','map','quickslot'}) do
    page(k);M.click_input({wButtons=0,bRightTrigger=0});frame()
    M.click_input({wButtons=0,bRightTrigger=200})
    assert(M.active and frame().down and M.pointer_wanted(.5,.5))
    M.click_input({wButtons=0,bRightTrigger=0});frame()
end
page('trade')
M.click_input({bRightTrigger=0});frame()
M.click_input({wButtons=0,bRightTrigger=200});assert(frame().down)
local tg={wButtons=0,bRightTrigger=0,sThumbRY=24000}
M.click_input(tg);M.route_sticks(tg,'trade');assert(tg.sThumbLY==24000 and not frame().active)
tg={wButtons=4096,bRightTrigger=0,sThumbRY=0};M.click_input(tg);M.route_sticks(tg,'trade')
assert(tg.wButtons==4096 and not frame().active)
tg={wButtons=0,bRightTrigger=0,sThumbRX=1300};M.click_input(tg);M.route_sticks(tg,'trade')
assert(not frame().active)
tg={wButtons=0,bRightTrigger=190,sThumbRY=0};M.click_input(tg);M.route_sticks(tg,'trade')
assert(tg.bRightTrigger==0 and frame().down)
M.click_input({bRightTrigger=0});assert(not frame().down)
for _,k in ipairs({'loot','sleep','lockpick','book','writing','armor','photo','crafting','death','main','saves','settings','modal','pause'}) do
    page('inventory');M.click_input({bRightTrigger=0});frame()
    M.click_input({bRightTrigger=255});assert(frame().down)
    local off=page(k)
    assert(M.blocking and not M.active and not off.active and not off.down and not pc.bShowMouseCursor)
    M.click_input({wButtons=4096,bRightTrigger=255,bLeftTrigger=255})
    assert(M.trigger==0 and not M.pointer_wanted(.5,.5) and not frame().active)
    page('map');M.click_input({bRightTrigger=255});assert(not frame().down)
    M.click_input({bRightTrigger=0});frame()
    M.click_input({bRightTrigger=255});assert(frame().down)
end
page('loot');local picker={IsVisible=function()return true end,IsInViewport=function()return true end,
    GetOwningPlayer=function()return pc end,HasUserFocus=function()return true end}
local function axis(x,buttons)
    local g={wButtons=buttons or 0,sThumbRX=x,sThumbRY=0,sThumbLX=0,sThumbLY=0,bLeftTrigger=180,bRightTrigger=200}
    M.click_input(g);M.route_sticks(g,M.menu_kind);return g
end
local g=axis(30000);assert(g.sThumbLX==30000 and g.sThumbRX==0 and g.wButtons==0)
root.W_QuantitySelector=picker;frame()
g=axis(-30000);assert(M.loot_quantity and g.sThumbLX==0 and g.wButtons==4 and g.bRightTrigger==0)
g=axis(30000,4096);assert(g.wButtons==4104 and g.bLeftTrigger==0)
root.W_QuantitySelector=nil;frame();assert(not M.loot_quantity and axis(0,4096).wButtons==0)
-- The Back timeout must survive a still-mounted chest, but not a verified close.
M.back({wButtons=0});g={wButtons=16384};assert(M.back(g) and M.close_grace>0)
frame();assert(M.close_grace>0 and M.widget_menu)
kind=nil;root=nil;frame();assert(M.close_grace==0 and not M.blocking)
M.back(axis(0,0))
page('map');g=axis(0,16384);M.back(g);assert(g.wButtons==16384 and M.close_grace==0)
g=axis(0,16384);M.back(g);assert(g.wButtons==16384) -- held RemoveAllMarkers is owned by Gothic
page('journal');g=axis(0,16384);M.back(g);assert(g.wButtons==0 and M.close_grace==0)
M.back(axis(0,0))
''')
l.globals().M=l.execute(s)
l.execute('''
-- On a direct launch there can be neither a helper nor a mounted inventory
-- at the first X frame. Exercise the actual update with world time paused.
clock=0
local reports,requests=0,0
local heartbeat
os.time=function()return 1000+math.floor(clock) end
json.load_file=function() reports=reports+1;return heartbeat end
uevr.api.dispatch_custom_event=function(_,event,token)
    assert(event=='GothicVR.RestartMenuCursor' and token:match('^%d+%-%d+%-%d+$'))
    requests=requests+1
end
local function tick()
    clock=clock+.05;M.input_age=0;M.update(0,true,false)
end
tick()
local page={get_full_name=function()return 'W_Inventory_Main_C /Engine/Test' end,
    IsVisible=function()return true end,IsInViewport=function()return true end,
    GetOwningPlayer=function()return pc end,GetParent=function()return nil end}
local scans,modes=0,0
uevr.api.find_uobject=function(_,name)
    if name=='Class /Script/UMG.UserWidget' then return {get_objects_matching=function()
        scans=scans+1;return clock>.32 and {page} or {}
    end} end
    if name=='Class /Script/UMG.WidgetBlueprintLibrary' then return {get_class_default_object=function()
        return {SetInputMode_GameAndUIEx=function()modes=modes+1;if modes==1 then error('page attaching') end end}
    end} end
end
M.input({wButtons=8192},true,false);tick();M.input({wButtons=0},true,false)
for i=1,25 do tick() end
assert(M.widget==page and M.widget_mounted and M.active and scans>=2)
assert(modes==2 and requests==0)
for i=1,60 do tick() end
assert(requests==1)
heartbeat={time=os.time(),foreground_game=false};for i=1,30 do tick() end
assert(M.desktop_mouse and M.bridge_foreground==false and requests==1)
heartbeat={time=os.time(),foreground_game=true};for i=1,6 do tick() end
assert(M.bridge_foreground and requests==1)
for i=1,160 do tick() end -- same heartbeat has expired
assert(not M.desktop_mouse and requests==2 and reports<90)
for i=1,100 do tick() end;assert(requests==2)
local editor={get_full_name=function()return 'W_Hotbar_C /Engine/Picker' end,
    IsVisible=page.IsVisible,IsInViewport=page.IsInViewport,GetOwningPlayer=page.GetOwningPlayer,
    GetOpenedFromState=function()return 4 end}
M.lute_picker_owned=function(w)return w==editor end
M.candidates={{widget=page,info={'inventory',3}},{widget=editor,info={'quickslot',5}}}
M.cache_pc=pc;M.cache_scans=0
assert(M.scan(pc) and M.widget==editor and M.lute_picker_page==editor)
M.menu_kind='quickslot';M.widget_menu=true;M.assign_cancel=nil
local x={wButtons=8192};M.input(x,true,false)
assert(x.wButtons==0 and M.assign_cancel)
M.widget=page;M.menu_kind='inventory';M.assign_cancel=nil;x.wButtons=8192;M.input(x,true,false)
assert(x.wButtons==0 and not M.assign_cancel)
M.input({wButtons=0},true,false)
M.widget=editor;M.menu_kind='quickslot'
local b={wButtons=16384};assert(M.back(b) and b.wButtons==0 and M.assign_cancel)
M.widget=page;M.menu_kind='inventory';M.assign_cancel=nil;b.wButtons=16384
assert(M.back(b) and b.wButtons==0 and not M.assign_cancel)
assert(not M.back({wButtons=0}) and not M.lute_back_held)
''')
print('PASS: paused inventory, delayed first mount, focus retry, cursor startup, heartbeat recovery and controller input')
