"""Derive the portable player UI from the current player Lua before compilation."""
from pathlib import Path, PurePosixPath


def _once(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f"Unexpected GothicVR source near {old[:70]!r}")
    return source.replace(old, new, 1)


def _replace_callback(source, end, body):
    start = "cb.on_draw_ui(function()"
    if source.count(start) != 1 or source.count(end) != 1:
        raise ValueError(f"Unexpected GothicVR menu callback boundary near {end!r}")
    a = source.index(start)
    b = source.index(end, a)
    if not source[a:b].rstrip().endswith("end)"):
        raise ValueError("Incomplete GothicVR menu callback")
    return source[:a] + body + source[b:]


def public_lua(relative_name, original_bytes):
    """Return the shipped script bytes, leaving all unrelated modules untouched."""
    name = PurePosixPath(str(relative_name).replace("\\", "/")).name.lower()
    if name not in {"gothic_vr.lua", "gothic_vr_performance.lua"}:
        return original_bytes
    newline = "\r\n" if b"\r\n" in original_bytes else "\n"
    source = original_bytes.decode("utf-8-sig").replace("\r\n", "\n")
    if name == "gothic_vr_performance.lua":
        source = _replace_callback(source, "cb.on_script_reset(function()", "")
        start = source.index('_G.GothicVR_draw_graphics_profile=function()')
        end = source.index('cb.on_script_reset(function()', start)
        source = source[:start] + source[end:]
    else:
        template = "public_menu_i18n.lua" if "Core.i18n.bind(uevr)" in source else "public_menu.lua"
        menu = Path(__file__).with_name(template).read_text(encoding="utf-8")
        source = _replace_callback(source, "pickup.settings_file=", menu.rstrip() + "\n\n")
        source = _once(source, "wheel.perf={enabled=true,", "wheel.perf={enabled=false,")
        # Only an explicit 'off' opts out of automatic activation. Numeric
        # calibration is restored first and the upstream preset never changes it.
        source = _once(source, "if type(data)~='table' or data.version~=1 then return end",
                       """if type(data)~='table' then return end
        if data.version~=1 then pickup.public_auto_start=false; return end
        pickup.public_auto_start=data.enabled~=false""")
        source = _once(source, "pcall(pickup.player_settings,false)", """pcall(pickup.player_settings,false)
if pickup.public_auto_start~=false then set_working_vr(true) end
""".rstrip())
        source = _once(source, "Прототип загружен. Включите камеру вручную в меню UEVR (Insert).",
                       "Player settings loaded. Open LuaLoader / Script UI to adjust GothicVR.")
    return source.replace("\n", newline).encode("utf-8")
