"""A stretched CommonUI list must be allowed to instantiate its rows before movement."""
from pathlib import Path
from lupa import LuaRuntime

s = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
menu_pointer={};state={ticks=0};dialogue_input={confirmed=true}
live=function(v)return type(v)=='table' end
json={dump_file=function(_,data)report=data end};StructObject={new=function()return {}end}
local function node(name,kids)
 return {get_full_name=function()return name end,GetChildrenCount=function()return #kids end,
  GetChildAt=function(_,i)return kids[i+1]end}
end
pc={};local serial=0
function widget(mounted)
 serial=serial+1
 local branch=node('VerticalBox_93',{node('Border .TopicListContainer',{}),node('Border .SubTopicListContainer',{})})
 -- Right=0 and Bottom=0 are margins of a stretched slot. As a point slot
 -- they would have created a 0x0 list with no displayed entries.
 branch.Slot={GetAnchors=function()return {Minimum={X=0,Y=0},Maximum={X=1,Y=1}}end,
  GetOffsets=function()return {Left=7,Right=0,Top=3,Bottom=0}end}
 branch.RenderTransform={Translation={X=11,Y=5}}
 function branch:SetRenderTranslation(p) self.RenderTransform.Translation=p;writes=writes+1 end
 local subs=node('VerticalBox_0',{})
 local w=node('W_ConversationMain_C World.Player_UI.WidgetTree.Dialog'..serial,{})
 w.WidgetTree={RootWidget=node('TopicListPanel',{branch,subs})};w.branch=branch;w.mounted=mounted
 w.IsVisible=function()return true end;w.IsActivated=w.IsVisible;w.GetOwningPlayer=function()return pc end
 return w
end
writes=0;root=widget(false);stale=widget(false);candidates={root}
menu_pointer.mounted=function(w) return w.mounted end
uevr={api={get_player_controller=function()return pc end,find_uobject=function(_,path)
 if path:find('W_ConversationMain',1,true) then return {get_objects_matching=function()return candidates end} end
 assert(path:find('Vector2D',1,true));return {} end}}
pickup={inventory_bridge=function()return {GetVRInventoryEntries=function()return {}end}end}
local function option(name)return {get_full_name=function()return name end,BP_GetSelectedItem=function()end,GetItemAt=function()end,
 SetUserFocus=function(_,p)assert(p==pc);focus=name end}end
main=option('TopicList');sub=option('SubTopicList')
menu_pointer.answer_target=function(w)return w.shown,{topiclist={visible=true,count=w.shown and 4 or 0}} end
menu_pointer.answer_geometry=function(pc,canvas,target)
 if not ready then return end
 return 80,{source='rows',label_left=25,label_right=65,goal=125,label_top=80,label_bottom=96,shift_y=-28,width=500,height=300}
end
function advance(n)state.ticks=state.ticks+(n or 8);menu_pointer.center_answers(true)end
function position(x,y)
 local t=root.branch.RenderTransform.Translation;assert(t.X==x and t.Y==y, tostring(t.X)..','..t.Y)
end
""")
lua.execute(s[s.index('function menu_pointer.clear_answer_marker('):s.index('function menu_pointer.dialogue_center(')])
lua.execute("""
advance();position(11,5);assert(writes==0 and report.stage=='waiting_rows' and focus==nil)
root.shown=main;advance(20);assert(menu_pointer.dialogue_root==root and focus=='TopicList')
advance(10);assert(report.stage=='waiting_geometry');position(11,5)
ready=true;advance(20);assert(report.stage=='positioned' and report.target=='TopicList')
assert(report.stock.anchors[3]==1 and report.stock.margins[3]==0);position(91,-23)
advance(40);position(91,-23) -- same previous geometry; do not accumulate
root.shown=sub;advance();position(11,5);assert(focus=='SubTopicList')
advance();position(91,-23);assert(report.target=='SubTopicList')
root.shown=nil;advance(40);assert(report.stage=='waiting_rows');position(11,5)
assert(root.WidgetTree.RootWidget:GetChildAt(1).RenderTransform==nil) -- subtitles unchanged
for i=1,7 do
 root=widget(false);candidates={stale,root};root.shown=main;advance(24);advance()
 assert(menu_pointer.dialogue_root==root);position(91,-23)
 menu_pointer.center_answers(false);position(11,5);assert(not menu_pointer.answer_saved)
end
root.shown=main;advance();advance();position(91,-23)
local mounted=widget(true);candidates={root,mounted};advance(35)
assert(menu_pointer.dialogue_root==mounted and report.stage=='waiting_rows');position(11,5)
candidates={root};mounted.IsVisible=function() return false end;advance(35);advance();position(91,-23)
root.branch.RenderTransform.Translation={X=3,Y=4}
menu_pointer.center_answers(false);position(3,4) -- stock changed it during a transition
dialogue_input.confirmed=false;candidates={root};advance();assert(menu_pointer.dialogue_root==nil)
-- A conversation from the previous interaction still has rows in its tree.
-- Prefer the new mounted panel during its initial empty layout as well.
menu_pointer.center_answers(false);dialogue_input.confirmed=true
local cache=widget(false);cache.shown=main;candidates={cache};advance(30);advance()
assert(menu_pointer.dialogue_root==cache and menu_pointer.answer_focus==main)
local mounted=widget(true);candidates={cache,mounted};advance(30)
assert(menu_pointer.dialogue_root==mounted and not menu_pointer.answer_focus and report.stage=='waiting_rows')
mounted.shown=sub;advance(20);assert(menu_pointer.answer_focus==sub)
menu_pointer.center_answers(false)
-- Diego: the two answers accept input, but Slate has generated no captions.
root=widget(true);root.TopicList=main;root.SubTopicList=sub;root.shown=main
local flow={widget=root,displayed={sub=false}}
menu_pointer.conversation=flow
local geometry=menu_pointer.answer_geometry
local refreshes=0
function main:RegenerateAllEntries()refreshes=refreshes+1 end
menu_pointer.answer_geometry=function()return nil,{source='list',entries=0}end
advance(10);advance(13);assert(report.stage=='waiting_labels');position(11,5)
flow.speaking=true;advance(48);assert(refreshes==0)
flow.speaking=false;advance(16);assert(refreshes==1)
advance(100);assert(refreshes==1 and report.detail=='regenerated')
menu_pointer.answer_geometry=geometry
advance(16);assert(report.stage=='positioned');position(91,-23)
-- A later batch of pooled rows is rebuilt at its stock transform.
menu_pointer.answer_geometry=function()return nil,{source='list',entries=2}end
flow.displayed={sub=false};advance(40);advance(40);assert(refreshes==2);position(11,5)
menu_pointer.center_answers(false)
""")
