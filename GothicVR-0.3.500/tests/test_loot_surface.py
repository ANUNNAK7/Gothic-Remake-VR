from pathlib import Path
from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
lua = LuaRuntime()
lua.globals().pointer = lua.execute((scripts / 'gothic_menu_pointer.lua').read_text('utf-8'))
lua.globals().placement = lua.execute((scripts / 'gothic_menu_placement.lua').read_text('utf-8'))
lua.execute("""
local pc={}
local reports={}
json={dump_file=function(name,row) reports[name]=row end}
local function vector() return {x=0,y=0,z=0,w=1} end
UEVR_Vector3f={new=vector};UEVR_Quaternionf=UEVR_Vector3f;StructObject=UEVR_Vector3f
local settings={UI_Size='2',UI_Distance='2'}
pointer.setting=function(k,d) return settings[k] or d end
local pitch=-math.pi*.48
local vr={get_standing_origin=function()end,get_rotation_offset=function()end,
    get_hmd_index=function()return 0 end,get_ui_width=function()return 2160 end,get_ui_height=function()return 1080 end,
    get_pose=function(_,p,q) q.x=math.sin(pitch*.5);q.w=math.cos(pitch*.5) end,
    set_mod_value=function(k,v)settings[k]=v end}
local view={X=1000,Y=800,x=0,y=0}
local lib={GetLocalSize=function(_,g)return g end,GetPlayerScreenWidgetGeometry=function()return view end,
    LocalToAbsolute=function(_,g,p)return {X=g.x+p.X,Y=g.y+p.Y}end,
    AbsoluteToLocal=function(_,g,p)return {X=p.X-g.x,Y=p.Y-g.y}end}
local api={find_uobject=function()return {get_class_default_object=function()return lib end}end}
local function valid(v)return type(v)=='table'end
local m=placement.new(pointer,vr,api,valid)
local function node(g)
    return {visible=true,opacity=1,RenderTransform={Translation={X=0,Y=0}},
        GetParent=function(self)return self.parent end,IsVisible=function(self)return self.visible end,
        GetCachedGeometry=function()return g end,GetRenderOpacity=function(self)return self.opacity end,
        SetRenderOpacity=function(self,o)self.opacity=o end,
        SetRenderTranslation=function(self,o)self.RenderTransform.Translation=o end}
end
local parent=node(view)
local panel=node(view);panel.parent=parent
local list_geo={X=160,Y=100,x=790,y=334}
local ink=node(list_geo);ink.parent=panel
local card=node({X=50,Y=32,x=810,y=345})
card['Inventory Slot Data']={m_IsEmpty=false,m_Amount=1}
local empty=node({X=80,Y=50,x=750,y=300});empty['Inventory Slot Data']={m_IsEmpty=true,m_Amount=0}
local entries={empty,card}
local items,refreshes=2,0
local grid={IsVisible=function()return true end,GetNumItems=function()return items end,
    RegenerateAllEntries=function()refreshes=refreshes+1 end}
m.loot_entries=function()return grid,entries end
local root=node(view);root.CanvasPanel_LootContainer=panel;root.TileView_Items=ink
root.get_full_name=function()return 'W_LootContainer_Corpse_C' end
root.GetOwningPlayer=function()return pc end;root.IsActivated=function()return true end
root.Anim_Show={};root.IsAnimationPlaying=function()return true end
panel.opacity=0
local f=m.panel('loot')
assert(f.d>1.7 and math.abs(f.y)<.85 and f.size*2<=f.d*1.48+.001)
assert(math.abs(tonumber(settings.UI_Size)-f.size)<.001)
m.show_surface('loot',root,pc,true,0);m.show_surface('loot',root,pc,true,.6)
assert(panel.opacity==0 and not m.surface.offset)
root.IsAnimationPlaying=function()return false end
m.show_surface('loot',root,pc,true,1.2)
assert(panel.opacity==1 and not m.surface.offset)
local report=reports['gothic_vr_surface_loot.json']
assert(report.phase=='item_layout' and report.x==87 and report.y==48 and report.displayed==2)
assert(report.bound==1 and report.icons==0)
-- A controller-focused corpse can still report its show animation several
-- seconds after opening. The list and action captions must be serviced.
root.IsAnimationPlaying=function()return true end
ink.GetNumItems=function()return 3 end
local probe=placement.new(pointer,vr,api,valid)
probe.loot_entries=m.loot_entries
local labels=0;probe.loot_captions=function(widget) assert(widget==root);labels=labels+1;return {} end
probe.show_surface('loot',root,pc,true,0)
probe.show_surface('loot',root,pc,true,.6)
assert(labels==0)
probe.show_surface('loot',root,pc,true,1.71)
assert(labels==1 and reports['gothic_vr_surface_loot.json'].show_animation_active)
root.IsAnimationPlaying=function()return false end
local function aimed()
    local frame=m.panel('loot')
    local q=vector();q.x=math.sin(pitch*.5);q.w=math.cos(pitch*.5)
    local gaze=pointer.rotate(q,{x=0,y=0,z=-1})
    return pointer.project(vector(),gaze,frame.origin,frame.q,frame.d,frame.size,2,frame.x,frame.y)
end
local u,v=aimed()
assert(u>=report.card.left and u<=report.card.right and v>=report.card.top and v<=report.card.bottom)
pitch=0 -- actually raise the head after opening, including re-acquisition
u,v=aimed();assert(u>=report.card.left and u<=report.card.right and v>=report.card.top and v<=report.card.bottom)
local picker=node(view);picker.HasUserFocus=function()return true end;root.W_QuantitySelector=picker
m.show_surface('loot',root,pc,true,1.8);u,v=aimed();assert(math.abs(u-.5)<.001)
root.W_QuantitySelector=nil;entries={};items=0
for i=2,4 do m.show_surface('loot',root,pc,true,i+.5) end
assert(refreshes==0 and reports['gothic_vr_surface_loot.json'].items==0)
items=2
for i=5,8 do m.show_surface('loot',root,pc,true,i) end
assert(refreshes==1)
-- If the source itself is off the desktop, translating only the VR quad
-- cannot reveal it. Keep the existing stock-layout correction and restore it.
list_geo.x=1040;list_geo.y=780
m.show_surface('loot',root,pc,true,9)
assert(panel.RenderTransform.Translation.X<0 and panel.RenderTransform.Translation.Y<0)
m.close();assert(settings.UI_Size=='2' and panel.opacity==0 and panel.RenderTransform.Translation.X==0)
assert(settings.UI_FollowView=='false' and settings.UI_X_Offset=='0')
root.IsActivated=function()return false end
m.show_surface('loot',root,pc,false,2);m.show_surface('loot',root,pc,false,3)
assert(panel.opacity==0 and not m.surface.offset)
m.clear_surface(false)
root.IsActivated=function()return true end
m.show_surface('loot',root,pc,false,3);m.show_surface('loot',root,pc,false,3.6)
assert(reports['gothic_vr_surface_loot.json'].phase=='unconfirmed' and panel.opacity==0)
m.clear_surface(false)
root.HorizontalBox_QuickSlots=panel;panel.visible=false
pointer.visible=function(w)return w:IsVisible()end
m.show_surface('quickslot',root,pc,true,4);m.show_surface('quickslot',root,pc,true,5)
assert(not panel.visible and panel.opacity==0)
local cross=node(view);cross.parent=root;cross.opacity=0;root.IsInViewport=function()return true end
root.CrossA_Equip=cross
m.show_surface('quickslot',root,pc,true,6)
local hot=reports['gothic_vr_surface_quickslot.json']
assert(hot.phase=='visible_row' and hot.branch=='CrossA_Equip' and cross.opacity==1,tostring(hot.phase)..' '..tostring(hot.error)..' '..tostring(hot.branch)..' '..tostring(cross.opacity))
assert(not panel.visible and panel.opacity==0)
""")

