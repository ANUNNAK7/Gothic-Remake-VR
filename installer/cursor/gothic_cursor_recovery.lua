-- This control is part of the UEVR overlay and also works with GothicVR disabled.
local callbacks = uevr.sdk.callbacks
local font, attempted, token, started, next_check, message
local clicks = 0
callbacks.on_draw_ui(function()
    if not attempted then
        attempted = true
        local ok, result = pcall(imgui.load_font, 'gothicvr-arial.ttf', 20, {0x20, 0xFF, 0x400, 0x52F, 0})
        if ok then font = result end
    end
    if font then imgui.push_font(font) end
    local function label(ru, en) return font and ru or en end
    local now = os.clock()
    if imgui.button(label('Перезапустить курсор', 'Restart menu cursor')) and not token then
        clicks = clicks + 1
        token = string.format('%d-%d-%d', os.time and os.time() or 0, math.floor(now * 1000), clicks)
        started, next_check = now, now
        message = label('Перезапуск…', 'Restarting…')
        local ok = pcall(function() uevr.api:dispatch_custom_event('GothicVR.RestartMenuCursor', token) end)
        if not ok then token = nil; message = label('Модуль курсора недоступен.', 'Cursor module is unavailable.') end
    end
    if token and now >= next_check then
        next_check = now + 0.25
        local ok, reply = pcall(json.load_file, 'gothic_vr_cursor_repair.json')
        if ok and type(reply) == 'table' and reply.token == token then
            token = nil
            if reply.ready then
                message = label('Курсор готов. Закройте меню UEVR.', 'Cursor ready. Close the UEVR overlay.')
            else
                message = label('Не удалось запустить помощник мыши.', 'Could not start the mouse helper.')
            end
        elseif now - started >= 20 then
            token = nil
            message = label('Нет ответа. Проверьте модуль GothicVRCursor в PluginLoader.', 'No response. Check GothicVRCursor in PluginLoader.')
        end
    end
    if message then imgui.text(message) end
    if font then imgui.pop_font() end
end)
