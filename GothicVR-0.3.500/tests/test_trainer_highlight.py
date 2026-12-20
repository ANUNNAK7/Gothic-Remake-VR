"""A persistent VR marker follows the game's focused or selected conversation topic."""
from pathlib import Path

from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text("utf-8")
vm = LuaRuntime()
vm.execute("menu_pointer={};function live(x)return type(x)=='table' and not x.dead end")
vm.execute(source[source.index("function menu_pointer.answer_ink("):
                  source.index("function menu_pointer.answer_geometry(")])
vm.execute(source[source.index("function menu_pointer.clear_answer_marker("):
                  source.index("function menu_pointer.center_answers(")])
vm.execute("""
local pc,root,tree,canvas={},{},{},{}
state={ticks=0};dialogue_input={direction=0}
local function vec(x,y)return {X=x,Y=y} end
local function geo(x,y,w,h)return {x=x,y=y,w=w,h=h} end
function canvas:GetCachedGeometry()return geo(100,80,1900,1000)end
tree.RootWidget=canvas;root.WidgetTree=tree
local function row(y)
  local r={Topic={},enabled=true}
  function r:IsVisible()return true end
  function r:GetIsEnabled()return self.enabled end
  function r:HasUserFocus(p)assert(p==pc);return self.focus end
  function r:HasUserFocusedDescendants(p)assert(p==pc);return self.child_focus end
  r.AlkRichTextBlock_Choice={IsVisible=r.IsVisible,GetDesiredSize=function()return vec(400,30)end,
    GetCachedGeometry=function()return geo(500,y,450,30)end}
  return r
end
local a,b,stale=row(460),row(500),row(540)
local models={a.Topic,b.Topic}
local selected=a.Topic
local list,requests,scrolls={},0,0
function list:BP_GetSelectedItem()return selected end
function list:GetIndexForItem(t)
  for i,v in ipairs(models)do if v==t then return i-1 end end
  return -1
end
function list:GetItemAt(i)return models[i+1]end
function list:BP_SetSelectedItem(t)assert(t==models[1]);requests=requests+1 end
function list:ScrollIndexIntoView(i)assert(self:GetItemAt(i)==selected);scrolls=scrolls+1 end
root.TopicList=list;root.SubTopicList={}
local offer={sub=false}
menu_pointer.conversation={widget=root,displayed=offer}
local rows={stale,b,a};stale.focus=true
pickup={inventory_bridge=function()return {GetVRInventoryEntries=function(_,l)
  assert(l==list);return rows end}end,ember_asset=function()return {}end}
local made,removed,moves=0,0,0
local image,slot
local statics={SpawnObject=function(_,cls,outer)
  assert(cls and outer==tree);made=made+1
  image={SetVisibility=function(self,v)self.vis=v end,SetBrushFromTexture=function()end,
    SetColorAndOpacity=function(_,c)assert(c.R==1 and c.A==1)end,
    RemoveFromParent=function()removed=removed+1 end}
  return image
end}
function canvas:AddChildToCanvas(i)
  assert(i==image and i.vis==1)
  slot={SetSize=function(self,v)self.size=v end,SetPosition=function(self,v)moves=moves+1;self.pos=v end,
    SetZOrder=function(self,z)self.z=z end}
  return slot
end
local slate={GetLocalSize=function(_,g)return vec(g.w,g.h)end,
  LocalToAbsolute=function(_,g,p)return vec(g.x+p.X,g.y+p.Y)end,
  AbsoluteToLocal=function(_,g,p)return vec(p.X-g.x,p.Y-g.y)end}
uevr={api={find_uobject=function(_,s)return {get_class_default_object=function()
  return s:find('SlateBlueprint',1,true) and slate or statics end}end}}
StructObject={new=function()return {}end}
local function draw()return menu_pointer.highlight_answer(root,list,pc,vec)end
-- No stats panel and no mouse hover or animation. The stock selection is enough.
local index,source=draw()
assert(index==0 and source=='selection' and made==1 and image.vis==3 and slot.z>0)
assert(slot.pos.X+slot.size.X<400 and slot.pos.Y==383 and requests==0)
draw();assert(made==1 and moves==1)
b.child_focus=true;assert(draw()==1 and slot.pos.Y==423 and requests==0)
b.child_focus=false;selected=b.Topic;assert(draw()==1 and moves==2)
-- A selected item scrolled offscreen must not be replaced with the first row.
rows={a};assert(draw()==nil and image.vis==1 and requests==0)
assert(draw()==nil and scrolls==1)
rows={b,a};assert(draw()==1 and image.vis==3)
-- The stock Blueprint passed a generated widget instead of a ConversationTopic.
selected=b;state.ticks=12;draw();assert(image.vis==1 and requests==0)
state.ticks=18;local _,s=draw();assert(s=='requested' and requests==1 and image.vis==1)
state.ticks=26;draw();assert(requests==1)
selected=a.Topic;assert(draw()==0 and image.vis==3)
-- Speech, a different active branch, held confirmation and disabled rows never initialise the selection.
selected=nil;offer={sub=true};menu_pointer.conversation.displayed=offer
for step=1,3 do state.ticks=state.ticks+12;draw()end
offer.sub=false;menu_pointer.conversation.speaking=true;draw()
menu_pointer.conversation.speaking=false;state.trace_a_down=true;draw();state.trace_a_down=false
a.enabled=false;state.ticks=60;draw();assert(requests==1);a.enabled=true
-- Branch transition and pooled entry rebound to an unrelated item.
local sub={};for k,v in pairs(list)do sub[k]=v end;list=sub;root.SubTopicList=list
selected=b.Topic;b.Topic={};assert(draw()==nil and image.vis==1)
selected=a.Topic;assert(draw()==0 and image.vis==3 and made==1)
menu_pointer.highlight_answer(nil,nil,pc,vec);assert(removed==1 and not menu_pointer.answer_marker)
""")
