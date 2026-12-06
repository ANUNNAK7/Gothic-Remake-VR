"""Check both private and portable UI paths with the actual Lua 5.4 catalogs."""
from pathlib import Path
import re
import sys
from lupa.lua54 import LuaRuntime

version = Path(__file__).resolve().parents[1]
scripts = version / "scripts"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().script_dir = scripts.as_posix()
lua.execute("package.path=script_dir..'/?.lua;'..package.path")
lua.execute("""
local I=require('gothic_i18n')
local menus=require('gothic_ui_strings')
local controls=require('gothic_overlay_strings')
local count=0
for _,catalog in ipairs({menus,controls}) do
    for key,row in pairs(catalog) do
        assert(not (menus[key] and controls[key]),key)
        for _,lang in ipairs({'en','ru','de','pl','es'}) do
            assert(type(row[lang])=='string' and row[lang]~='', key..'/'..lang)
            assert(I.text(key,lang)==row[lang])
            local function formats(s)
                local out={}
                for fmt in s:gmatch('%%[+.%d]*[dfsi%%]') do out[#out+1]=fmt end
                return table.concat(out,'/')
            end
            assert(formats(row.en)==formats(row[lang]),key..' format')
        end
        count=count+1
    end
end
assert(count>150)
local tag, calls='pl_PL',0
local api={find_uobject=function(_,path)
    assert(path=='Class /Script/Engine.KismetInternationalizationLibrary')
    return {get_class_default_object=function()
        return {GetCurrentLanguage=function()
            calls=calls+1
            if tag==false then error('unavailable') end
            return tag
        end}
    end}
end}
local ticks={}
local runtime={api=api,sdk={callbacks={on_post_engine_tick=function(f) ticks[#ticks+1]=f end}}}
I.bind(runtime);I.bind(runtime);assert(#ticks==1)
assert(I.refresh(api,0)=='pl' and calls==1)
tag='ES-419';assert(I.refresh(api,.2)=='pl' and calls==1)
assert(I.refresh(api,.5)=='es' and calls==2)
tag=false;assert(I.refresh(api,1)=='es')
tag={to_string=function()return 'DE-de' end};assert(I.refresh(api,1.5)=='de')
tag='fr-CA';assert(I.refresh(api,2)=='en')
for _,s in ipairs({'ą','Ę','Ł','ź','ż','ä','ß','ñ','ё','Я','…'}) do
    local point=utf8.codepoint(s);local found=false
    for i=1,#I.glyphs-1,2 do
        if point>=I.glyphs[i] and point<=I.glyphs[i+1] then found=true;break end
    end
    assert(found,s)
end
available_languages=count
""")
# Reject accidentally exposed translation keys in literal UI calls.
key_known=lua.eval("function(k) return (require('gothic_ui_strings')[k] or require('gothic_overlay_strings')[k])~=nil end")
for file in scripts.glob('*.lua'):
    keys=re.findall(r"(?:\b(?:I|i18n|Core\.i18n)\.text|\btr|(?<![.\w])t)\(\s*['\"]([a-z][a-z_0-9]*)['\"](?=\s*[,\)])",file.read_text('utf8'))
    for key in keys:
        assert key_known(key), f'{file.name}: missing {key}'
sys.path.insert(0,str(version.parent/'installer'))
from public_menu import public_lua
for name in ['gothic_vr.lua','gothic_vr_performance.lua']:
    game = public_lua(name,(scripts/name).read_bytes()).decode('utf8')
    lua.execute('assert(load(...))',game)
    if name=='gothic_vr.lua':
        assert "Core.i18n.text('enable_vr')" in game
        assert "pickup.vr_controls.draw(Core.i18n.language()" in game
        assert "overlay_advanced" not in game
        start=game.index('cb.on_draw_ui(function()')
        end=game.index('pickup.settings_file=',start)
        lua.execute("""
            Core={i18n=require('gothic_i18n'),load_ui_font=function()end}
            cfg={enabled=true};state={runtime_ready=true,hmd_active=true}
            cb={on_draw_ui=function(fn) draw_portable=fn end}
            imgui={checkbox=function(text,value)portable_label=text;return false,value end}
            pickup={vr_controls={draw=function(lang,ready) model_lang=lang;assert(ready) end}}
        """)
        lua.execute(game[start:end])
        lua.execute("""
            local api={find_uobject=function()return {get_class_default_object=function()
                return {GetCurrentLanguage=function()return portable_tag end}
            end}end}
            -- The preceding reader deliberately cached another engine object.
            -- Use a fresh module to model a newly launched portable installation.
            package.loaded.gothic_i18n=nil;Core.i18n=require('gothic_i18n')
            for i,tag in ipairs({'en','ru','de','pl','es'}) do
                portable_tag=tag;Core.i18n.refresh(api,i)
                draw_portable()
                assert(portable_label==Core.i18n.text('enable_vr',tag) and model_lang==tag)
            end
        """)

# The separate cursor control must change both its button and a pending status
# when the game changes language, even before a custom UI font has loaded.
lua.execute("""
local I=require('gothic_i18n')
local tag='de'
local api={find_uobject=function()
    return {get_class_default_object=function() return {
        GetCurrentLanguage=function()return tag end} end}
end,dispatch_custom_event=function(_,event,t) assert(event=='GothicVR.RestartMenuCursor');token=t end}
-- A fresh Lua state for the cursor owns its own engine-tick subscription.
package.loaded.gothic_i18n=nil
uevr={api=api,sdk={callbacks={
    on_post_engine_tick=function(fn) tick=fn end,
    on_draw_ui=function(fn) draw=fn end}}}
local now=1;os.clock=function()return now end
local clicked=false
imgui={load_font=function() return nil end,
    button=function(name)button=name;return clicked end,text=function(s)status=s end}
json={load_file=function() if replied then return {token=token,ready=true} end end}
require('gothic_cursor_recovery')
tick();clicked=true;draw();clicked=false
assert(button=='Menüzeiger neu starten' and status=='Neustart…' and token)
now=2;tag='pl-PL';tick();draw();assert(status=='Ponowne uruchamianie…')
now=3;tag='es';replied=true;tick();draw()
assert(status=='Cursor listo. Cierra el menú de UEVR.' and button=='Reiniciar el cursor del menú')
""")
print('PASS: five explicit translations for',lua.globals().available_languages,'keys, culture changes, glyphs, portable entry and cursor recovery')
