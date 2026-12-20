from os.path import relpath
from pathlib import Path
from lupa.lua54 import LuaRuntime

build = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().path = relpath(build / 'scripts' / '?.lua')
vm.execute("""
package.path=path..';'..package.path
local i=require('gothic_i18n')
local catalog=require('gothic_ui_strings')
local present=require('gothic_diagnostic_text').text
local lang
i.language=function()return lang end
for _,code in ipairs({'en','ru','de','pl','es'}) do
    lang=code
    for key,row in pairs(catalog) do
        if key:sub(1,5)=='diag_' and key~='diag_detail' and key~='diag_damage_off' then
            local raw=string.format(row.ru,'9.1','2','3','4')
            local expected=string.format(row[lang],'9.1','2','3','4')
            assert(present(raw)==expected,key..': '..present(raw))
        end
    end
    local path='C:/Mods/data/100% test.json'
    assert(present('Ошибка теста локтя: '..path)==string.format(catalog.diag_elbow_error[lang],path))
    assert(present(path)==string.format(catalog.diag_detail[lang],path))
    assert(present('armed')==catalog.diag_armed[lang])
    assert(present('Камера от первого лица включена; Игровой модуль магии загружен')==
        catalog.diag_fp[lang]..'; '..catalog.diag_magic_on[lang])
    assert(present(nil)==nil and present('')=='')
end
""")
main = (build / 'scripts/gothic_vr.lua').read_text('utf-8-sig')
assert "Core.diagnostic_text=require('gothic_diagnostic_text').text" in main
assert "imgui.text(Core.diagnostic_text(walk_input.status))" in main
assert "imgui.text(Core.diagnostic_text(arm_preview.status))" in main
print("PASS: expanded diagnostic menu, five languages, numeric fields, engine details and combined statuses")
