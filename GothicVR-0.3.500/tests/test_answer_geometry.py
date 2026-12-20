"""Project rendered answer text into the local player's actual Slate viewport."""
from pathlib import Path

from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text('utf-8')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
menu_pointer={};uevr={api={}};pc={};live=function(obj)return obj~=nil end
function vec(x,y)return {X=x,Y=y}end
function geom(w,x,k)return {w=w,x=x,k=k}end
view=geom(1000,40,1.5);parent=geom(2500,-70,.75)
local slate={GetLocalSize=function(_,g)return vec(g.w,g.h or 100)end,
 AbsoluteToLocal=function(_,g,p)return vec((p.X-g.x)/g.k,(p.Y-(g.y or 0))/g.k)end,
 LocalToAbsolute=function(_,g,p)return vec(p.X*g.k+g.x,p.Y*g.k+(g.y or 0))end}
local layout={GetPlayerScreenWidgetGeometry=function(_,who) assert(who==pc);return view end}
function uevr.api:find_uobject(path)
 return {get_class_default_object=function()return path:find('SlateBlueprint') and slate or layout end}
end
function xgeom(x,w)
 local g=geom(w,view.x+view.k*x,view.k);g.y=(row_y or 0)*view.k;g.h=row_height;return g
end
canvas={GetCachedGeometry=function()return parent end}
list={GetCachedGeometry=function()return xgeom(0,view.w)end}
function list:GetIndexForItem(t)return t==old_topic and -1 or 0 end
local bridge={GetVRInventoryEntries=function(_,target)assert(target==list);return entries end}
pickup={inventory_bridge=function()return bridge end}
function option(x,width,ink,justify)
 local label={IsVisible=function()return true end,get_full_name=function()return 'AlkRichTextBlock QuestAnswer' end,
  GetRenderOpacity=function()return 1 end,GetParent=function()return nil end,
  GetDesiredSize=function()return vec(ink,20) end,GetCachedGeometry=function()return xgeom(x,width) end,Justification=justify or 0}
 return {WidgetTree={RootWidget=label},IsVisible=function()return true end,GetRenderOpacity=label.GetRenderOpacity,
  Topic={},AlkRichTextBlock_Choice=label}
end
function near(a,b)assert(math.abs(a-b)<.001, tostring(a)..' vs '..tostring(b))end
""")
lua.execute(source[source.index('function menu_pointer.answer_ink('):source.index('function menu_pointer.center_answers(')])
lua.execute("""
function measure()return menu_pointer.answer_geometry(pc,canvas,list,vec) end
entries={option(10,900,80),option(10,900,150)} -- full-width rows aligned on left
local shift,m=measure();assert(m.source=='rows');near(m.label_right,160);near(m.goal,375);near(shift,580)
view.h=700;row_y=620;row_height=50;shift,m=measure()
near(m.label_top,620);near(m.label_bottom,670);near(m.shift_y,-590)
-- Longer, already central nested answers stay put.
entries={option(0,1000,480,1)};shift,m=measure();near(m.goal,500);near(shift,0)
-- Narrower canvas and a long phrase: keep the right end on screen.
view.w=600;entries={option(100,560,560)};shift,m=measure();near(m.goal,311)
near(m.label_right+shift*parent.k/view.k,591)
-- Use the central shared eye zone on a large quad, respect DPI/parent scaling.
view.w=1600;view.k=.8;parent.k=1.6
menu_pointer.setting=function(_,default)return default end
vr={get_ui_width=function()return 2000 end,get_ui_height=function()return 1000 end,
 get_ue_projection_matrix=function(eye,p)p[0]={[1]=2};p[2]={[1]=eye==0 and .2 or -.2}end}
UEVR_Matrix4x4f={new=function()return {}end}
entries={option(40,850,100)};shift,m=measure();near(m.visible_left,480);near(m.visible_right,1120)
near(m.goal,720);near(shift,315)
-- A pooled entry can still describe the previous topic. Its bounds are stale.
old_topic=entries[1].Topic;shift,m=measure();assert(shift==nil and m.entries==1)
entries={option(40,850,100)};entries[1].AlkRichTextBlock_Choice.GetParent=function()
 return {IsVisible=function()return true end,GetRenderOpacity=function()return 0 end}
end
shift,m=measure();assert(shift==nil and m.entries==1)
-- Before Slate paints the labels, the empty list is never used as a text rectangle.
entries={};list.GetCachedGeometry=function()return xgeom(0,120)end
shift,m=measure();assert(shift==nil and m.source=='list' and m.entries==0)
""")
