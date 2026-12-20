"""Test delayed main/sub choices, native authority, voice phase, and cleanup."""
from pathlib import Path
from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().mod = lua.execute((scripts/'gothic_conversation.lua').read_text('utf-8'))
lua.execute("""
local pc,pawn={},{}
local enabled=true;local callbacks,pre_callbacks={},{};local cls,topics={},{}
local settings={IsShowSubtitles=function(s)return s.on==true end,SetShowSubtitles=function(s,v)s.on=v end}
local api={find_uobject=function(_,p)
 if p:match('ConversationV2WithUI$') then return cls end
 if p:match('GothicGameUserSettings$') then return {get_class_default_object=function()return {GetGothicGameUserSettings=function()return settings end}end} end
 return topics
end}
local function make(owner)
 local group={IsParticipating=function(_,who)return who==owner end,IsActingTopic=function(s)return s.acting end,
   IsInSubdialog=function(s)return s.sub end}
 local w={IsVisible=function()return true end,IsActivated=function()return true end,GetOwningPlayer=function()return pc end,
   get_full_name=function()return 'Player_UI.WidgetTree.Active' end,TopicList={},SubTopicList={}}
 local function node(item,parent)
   item.visible=true;item.parent=parent
   function item:IsVisible()return self.visible end
   function item:GetParent()return self.parent end
   function item:SetVisibility(v)self.visible=(v~=1 and v~=2)end
   return item
 end
 w.WidgetTree={RootWidget=node({})}
 for _,key in ipairs({'TopicList','SubTopicList'}) do
   local border=node({},w.WidgetTree.RootWidget);w[key..'Container']=border;border.visible=false
   local list=node(w[key],border);list.n=0;list.items={}
   function list:GetNumItems()return self.n end
   function list:GetItemAt(i)return self.items[i+1] end
 end
 local function present(key,t)
   w.calls=(w.calls or 0)+1;w.got=t[1];w[key].items=t;w[key].n=#t
   if not w.stuck then w[key..'Container'].visible=true end
 end
 function w:ShowTopicSelection(t)present('TopicList',t)end
 function w:ShowSubTopicSelection(t)present('SubTopicList',t)end
 function w:NotifyUserRequestedSkip() self.skips=(self.skips or 0)+1 end
 return {get_outer=function()return owner end,is_a=function(_,c)return c==cls end,ConversationGroup=group,PlayerConversationWidget=w},group,w
end
local a,g,w=make(pawn);local other=make({});local alive=function(o)return type(o)=='table' and not o.dead end
function cls:get_objects_matching()return {other,a}end
function cls:find_function(name)
 return {get_function_flags=function()return bad and 0x04080401 or 0x01020cc0 end,
  get_child_properties=function()return {get_fname=function()return {to_string=function()return 'AvailableTopics'end}end,
   get_class=function()return {get_name=function()return 'ArrayProperty'end}end}end,
  hook_ptr=function(_,pre,post)assert(not (pre and post));pre_callbacks[name]=pre;callbacks[name]=pre or post end}
end
local m=mod.new(api,alive,function()return pawn end,function()return enabled end,function(data)report=data end)
m.install()
local function fire(key,owner,args)callbacks[key](nil,owner,args)end
local function topic(group)
 return {is_a=function(_,c)return c==topics end,GetCurrentConversationGroup=function()return group end}
end
local line=topic(g)
local a2,g2,w2=make(pawn)
local function tick(dt) m.tick(pawn,pc,dt,g.acting or false,true) end
m.prepare(pawn,.1)
assert(settings.on and m.session==nil) -- already enabled when the first guard line is emitted
assert(pre_callbacks.ClientShowConversationUI and pre_callbacks.ServerRequestStartActingTopic and not pre_callbacks.ClientShowChoiceUI)
g.acting=true;fire('ClientShowConversationUI',a,{});tick(.2)
assert(settings.on and report.stock_subtitles==false and report.effective_subtitles and m.widget==w and m.can_skip and not w.skips)
m.skip=w;tick(.1);assert(w.skips==1);tick(.1);assert(w.skips==1)
g.acting=false
local offered={line}
fire('ClientShowChoiceUI',a,{AvailableTopics=offered});offered[1]=nil
tick(.1);assert(w.TopicList.n==0);tick(.3);assert(w.TopicList.n==1 and w.got==line)
tick(.1);assert(not m.offer)
w.TopicList.n=0;tick(.5);assert(w.TopicList.n==0) -- only one redelivery
fire('ClientShowChoiceUI',a,{AvailableTopics={line}})
w.TopicList.n=1;tick(.05);assert(not m.offer) -- stock delivery succeeded before the fallback
w.TopicList.n=0;tick(.6);assert(w.TopicList.n==0) -- no replay after leaving healthy choices
-- Selected/open signal precedes Gothic's nested call publishing the next offer.
fire('ServerRequestStartActingTopic',a,{})
fire('ClientShowChoiceUI',a,{AvailableTopics={line}})
fire('ClientHandleParticipantSpeaking',a,{})
m.tick(pawn,pc,.4,true,true);assert(w.TopicList.n==0 and report.speaking and m.offer)
fire('ClientHandleParticipantFinishedSpeaking',a,{})
m.tick(pawn,pc,.4,true,true) -- ASC keeps Acting while live group has finished speaking
assert(w.TopicList.n==1 and w.got==line and not m.can_skip)
m.tick(pawn,pc,.1,true,true);w.TopicList.n=0
m.tick(pawn,pc,1,true,true);assert(w.TopicList.n==0) -- a lingering tag alone never invents choices
fire('ClientShowSubChoiceUI',a,{AvailableTopics={line}});g.sub=true
tick(.4);assert(w.SubTopicList.n==1 and report.subdialog)
fire('ServerRequestStartActingSubTopic',a,{});tick(.4);assert(not m.offer)
g.sub=false;fire('ClientShowChoiceUI',a,{AvailableTopics={line}})
a.ConversationGroup=g2;a.PlayerConversationWidget=w2;tick(.4);assert(not m.offer and w2.TopicList.n==0)
fire('ClientShowChoiceUI',other,{AvailableTopics={line}});assert(m.ability==a)
m.finish();assert(settings.on and not m.session and not m.offer)
m.close();assert(not settings.on and not m.offer and not m.widget)
bad=true;local alt=mod.new(api,alive,function()return pawn end,function()return true end,function()end)
alt.install();fire('ClientShowChoiceUI',a,{AvailableTopics={line}})
assert(alt.offer and not alt.offer.topics)
w2.TopicList.n=1;w2.TopicList.items={line};alt.tick(pawn,pc,.5,true,true)
assert(not w2.calls and not w2.TopicListContainer.visible) -- untyped call cannot present old-group rows

-- Reused miner widget: both lists retain rows when StartedActingTopic hides their borders.
a.ConversationGroup=g;a.PlayerConversationWidget=w;bad=false
local main={line,topic(g),topic(g)};local nested={topic(g),topic(g)}
w.TopicList.items=main;w.TopicList.n=3;w.SubTopicList.items=nested;w.SubTopicList.n=2
w.TopicListContainer.visible=false;w.SubTopicListContainer.visible=false;w.stuck=true
local flow=mod.new(api,alive,function()return pawn end,function()return enabled end,function(d)report=d end)
flow.install();local base=w.calls
fire('ClientShowChoiceUI',a,{AvailableTopics=main})
flow.tick(pawn,pc,.1,true,true);assert(w.calls==base)
flow.tick(pawn,pc,.3,true,true);assert(w.calls==base+1 and w.got==main[1])
flow.tick(pawn,pc,.4,true,true)
assert(w.TopicListContainer.visible and not w.SubTopicListContainer.visible and report.recovery=='revealed')
for i=1,10 do flow.tick(pawn,pc,.2,true,true) end
assert(w.calls==base+1 and report.displayed)
fire('ServerRequestStartActingTopic',a,{})
w.TopicListContainer.visible=false;flow.tick(pawn,pc,1,true,true)
assert(w.calls==base+1 and not w.TopicListContainer.visible)
g.sub=true;fire('ClientShowSubChoiceUI',a,{AvailableTopics=nested})
flow.tick(pawn,pc,.5,true,false);assert(w.calls==base+1)
flow.tick(pawn,pc,.4,true,true);flow.tick(pawn,pc,.4,true,true)
assert(w.SubTopicListContainer.visible and not w.TopicListContainer.visible and w.got==nested[1])
g.sub=false;flow.finish();w.SubTopicListContainer.visible=false
w.TopicList.items={topic(g2),main[2],main[3]}
flow.tick(pawn,pc,.6,true,true)
assert(not flow.offer and w.calls==base+2 and not w.TopicListContainer.visible)
w.TopicList.items=main;flow.tick(pawn,pc,.6,true,true);flow.tick(pawn,pc,.5,true,true)
assert(w.calls==base+3 and w.TopicListContainer.visible)
fire('ClientShowChoiceUI',a,{AvailableTopics={}})
w.TopicListContainer.visible=false;flow.tick(pawn,pc,.9,true,true)
assert(w.calls==base+3 and not w.TopicListContainer.visible)
-- A different HUD layer can hide the parent. Never force this layer or its list visible.
w.TopicList.visible=false;fire('ClientShowChoiceUI',a,{AvailableTopics=main})
flow.tick(pawn,pc,.4,true,true);flow.tick(pawn,pc,.4,true,true)
assert(w.calls==base+4 and not w.TopicList.visible and not w.TopicListContainer.visible)
assert(report.branch_visibility=='hidden_list')
fire('ServerRequestStartActingTopic',a,{})
-- Visible rows left by the previous NPC cannot acknowledge a fresh offer.
w.TopicList.visible=true;w.TopicListContainer.visible=true;w.TopicList.items={topic(g2),main[2],main[3]}
fire('ClientShowChoiceUI',a,{AvailableTopics=main})
flow.tick(pawn,pc,.1,true,true);assert(flow.offer and not report.displayed)
flow.tick(pawn,pc,.3,true,true);flow.tick(pawn,pc,.1,true,true)
assert(w.calls==base+5 and w.TopicList:GetItemAt(0)==main[1] and report.displayed)
""")

source=(scripts/'gothic_vr.lua').read_text('utf-8')
head=source.index('            local raw_a=',source.index('local g=packet.Gamepad or packet.gamepad'))
tail=source.index('            local dialogue=',head)
lua.execute("function packet(g) "+source[head:tail]+"end")
lua.execute("""
local w={};menu_pointer={conversation={can_skip=false,widget=w}}
state={};cfg={enabled=true};wheel={};dialogue_input={}
local g={wButtons=4096};packet(g);assert(g.wButtons==4096)
dialogue_input.active=true;menu_pointer.conversation.can_skip=true
packet(g);assert(g.wButtons==4096 and not menu_pointer.conversation.skip) -- opening A still held
g.wButtons=0;packet(g);g.wButtons=4096;packet(g);assert(g.wButtons==0 and menu_pointer.conversation.skip==w)
menu_pointer.conversation.can_skip=false;g.wButtons=4096;packet(g);assert(g.wButtons==0) -- no cross-frame selection
g.wButtons=0;packet(g);g.wButtons=4096;packet(g);assert(g.wButtons==4096) -- fresh A selects a real option
""")
