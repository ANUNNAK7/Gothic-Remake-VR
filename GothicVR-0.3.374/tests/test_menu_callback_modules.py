"""UEVR removes its profile search path between script bootstrap and gameplay ticks."""
from pathlib import Path
import os

from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
source = (scripts / 'gothic_vr.lua').read_text('utf-8')
lua = LuaRuntime(unpack_returned_tuples=True)
os.chdir(scripts.parent)
lua.globals().profile = 'scripts/?.lua'
lua.execute("""
package.path=profile
live=function(obj)return obj~=nil end;engine_vec=function()return {} end
tracker={};pawn={Mesh={}};stable_body={ready=true,tracker=tracker}
cfg={enabled=true};state={ticks=1,hmd_active=true};dialogue_input={active=true}
json={load_file=function()return {clips={{file='line.wav',seconds=.838}}}end,dump_file=function(path,r) reports[path]=r end}
reports={};calls=0;tag=true;visible=false
menu_pointer={native_dialogue=function(who)assert(who==pawn);return tag end,conversation_shown=function()return visible end}
local lib,event={},{};uevr={api={find_uobject=function(_,path)
 if path=='FMODEvent /Game/FMOD/Events/VO/VO_UI.VO_UI' then return event end
 return {get_class_default_object=function()return lib end} end}}
function lib:PlayEventAttached(ev,component,socket)
 assert(ev==event and component==pawn.Mesh and socket=='None')
 return {SetProgrammerSoundName=function(_,p)assert(p=='GothicVRVoices/line.wav')end,
  Play=function(s)s.playing=true;calls=calls+1 end,SetVolume=function(s,v)assert(s.playing and v==.5)end,IsPlaying=function(s)return s.playing end,
  Stop=function(s)s.playing=false end}
end
pickup={inventory_bridge=function()return {GetVRInventoryEntries=function()return {} end} end}
""")
lua.execute(source[source.index('-- UEVR temporarily extends package.path'):source.index('function pickup.voice_diagnostic(')])
lua.execute("""
assert(menu_pointer.stock_icons and pickup.dialogue_voice)
package.path='';package.cpath='';package.loaded.gothic_understood=nil;package.loaded.gothic_inventory_icons=nil
local screen={TileView_Items={IsVisible=function()return true end}}
menu_pointer.stock_icons(screen,0,false);menu_pointer.stock_icons(screen,.6,false)
assert(reports['gothic_vr_inventory_icons.json'].pass==1)
function result()return reports['gothic_vr_understood_playback.json'].stage end
pickup.say_understood(pawn);assert(result()=='started' and calls==1)
pickup.say_understood(pawn);assert(result()=='already_playing' and calls==1)
pickup.dialogue_voice:leave(pawn);tag=false;pickup.say_understood(pawn);assert(result()=='outside_dialogue')
for _,flag in ipairs({'blocking','overlay','trading'}) do
 menu_pointer[flag]=true;tag=true;visible=true;pickup.say_understood(pawn)
 assert(result()=='outside_dialogue');menu_pointer[flag]=false
end
tag=false;visible=true;pickup.say_understood(pawn);assert(result()=='started' and calls==2)
""")
