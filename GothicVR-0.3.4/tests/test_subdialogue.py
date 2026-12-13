from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime()
l.globals().menu_pointer=l.execute((Path(__file__).resolve().parents[1]/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
l.execute('''
live=function(v) return type(v)=='table' end
name='ConversationCameraConfigured /Game/Map'
pc={GetViewTarget=function() return {get_full_name=function()return name end} end}
uevr={api={get_player_controller=function()return pc end}}
function node(name,parent)
 local n={name=name,parent=parent,shown=true,children={}}
 function n:IsVisible() return self.shown end
 function n:get_full_name() return self.name end
 function n:GetParent() return self.parent end
 function n:GetChildrenCount() return #self.children end
 function n:GetChildAt(i) return self.children[i+1] end
 if parent then parent.children[#parent.children+1]=n end
 return n
end
root=node('W_ConversationMain');root.IsActivated=function(self) return self.shown end
root.IsInViewport=function()return true end
canvas=node('Canvas',root);root.WidgetTree={RootWidget=canvas}
mainbox=node('TopicListContainer',canvas);subbox=node('SubTopicListContainer',canvas)
main=node('ListView .TopicList',mainbox);sub=node('ListView .SubTopicList',subbox)
''')
l.execute(s[s.index('function menu_pointer.visible_in_tree('):s.index('function menu_pointer.center_answers(')])
l.execute('''
subbox.shown=false;assert(menu_pointer.answer_target(root)==main)
main.GetParent=function()return nil end;assert(menu_pointer.answer_target(root)==main)
subbox.shown=true;assert(menu_pointer.answer_target(root)==sub)
main.GetNumItems=function()return 2 end;sub.GetNumItems=function()return 5 end
menu_pointer.conversation={widget=root,displayed={sub=false}}
assert(menu_pointer.answer_target(root)==main)
menu_pointer.conversation.offer={sub=true}
assert(menu_pointer.answer_target(root)==sub)
menu_pointer.conversation=nil
subbox.shown=false;assert(menu_pointer.answer_target(root)==main)
menu_pointer.dialogue_root=root;assert(menu_pointer.conversation_shown())
root.shown=false;assert(not menu_pointer.conversation_shown())
root.shown=true;menu_pointer.trading=true;assert(not menu_pointer.conversation_shown())
menu_pointer.trading=false;name='GothicCharacter /Game/Map';assert(not menu_pointer.conversation_shown())
name='ConversationCameraConfigured /Game/Map';subbox.shown=true
sub.GetNumItems=function()return 0 end;assert(menu_pointer.answer_target(root)==main)
pickup={inventory_bridge=function()return {GetVRInventoryEntries=function(_,w)return w==sub and {node('row')} or {} end}end}
assert(menu_pointer.answer_target(root)==sub) -- recycled visible entries during a rebuild
pickup=nil
root.IsInViewport=function()return false end
local hud=node('Player_UI');hud.IsInViewport=function()return true end
hud.WidgetTree={RootWidget={}}
root.get_outer=function() return {get_outer=function() return hud end} end
assert(root:IsActivated() and not menu_pointer.conversation_shown())
''')
print('PASS: main/sub/main selection, hidden ancestor, conversation close and trading exclusion')
