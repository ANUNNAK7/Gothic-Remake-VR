-- This control is part of the UEVR overlay and also works with GothicVR disabled.
local I=require('gothic_i18n')
I.bind(uevr)
local callbacks = uevr.sdk.callbacks
local font, attempted, token, started, next_check, message
local clicks = 0
callbacks.on_draw_ui(function()
    if not attempted then
        attempted = true
        local ok, result = pcall(imgui.load_font, 'gothicvr-arial.ttf', 20, I.glyphs)
        if ok then font = result end
    end
    if font then imgui.push_font(font) end
    local now = os.clock()
    if imgui.button(I.text('cursor_restart')) and not token then
        clicks = clicks + 1
        token = string.format('%d-%d-%d', os.time and os.time() or 0, math.floor(now * 1000), clicks)
        started, next_check = now, now
        message = 'cursor_restarting'
        local ok = pcall(function() uevr.api:dispatch_custom_event('GothicVR.RestartMenuCursor', token) end)
        if not ok then token = nil; message = 'cursor_unavailable' end
    end
    if token and now >= next_check then
        next_check = now + 0.25
        local ok, reply = pcall(json.load_file, 'gothic_vr_cursor_repair.json')
        if ok and type(reply) == 'table' and reply.token == token then
            token = nil
            if reply.ready then
                message = 'cursor_ready'
            else
                message = 'cursor_failed'
            end
        elseif now - started >= 20 then
            token = nil
            message = 'cursor_timeout'
        end
    end
    if message then imgui.text(I.text(message)) end
    if font then imgui.pop_font() end
end)
