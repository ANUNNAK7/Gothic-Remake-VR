-- Portable ImGui entry point. The pause menu and this panel share one settings model.
cb.on_draw_ui(function()
    if not font_attempted then
        font_attempted=true
        local ok,result=pcall(imgui.load_font,'gothicvr-arial.ttf',20,{0x20,0xFF,0x400,0x52F,0})
        if ok then font=result end
    end
    if font then imgui.push_font(font) end
    local function label(ru,en) return font and ru or en end

    local changed,value=imgui.checkbox(label('Включить GothicVR','Enable GothicVR'),cfg.enabled)
    local save=changed
    if changed then set_working_vr(value) end
    pickup.vr_controls.draw(font~=nil and font~=false,state.runtime_ready and state.hmd_active)
    if font then imgui.pop_font() end
    if save then pcall(pickup.player_settings,true) end
end)
