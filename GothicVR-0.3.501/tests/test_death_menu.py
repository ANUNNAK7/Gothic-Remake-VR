from pathlib import Path

from lupa import LuaRuntime


scripts = Path(__file__).resolve().parents[1] / 'scripts'
lua = LuaRuntime()
lua.execute("""
packets={};clock=0;os={clock=function()return clock end}
json={load_file=function()return {} end,dump_file=function(k,v)packets[k]=v end}
local function vec()return {x=0,y=0,z=0,w=1} end
UEVR_Vector3f={new=vec};UEVR_Quaternionf={new=vec}
pc={SetMouseLocation=function()mouse_moves=mouse_moves+1 end};other={}
mouse_moves=0;stale_reads=0;queries=0;gameover_visible=false;hmd=true
local dying_hud={GetOwningPlayer=function()return other end,IsVisible=function()stale_reads=stale_reads+1;return true end}
death={GetOwningPlayer=function()return pc end,IsVisible=function()return gameover_visible end,
             IsInViewport=function()return true end}
local function button(key,enabled)
    return {Text_Main={text='Main Menu'},ButtonText='Main Menu',
        PreConstruct=function(s,design)
            assert(design==false);s.refreshes=(s.refreshes or 0)+1;s.Text_Main.text=s.ButtonText
        end,
        IsVisible=function()return true end,GetIsEnabled=function()return enabled end,
        IsInteractionEnabled=function()return true end,HasUserFocus=function(self)return focus==self end,
        HasUserFocusedDescendants=function()return false end,SetUserFocus=function(self)focus=self end,
        get_class=function()return {find_function=function(_,name)return name=='HandleButtonClicked' end} end,
        HandleButtonClicked=function()error('on the reused widget this delegate is unbound')end}
end
death.LoadLastSave=button('last',true);death.MainMenu=button('main',true);death.Quit=button('quit',false)
death.LoadGame=button('load',true);death.m_ReviveButton=button('revive',false)
death.HasUserFocusedDescendants=function()return focus~=nil end
modal={get_full_name=function()return 'W_Modal_YesNo_C /Engine/Transient.Confirm' end,
       IsVisible=function()return true end,GetOwningPlayer=function()return pc end,
       HasUserFocusedDescendants=function()return focus~=nil end,
       Button_No=button('no',true),Button_Yes=button('yes',true)}
death.Stack_Modal={GetActiveWidget=function()if show_prompt then return modal end end}
saves={get_full_name=function()return 'W_SavedGamesPage_C /Engine/Transient.Saves' end,
       IsVisible=function()return true end,GetOwningPlayer=function()return pc end}
death.Stack_Menus={GetActiveWidget=function()if show_saves then return saves end end}
local caption={
    ui_loadsave_loadlastgame='Последнее сохранение',ui_loadsave_loadgame='Загрузить игру',
    ui_death_revive='Возродиться',ui_death_mainmenu='Главное меню',ui_main_quit='Выход'}
death_ui={RestoreGameOverLabel=function(_,text,key)
    local label=assert(caption[key]);if text.text==label then return 0 end
    text.text=label;text.writes=(text.writes or 0)+1;return 1
end}
local function bind(page,name,button,choice)
    page[name]=function(s,...)
        assert(s==page)
        if button then assert(select('#',...)==1 and (...)==button) else assert(select('#',...)==0) end
        clicks=(clicks or 0)+1;last_click=choice
        if choice=='main' then show_prompt=true;focus=modal.Button_No
        elseif choice=='no' then show_prompt=false;focus=death.MainMenu
        elseif choice=='last' and not slow_load then gameover_visible=false
        elseif choice=='load' then show_saves=true end
    end
end
local function cls(page) return {find_function=function(_,id)return page[id]end} end
death.get_class=function()return cls(death)end;modal.get_class=function()return cls(modal)end
bind(death,'BndEvt__W_PauseMenu_MainMenu_K2Node_ComponentBoundEvent_3_CommonButtonBaseClicked__DelegateSignature',death.MainMenu,'main')
bind(death,'BndEvt__W_GameOverMenu_LoadLastSave_K2Node_ComponentBoundEvent_2_Clicked__DelegateSignature',nil,'last')
bind(death,'BndEvt__W_GameOverMenu_LoadGame_K2Node_ComponentBoundEvent_5_CommonButtonBaseClicked__DelegateSignature',death.LoadGame,'load')
bind(modal,'BndEvt__W_Modal_YesNo_Button_No_K2Node_ComponentBoundEvent_1_ClickedEventBP__DelegateSignature',nil,'no')
bind(modal,'BndEvt__W_Modal_YesNo_Button_Yes_K2Node_ComponentBoundEvent_3_ClickedEventBP__DelegateSignature',nil,'yes')
modal.Button_Yes.IsInteractionEnabled=nil;modal.Button_No.IsInteractionEnabled=nil
vr={is_runtime_ready=function()return true end,is_hmd_active=function()return hmd end,
    get_mod_value=function() return nil end,set_mod_value=function()end,get_right_controller_index=function()return 2 end,
    get_pose=function()end,get_standing_origin=function()end,get_rotation_offset=function()end,get_ui_width=function()return 1200 end,
    get_ui_height=function()return 900 end}
uevr={params={vr=vr,functions={is_drawing_ui=function()return false end}},api={
    get_player_controller=function()return pc end,
    find_uobject=function(_,path)
        if path=='ASClass /Script/Angelscript.GothicVRDeathUI' then
            return {get_class_default_object=function()return death_ui end}
        elseif path:find('WidgetBlueprintGeneratedClass',1,true) then
            queries=queries+1;last_query=path
            if path:find('W_GameOverMenu.W_GameOverMenu_C',1,true) then
                return {get_objects_matching=function()return {dying_hud,death}end}
            end
        elseif not path:find('WidgetBlueprintLibrary',1,true) then
            stale_reads=stale_reads+1;error('queried game-world class '..path)
        end
    end}}
""")
lua.globals().m = lua.execute((scripts / 'gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute("""
m.scan_pc=pc;m.mode='game';m.candidates={{widget={IsVisible=function()stale_reads=stale_reads+1 end}}}
m.widget_menu=true;m.requested=true;m.context_menu=true;m.active=true;m.blocking=true;m.cursor_pc=other
m.hide=function()stale_reads=stale_reads+1 end;m.ray=m.hide;m.world=m.hide;m.draw=m.hide
local function frame(mode)
    clock=clock+.04;m.update(.04,true,false,true,pc,mode)
end
-- A newly witnessed death cannot have a save page or modal before Gothic has
-- mounted its game-over screen. During the native death transition do not enumerate UObjects.
local timer=0
local world={GameState={GetWorldDefinition=function(_,w) assert(w~=nil);return {m_ShowGameOverTimer=timer} end}}
m.note_death(pc,nil,world);assert(m.death_discovery.scan_at==clock)
timer=2.5;m.note_death(pc,nil,world);assert(m.death_discovery.scan_at==clock+2.5)
m.note_death(pc);assert(m.death_discovery.scan_at==clock+4)
timer=5
m.note_death(pc,nil,world)
assert(m.death_discovery.scan_at==5)
for i=1,124 do frame('death') end
assert(queries==0 and not m.blocking)
assert(packets['gothic_vr_mouse_state.json'].death_stage=='before_native_menu')
for i=1,2 do frame('death') end
assert(queries==1 and last_query:find('W_GameOverMenu',1,true))
frame('frontend');queries=0
frame('death');assert(m.mode=='death' and not m.active and not m.blocking)
assert(queries==1 and last_query:find('W_GameOverMenu',1,true) and stale_reads==0 and mouse_moves==0)
assert(not packets['gothic_vr_mouse.json'].active and packets['gothic_vr_mouse_state.json'].ui_context=='death')
gameover_visible=true
for i=1,40 do frame('death') end
assert(not m.active and m.blocking and m.menu_kind=='death' and mouse_moves==0)
assert(not packets['gothic_vr_mouse.json'].active and stale_reads==0)
local g={wButtons=4096,sThumbRY=-30000,bRightTrigger=200,bLeftTrigger=230}
m.click_input(g);m.route_sticks(g,m.menu_kind)
assert(g.wButtons==4098 and g.bRightTrigger==0 and g.bLeftTrigger==0)
local count=queries
for i=1,65 do frame('death') end
assert(queries==count) -- a displayed screen is reused without looking up other screens
local function poll(a,dead)
    local g={wButtons=a and 4096 or 0}
    m.gameover_input(g,dead)
    return g.wButtons
end
assert(m.gameover_page==death and focus==death.LoadLastSave)
local captions={LoadLastSave='Последнее сохранение',LoadGame='Загрузить игру',m_ReviveButton='Возродиться',MainMenu='Главное меню',Quit='Выход'}
for key,expected in pairs(captions) do
    assert(death[key].Text_Main.text==expected and death[key].Text_Main.writes==1)
    death[key].Text_Main.text='Main Menu'
end
-- Same page and same widgets, with three good seconds preceding Slate reinitialization.
for i=1,30 do frame('death') end
for key,expected in pairs(captions) do
    assert(death[key].Text_Main.text==expected and death[key].Text_Main.writes==2)
end
assert(packets['gothic_vr_death_labels.json'].localized==5 and packets['gothic_vr_death_labels.json'].repaired==5)
-- Another rebuild only replaces one child. Healthy rows are never rewritten.
death.LoadGame.Text_Main={text='Main Menu'}
for i=1,30 do frame('death') end
assert(death.LoadGame.Text_Main.text==captions.LoadGame and death.MainMenu.Text_Main.writes==2)
focus=death.MainMenu -- Native D-pad moved selection after the last UI scan.
assert(poll(true,true)==0);frame('death')
local function result()return packets['gothic_vr_death_confirm.json'].result end
assert(clicks==1 and last_click=='main' and show_prompt and result()=='awaiting_transition')
assert(poll(true,true)==0 and poll(true,false)==0 and clicks==1)
for i=1,16 do frame('death') end
assert(m.gameover_page==modal and result()=='page_changed' and poll(true,true)==0 and clicks==1)
poll(false,true);assert(poll(true,true)==0);frame('death')
assert(clicks==2 and last_click=='no' and not show_prompt)
poll(false,true);for i=1,16 do frame('death') end
assert(result()=='page_changed')
-- Input captured for one page cannot dispatch into a popup presented before the game tick.
poll(true,true);show_prompt=true;focus=modal.Button_Yes;frame('death');assert(clicks==2)
for i=1,16 do frame('death') end
poll(false,true);assert(poll(true,true)==0);frame('death');assert(clicks==3 and last_click=='yes')
poll(false,true);for i=1,45 do frame('death') end
assert(result()=='no_transition' and clicks==3) -- never retry a destructive action
show_prompt=false;focus=death.Quit
for i=1,16 do frame('death') end
assert(not m.gameover_page) -- disabled button never receives a forced click
focus=death.LoadLastSave;for i=1,12 do frame('death') end
slow_load=true;poll(true,true);frame('death');assert(clicks==4 and last_click=='last' and gameover_visible)
-- IO took longer than 308's 1.25 s deadline. Even real release/press cycles
-- must not deliver a second load while the first is changing worlds.
for i=1,70 do frame('death') end
assert(result()=='awaiting_transition')
poll(false,true);poll(true,true);frame('death');assert(clicks==4 and result()=='awaiting_transition')
gameover_visible=false;slow_load=false
for i=1,20 do frame('death') end
assert(result()=='screen_closed')
poll(false,true)
-- A subsequent death may reuse the very same owner and button.
gameover_visible=true;death.LoadGame.Text_Main.text='Main Menu';focus=death.LoadGame
for i=1,45 do frame('death') end
assert(death.LoadGame.Text_Main.text==captions.LoadGame)
poll(true,true);frame('death');assert(clicks==5 and last_click=='load' and show_saves)
for i=1,16 do frame('death') end
assert(result()=='page_changed' and m.menu_kind=='saves' and not m.gameover_page)
assert(poll(true,true)==0) -- opening A cannot confirm an arbitrary save on arrival
poll(false,true);show_saves=false;focus=death.LoadLastSave
for i=1,16 do frame('death') end
poll(true,true);gameover_visible=false;frame('death');assert(clicks==5)
gameover_visible=false;hmd=false
frame('frontend');assert(not m.active and not m.blocking and stale_reads==0)
hmd=true;frame('frontend');assert(not m.active and not m.blocking and stale_reads==0)
""")
main = (scripts / 'gothic_vr.lua').read_text(encoding='utf-8')
post = main[main.index('local frontend=cfg.enabled and not live(world)'):]
assert post.index('GetVRHeroStatus(player)') < post.index('pcall(menu_pointer.placement.hud')
assert post.index('GetVRHeroStatus(player)') < post.index('pcall(pickup.target_label.resume')
assert "menu_pointer.update,dt,true,false,true,controller_now,'death'" in post
native = scripts.parent / 'native/GothicVRBridge/Script/GothicVRDeathUI.as'
assert 'FText::FromStringTable(n"AlkimiaLocalization"' in native.read_text(encoding='utf-8')
print('PASS: localized captions after Slate reuse, owned death/load/modal actions, held A, actual page transitions, no stale HUD or rig')
