from pathlib import Path
import sys
sys.path.insert(0, str(Path('work/python-deps').resolve()))
from lupa import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute('debug=nil')  # UEVR может не открывать библиотеку debug.
source = (Path(__file__).resolve().parents[1] / 'scripts' / 'gothic_vr.lua').read_text(encoding='utf-8')
core = lua.execute(source)
v = lambda x,y,z: lua.table_from(dict(x=x,y=y,z=z))
assert core.distance(v(0,0,0),v(3,4,0)) == 5
assert core.speed(v(0,0,0),None,0.01) == 0
assert core.speed(v(1,0,0),v(0,0,0),0.01) == 0
assert core.speed(v(0.1,0,0),v(0,0,0),0.2) == 0
assert abs(core.speed(v(0.02,0,0),v(0,0,0),0.01)-2) < 1e-8
assert core.relative(v(5,7,9),v(4,6,8)).x == 1

lua.execute('''
callbacks={}
test_mesh={bOwnerNoSee=false,bHiddenInGame=false,
 SetOwnerNoSee=function(self,value) self.bOwnerNoSee=value end,
 SetHiddenInGame=function(self,value) self.bHiddenInGame=value end}
local register=function(name) return function(fn) callbacks[name]=fn end end
local world={}
local level={get_outer=function() return world end}
local pawn={BaseEyeHeight=64,Mesh=test_mesh,get_outer=function() return level end,
 K2_GetActorLocation=function() return {x=100,y=200,z=300} end,
 get_full_name=function() return 'TestPawn' end,
 K2_GetComponentsByClass=function() return {test_mesh} end}
local controller={GetControlRotation=function() return {Yaw=90} end,
 GetViewTarget=function() return current_view_target end,
 SetViewTargetWithBlend=function(_,target) current_view_target=target end,
 get_full_name=function() return 'TestController' end}
active=true; available=true; enable_request=false; texts={}
uevr={sdk={callbacks={
 on_post_engine_tick=register('tick'),
 on_early_calculate_stereo_view_offset=register('view'),
 on_draw_ui=register('ui'),on_script_reset=register('reset')}},
 params={vr={is_runtime_ready=function() return true end,
 is_hmd_active=function() return active end,
 get_hmd_index=function() return 0 end,
 get_left_controller_index=function() return 1 end,
 get_right_controller_index=function() return 2 end,
 get_pose=function(index,p,q) p.x=index*0.2;p.y=0;p.z=0 end}},
 api={find_uobject=function() return {} end,get_player_controller=function() return controller end,
 get_local_pawn=function() if available then return pawn end end}}
UEVR_UObjectHook={activate=function() end,exists=function() return true end}
UEVR_Vector3f={new=function() return {} end}
UEVR_Quaternionf={new=function() return {} end}
imgui={load_font=function() return nil end,text=function(t) texts[#texts+1]=t end,
 checkbox=function(label,value)
 if label=='Вид от первого лица (экспериментальный)' then return enable_request,enable_request or value end
 return false,value end,
 slider_float=function(label,value) return false,value end,button=function() return false end}
''')
lua.execute(source)
lua.execute('''
-- The user has selected Russian in-game. The engine tick supplies the language
-- before opening the overlay, including when a custom font is unavailable.
local lang_api={find_uobject=function()return {get_class_default_object=function()
    return {GetCurrentLanguage=function()return 'ru-RU' end}
end} end}
require('gothic_i18n').refresh(lang_api,0)
local function render() local p={x=1,y=2,z=3};local r={Pitch=4,Yaw=5,Roll=6};
 callbacks.view(nil,0,100,p,r);return p,r end
callbacks.tick(nil,0.01)
local p,r=render();assert(p.x==1 and p.y==2 and p.z==3) -- default off
local oldbutton=imgui.button;imgui.button=function(label) return label=='Дополнительные настройки и диагностика' end;callbacks.ui();imgui.button=oldbutton
enable_request=true;callbacks.ui();enable_request=false
callbacks.tick(nil,0.01);assert(test_mesh.bOwnerNoSee==true)
local original_view={}
current_view_target=original_view
callbacks.tick(nil,0.01);assert(current_view_target~=original_view)
assert(test_mesh.bHiddenInGame==true)
test_mesh.bOwnerNoSee=false;test_mesh.bHiddenInGame=false
callbacks.tick(nil,0.01)
assert(test_mesh.bOwnerNoSee and test_mesh.bHiddenInGame) -- dialogue resets flags
p,r=render();assert(math.abs(p.x-100)<0.001 and p.y==208 and p.z==369)
assert(r.Pitch==0 and r.Yaw==90 and r.Roll==0)
available=false;callbacks.tick(nil,0.01)
assert(current_view_target~=original_view) -- no call into outgoing controller
assert(test_mesh.bOwnerNoSee and test_mesh.bHiddenInGame)
p=render();assert(p.x==1 and p.y==2 and p.z==3) -- load transition clears cache
available=true;active=false;callbacks.tick(nil,0.01)
p=render();assert(p.x==1) -- removed headset
active=true;callbacks.tick(nil,0.01);callbacks.reset()
p=render();assert(p.x==1) -- script reset

enable_request=true;callbacks.ui();enable_request=false
local camera={AlphaFadePercentage=80,AlphaFadeRadius=0.9,
 HideCharacterAroundCameraExtent={x=45,y=45,z=20},
 get_full_name=function() return 'ConversationCameraConfigured /Game/Test.Camera' end}
local npc={get_full_name=function() return 'GothicCharacter /Game/Test.NPC' end}
uevr.types={FUObjectArray={get=function() return {
 get_object_count=function() return 2 end,
 get_object=function(_,i) if i==0 then return camera else return npc end end} end}}
imgui.button=function(label) return label:find('Проверить отключение',1,true)~=nil end
callbacks.ui();imgui.button=function() return false end
callbacks.tick(nil,0.01)
assert(camera.AlphaFadePercentage==0 and camera.AlphaFadeRadius==0)
assert(camera.HideCharacterAroundCameraExtent.x==0)
assert(npc.AlphaFadePercentage==nil) -- NPC never modified
callbacks.reset()
assert(camera.AlphaFadePercentage==80 and camera.AlphaFadeRadius==0.9)
assert(camera.HideCharacterAroundCameraExtent.x==45)
''')
print('PASS: Lua syntax; motion math; tracking-jump rejection; camera default off; eye offset; loading/headset/reset fallback.')