# A closed paper map can remain owned by the local PC. The prior scan accepted
# a pooled corpse's false proof and then forced its uninitialised panel opaque.
lua.execute("""
uevr={params={vr={}}};local cached={}
local hud,tag=nil,false
local pc={MyHUD={GetFocusWidget=function()return hud end}}
local function widget(name)
    local w={get_full_name=function()return name..' /Engine/Transient.Example' end,
        IsVisible=function()return true end,IsClosing=false,IsActivated=function()return true end,
        GetOwningPlayer=function()return pc end,IsInViewport=function()return false end,
        GetParent=function()return nil end,get_outer=function()return nil end,
        HasUserFocus=function()return false end,HasUserFocusedDescendants=function()return false end}
    return w
end
local map=widget('W_Map_Main_C')
local shell=widget('W_LootContainer_Corpse_C')
local corpse=widget('W_LootContainer_Corpse_C')
local chest=widget('W_LootContainer_Chest_C')
local slot={m_IsEmpty=false,m_Amount=2}
shell.TileView_Items={IsVisible=function()return true end,GetNumItems=function()return 0 end}
corpse.TileView_Items={IsVisible=function()return true end,GetNumItems=function()return 1 end,GetItemAt=function()return slot end}
chest.TileView_Items=corpse.TileView_Items
uevr.api={find_uobject=function()return {get_objects_matching=function()return cached end} end}
function check_owners(m)
    m.loot_context=function()return tag end
    cached={map,shell}
    map.IsInViewport=function()return true end
    assert(m.scan(pc) and m.widget==map)
    map.IsInViewport=function()return false end
    assert(not m.scan(pc))
    -- HUD focus enters a fresh row before the candidate cache can see its root.
    hud=widget('W_Inventory_Slot_C');hud.get_outer=function()return corpse end
    assert(m.scan(pc) and m.widget==corpse and m.loot_proof=='hud_focus')
    hud=nil;cached={shell,corpse};m.candidates=nil;assert(not m.scan(pc))
    tag=true
    corpse.TileView_Items.GetNumItems=function()return 0 end
    assert(not m.scan(pc) and m.scan_time>.20)
    corpse.TileView_Items.GetNumItems=function()return 1 end
    assert(m.scan(pc) and m.widget==corpse and m.loot_proof=='native_loot_items')
    -- Taking the final item can leave the rooted Slate panel transiently without a focusable row.
    corpse.TileView_Items.GetNumItems=function()return 0 end
    assert(m.scan(pc) and m.widget==corpse and m.loot_proof=='same_open_loot')
    tag=false;assert(not m.scan(pc))
    hud=chest
    assert(m.scan(pc) and m.widget==chest and m.loot_proof=='hud_focus')
    chest.IsClosing=true
    assert(not m.scan(pc))
end
""")
lua.globals().runtime = lua.execute((scripts / 'gothic_menu_pointer.lua').read_text('utf-8'))
lua.execute("check_owners(runtime)")

game = (scripts / 'gothic_vr.lua').read_text('utf-8')
captions = game[game.index('            local captions={Button_TakeSingle='):
                game.index('            menu_pointer.placement.loot_entries=')]
lua.execute("""
local function live(obj)return obj~=nil end
local label_bridge={RestoreGameOverLabel=function(_,label,key)
    local changed=label.caption~=key;label.caption=key;return changed and 1 or 0
end}
local menu_pointer={placement={}}
""" + captions + """
local function button(shown)
    return {IsVisible=function()return shown end,TextBlock_Label={caption='Label'}}
end
local root={Button_TakeSingle=button(true),Button_TakeAll=button(true),
    Button_Close=button(true),Button_OpenInventory=button(false)}
local first=menu_pointer.placement.loot_captions(root)
assert(first.checked==3 and first.restored==3 and first.actions.Button_OpenInventory=='hidden')
assert(root.Button_TakeSingle.TextBlock_Label.caption=='text_loottake' and
    root.Button_TakeAll.TextBlock_Label.caption=='text_lootall' and root.Button_Close.TextBlock_Label.caption=='text_close')
assert(menu_pointer.placement.loot_captions(root).restored==0)
""")
