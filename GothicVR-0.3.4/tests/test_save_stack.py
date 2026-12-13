from pathlib import Path

from lupa import LuaRuntime


lua = LuaRuntime()
lua.execute("""
    pc={};objects={};scans=0
    uevr={params={vr={}},api={find_uobject=function()
        return {get_objects_matching=function() scans=scans+1;return objects end}
    end}}
    function page(class,viewport)
        local w={viewport=viewport,visible=true,activated=true}
        function w:get_full_name() return class..' /Game/UI/Screen' end
        function w:GetOwningPlayer() return pc end
        function w:IsVisible() return self.visible end
        function w:IsInViewport() return self.viewport end
        function w:GetParent() return self.parent end
        function w:IsActivated() return self.activated end
        return w
    end
    function stack()
        return {GetActiveWidget=function(self)return self.active end}
    end
""")
lua.globals().m = lua.execute((Path(__file__).resolve().parents[1] / 'scripts' /
                               'gothic_menu_pointer.lua').read_text(encoding='utf-8'))
lua.execute("""
    pause=page('W_PauseMenu_C',true);pause.Stack_Menus=stack();pause.Stack_Modal=stack()
    saves=page('W_SavedGamesPage_C',false);saves.Stack_Parent=pause.Stack_Menus;saves.Stack_Modal=stack()
    popup=page('W_Popup_TextInput_C',false)
    stale=page('W_Modal_YesNo_C',false)
    old_inventory=page('W_Inventory_Main_C',false)
    objects={stale,old_inventory,pause}
    m.requested=true
    assert(m.scan(pc) and m.widget==pause and not m.requested)
    pause.Stack_Menus.active=saves
    assert(m.scan(pc) and m.widget==saves and m.widget_kind=='saves' and m.widget_mounted)
    saves.Stack_Modal.active=popup
    assert(m.scan(pc) and m.widget==popup and m.widget_kind=='modal' and m.save_stack)
    m.menu_kind='modal'
    local b={wButtons=16384};m.back(b);m.route_sticks(b,'modal');assert(b.wButtons==0 and (m.close_grace or 0)==0)
    saves.Stack_Modal.active=nil
    assert(m.scan(pc) and m.widget==saves);m.menu_kind='saves'
    b.wButtons=16384;m.back(b);m.route_sticks(b,'saves');assert(b.wButtons==0)
    b.wButtons=0;m.back(b);b.wButtons=16384;m.back(b);m.route_sticks(b,'saves');assert(b.wButtons==0)
    pause.Stack_Menus.active=nil
    assert(m.scan(pc) and m.widget==pause and scans==1)
    pause.visible=false
    local management=page('W_ManagementUI_Main_C',true)
    local inventory=page('W_Inventory_Main_C',false);local map=page('W_Map_Main_C',false)
    management.WidgetSwitcher_Content=stack();management.WidgetSwitcher_Content.active=inventory
    objects={saves,stale,old_inventory,management};m.candidates=nil
    assert(m.scan(pc) and m.widget==inventory and m.widget_kind=='inventory')
    management.WidgetSwitcher_Content.active=map
    assert(m.scan(pc) and m.widget==map and m.widget_kind=='map')
    management.visible=false
    assert(not m.scan(pc))
    -- Frontend only scans whitelisted classes. Its mounted cache must still
    -- follow children created later, even when they are hosted only in Slate.
    pause.visible=true;objects={pause}
    uevr.api.find_uobject=function(_,name)
      if name:find('W_PauseMenu.W_PauseMenu_C',1,true) then
        return {get_objects_matching=function()return {pause}end}
      end
    end
    for i=1,7 do m.scan(pc,true) end
    assert(m.widget==pause)
    pause.Stack_Menus.active=saves
    assert(m.scan(pc,true) and m.widget==saves and m.widget_kind=='saves')
    saves.Stack_Modal.active=popup
    assert(m.scan(pc,true) and m.widget==popup and m.save_stack)
""")
print('PASS: CommonUI pause, save, confirmation and inventory follow active stacks and ignore pooled pages')
