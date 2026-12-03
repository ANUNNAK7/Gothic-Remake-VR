from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().label = lua.execute((root / 'scripts/gothic_target_label.lua').read_text(encoding='utf-8'))
lua.execute("""
local log={};local function v(x,y,z) return {X=x,Y=y,Z=z} end
local function text(value)
 return {name=value,a=.8,GetRenderOpacity=function(w)return w.a end,SetRenderOpacity=function(w,a)w.a=a end}
end
local native=text('Лесная ягода'); local npcName=text('Диего'); local bubble=text('Эй!');local classicName=text('Лесная ягода')
local function yes() return true end
local row,otherRow=text('primary'),text('secondary')
row.a=.51;otherRow.a=.37
local ui={Text_CharacterName=native,HorizontalBox_Action1=row,HorizontalBox_Action2=otherRow,IsVisible=yes,
 GetOwningPlayer=function(s)return pc end}
local own={Text_CharacterName=text('never mask own copy'),GetOwningPlayer=ui.GetOwningPlayer}
local foreign={Text_CharacterName=text('other player'),GetOwningPlayer=function() return {} end}
local classic={WidgetTree={RootWidget={GetChildAt=function(_,i) if i==0 then return classicName end end}},
 GetOwningPlayer=ui.GetOwningPlayer}
pc={}; local dest=text('')
local actor={p=v(120,15,40),K2_GetActorLocation=function(s)return s.p end, K2_GetComponentsByClass=function()return {} end,
 GetActorBounds=function(s,c,o,e) o.result=s.p;e.result=v(4,4,5) end}
local npcAction=text('action without NPC name')
local npcRow,npcAlt=text('conversation'),text('second action')
local heart=text('health')
local npcPrompt={Text_CharacterName=npcAction,HorizontalBox_Action1=npcRow,HorizontalBox_Action2=npcAlt}
local npc={p=v(30,50,80),K2_GetActorLocation=actor.K2_GetActorLocation,GetActorBounds=actor.GetActorBounds,
 Mesh={DoesSocketExist=function()return true end,GetSocketLocation=function()return v(30,50,155) end}}
function npc:K2_GetComponentsByClass(c)
 if c=='Class /Script/G1R.NPCHealthBarComponent' then
  return {{GetWidget=function()return {Text_CharacterName=npcName,ObjectInteraction=npcPrompt,Health=heart,Speech=bubble} end}}
 end
 return {}
end
local api={find_uobject=function(_,k)
 if k:find('W_ObjectInteraction') then return {get_objects_matching=function()return {own,foreign,ui} end} end
 if k:find('W_DisplayName_GothicFont') then return {get_objects_matching=function()return {classic} end} end
 return k
end}
local m=label.new(api,function(w)return type(w)=='table' end,v,nil,function(w)return true end)
m.component={GetRenderTarget=function()return log.texture end,RequestRenderUpdate=function()end,SetVisibility=function(_,s) log.shown=s end,
 K2_SetWorldLocationAndRotation=function(_,p,r)log.pos=p;log.rotation=r end}
m.output=dest;m.widget=own;m.km={FindLookAtRotation=function(_,p,eye)return eye end}
local a=actor;local eye={x=0,y=0,z=160}
local gaze={focus=function()return a,eye end}
local runtime={QueueFocusName=function(s,gen,t,out)s.gen=gen;s.t=t;s.sources={} end,
 QueueFocusSource=function(s,gen,n)assert(gen==s.gen);s.sources[#s.sources+1]=n end}
local function tick(dt)m.tick({},pc,runtime,gaze,dt or .02)end
local function reply(mask,can)runtime.FocusDuplicateMask=mask;runtime.FocusCanInteract=can;runtime.FocusNameResult=runtime.gen;tick()end
tick(); assert(runtime.t==actor and runtime.sources[1]==native and runtime.sources[2]==classicName and #runtime.sources==2)
assert(not log.shown and native.a==.8)
reply(3,true)
assert(log.shown and native.a==.8 and row.a==.51 and otherRow.a==.37)
log.texture={};tick(.21);reply(3,true)
assert(log.shown and log.pos.X==120 and log.pos.Z==69 and native.a==0 and classicName.a==0 and bubble.a==.8)
assert(row.a==0 and otherRow.a==0 and foreign.Text_CharacterName.a==.8)
native.a=.65;row.a=.43;tick(.21);reply(3,true);assert(native.a==0 and row.a==0)
tick(.21);reply(3,false);assert(row.a==0 and otherRow.a==0 and native.a==0)
tick(.21);reply(2,false);assert(native.a==.65 and row.a==.43 and otherRow.a==.37 and classicName.a==0)
eye.x=70;tick();assert(log.pos.X==120 and log.pos.Z==69 and log.rotation.X==70)
actor.p.X=140;tick();assert(log.pos.X==140)
a=npc;tick();assert(native.a==.65 and classicName.a==.8 and not log.shown and runtime.t==npc and runtime.sources[3]==npcName)
assert(runtime.sources[4]==npcAction)
reply(4,true);assert(npcName.a==0 and native.a==.65 and log.pos.Z==195)
assert(npcRow.a==0 and npcAlt.a==0 and npcAction.a==.8 and heart.a==.8 and bubble.a==.8)
m.clear(true,false);assert(npcName.a==.8 and npcRow.a==.8 and npcAlt.a==.8 and bubble.a==.8 and not log.shown)
a=nil;local last=runtime.gen;for _=1,40 do tick(.015) end;assert(runtime.gen==last)
""")
lua.execute("""
local function ignore() end
local function node(kids)
 return {GetChildAt=function(_,i)return kids and kids[i+1] end,RemoveFromParent=ignore,ClearChildren=function(s)s.parts={} end,
  SetVisibility=function(s,v)s.visibility=v end,SetJustification=ignore,
  AddChildToHorizontalBox=function(s,w)s.parts=s.parts or {};s.parts[#s.parts+1]=w
   return {SetSize=ignore,SetPadding=ignore,SetHorizontalAlignment=ignore,SetVerticalAlignment=ignore} end}
end
local name=node();local glyph1,glyph2=node(),node()
local function action(glyph)return node({node(),node({node({node(),node(),glyph})})}) end
local action1,action2=action(glyph1),action(glyph2)
local box=node({node({action1,action2}),name});local w=node();w.WidgetTree={RootWidget=box}
local bp={get_objects_matching=function()return {} end};local loaded_font={}
local api={find_uobject=function(_,path)
 if path:find('WidgetBlueprintGeneratedClass') then return bp end
 assert(not path:find('Texture2D',1,true),'name-only label requested an icon')
 if path:find('Font /Game/UI/Fonts/NotoSerif-Regular_Font',1,true) then return loaded_font end
 return {get_class_default_object=function()return {Create=function()return w end}end}
end}
StructObject={new=function()return {} end}
local c={SetWidgetSpace=ignore,SetDrawSize=ignore,SetCastShadow=ignore,SetManuallyRedraw=ignore,SetWidget=ignore,
 SetWorldScale3D=ignore,SetHiddenInGame=ignore}
local m=label.new(api,function(o)return type(o)=='table'end,function(...)return {...}end,
 function()return c end,function()return true end)
local a={K2_GetActorLocation=function()return {} end,K2_GetComponentsByClass=function()return {} end}
local runtime={QueueFocusName=function(_,n,target,out,font)assert(out==name and font==loaded_font)end}
m.tick({},{},runtime,{focus=function()return a,{x=1,y=1,z=1} end},.02)
assert(m.widget==w and m.output==name and #box.parts==1 and box.parts[1]==name)
""")
native = (root/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
assert 'Interaction.DisplayName()' in native and 'FocusNameOutput.SetText(DisplayLabel)' in native
assert 'if (FocusNameRequest != 0) ResolveFocusName();' in native
assert 'FocusNameOutput.Font' in native and 'OutlineSettings.OutlineColor = FLinearColor::Black' in native
print('PASS: name-only world label, both matching action rows masked, NPC speech/health isolation and exact opacity restoration')
