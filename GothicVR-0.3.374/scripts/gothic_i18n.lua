-- Read Gothic's text language on the game thread. Audio and regional formatting
-- are independent settings. Previously mounted widgets may request the cached value.
local I = {}
local menus = require('gothic_ui_strings')
local overlay = require('gothic_overlay_strings')
local supported = {en=true,ru=true,de=true,pl=true,es=true}
local current, next_read = 'en', -1
local library

function I.normalize(tag)
    if type(tag) ~= 'string' then return 'en' end
    local primary = tag:lower():match('^%s*([a-z]+)')
    return supported[primary] and primary or 'en'
end

function I.refresh(api, now)
    if now < next_read then return current end
    next_read = now + 0.5
    local ok, tag = pcall(function()
        if not library then
            local cls = api:find_uobject('Class /Script/Engine.KismetInternationalizationLibrary')
            if cls then library = cls:get_class_default_object() end
        end
        if not library then return end
        local value = library:GetCurrentLanguage()
        if type(value) == 'string' then return value end
        if value then return value:to_string() end
    end)
    if ok and type(tag)=='string' and tag:match('%a') then
        current = I.normalize(tag)
    else
        library = nil
    end
    return current
end

function I.language() return current end

function I.text(key, lang)
    local row = menus[key] or overlay[key]
    if not row then return key end
    return row[lang or current] or row.en
end

-- Each UEVR Lua state binds once, including the independent cursor-recovery UI.
local bound = false
function I.bind(runtime)
    if bound or not runtime or not runtime.sdk then return end
    local callbacks = runtime.sdk.callbacks
    if callbacks and callbacks.on_post_engine_tick then
        callbacks.on_post_engine_tick(function() I.refresh(runtime.api, os.clock()) end)
        bound = true
    end
end

-- Basic Latin, accented and Polish letters, Cyrillic and general punctuation.
I.glyphs = {0x20,0x017F,0x0400,0x052F,0x2000,0x206F,0x2190,0x2193,0}
return I
