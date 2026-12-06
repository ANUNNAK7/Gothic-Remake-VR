-- Portable ImGui entry point. The pause menu and this panel share one settings model.
cb.on_draw_ui(function()
    Core.load_ui_font()
    if font then imgui.push_font(font) end

    local changed,value=imgui.checkbox(Core.i18n.text('enable_vr'),cfg.enabled)
    local save=changed
    if changed then set_working_vr(value) end
    pickup.vr_controls.draw(Core.i18n.language(),state.runtime_ready and state.hmd_active)
    if font then imgui.pop_font() end
    if save then pcall(pickup.player_settings,true) end
end)
