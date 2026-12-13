"""Exercise the installed-menu derivation and upstream preset/settings on Lua 5.4."""
import unittest
from pathlib import Path

from lupa.lua54 import LuaRuntime

from public_menu import public_lua


from build_player_release import MOD

SCRIPTS = MOD / "scripts"


def transformed(name):
    return public_lua(SCRIPTS / name, (SCRIPTS / name).read_bytes()).decode("utf-8")


def between(text, start, end):
    return text[text.index(start):text.index(end, text.index(start))]


GAME = transformed("gothic_vr.lua")
OPTIMIZER = transformed("gothic_vr_performance.lua")
CONFIG = between(GAME, "local cfg = {", "local state = ").replace("local cfg", "cfg", 1)
CONTROLS = (
    between(GAME, "local font=nil", "local last_error=nil")
    + between(GAME, "local working_vr_flags=", "-- Optional independent optimizer")
    + between(GAME, "local function set_working_vr(value)", "cb.on_script_reset(function()")
)



def start(profile="nil", with_font=False, language="en"):
    lua = LuaRuntime()
    lua.execute(CONFIG)
    lua.execute("stored=" + profile)
    lua.globals().font_supported = with_font
    lua.execute("""
        state={}; pickup={}; direct_trial={}; rig={}; walk_input={}; smooth_turn={}; wheel={perf={}}
        json={load_file=function() return stored end,
            dump_file=function(name,data) assert(name=='gothic_vr_player_settings.json');stored=data;writes=writes+1 end}
        inputs={}; seen={}; writes=0; centers=0; pushes=0
        function control(name,old)
            seen[name]=true
            local value=inputs[name];inputs[name]=nil
            if value==nil then return false,old end
            return old~=value,value
        end
        imgui={load_font=function() if font_supported then return {} end end,
            push_font=function() pushes=pushes+1 end,pop_font=function() pushes=pushes-1 end,
            checkbox=control,slider_float=control,button=function(name) return control(name,false) end}
        cb={on_draw_ui=function(draw) assert(draw_ui==nil);draw_ui=draw end}
        vr={is_runtime_ready=function()return state.runtime_ready end,is_hmd_active=function()return state.hmd_active end,recenter_view=function() centers=centers+1 end}
        vr_enabled=function() return cfg.enabled end; requested=false
    """)
    for module in ("gothic_ui_strings","gothic_overlay_strings","gothic_i18n","gothic_vr_settings", "gothic_reach_calibration", "gothic_pause_vr"):
        lua.globals().module_name=module
        lua.globals().module_text=transformed(module+'.lua')
        lua.execute("package.preload[module_name]=assert(load(module_text))")
    lua.globals().game_language = language
    lua.execute("""
        menu_pointer={};uevr={api={}};stable_body={};wheel.perf.enabled=false
        Core={i18n=require('gothic_i18n')}
        uevr.api.find_uobject=function()return {get_class_default_object=function()
            return {GetCurrentLanguage=function()return game_language end} end} end
        Core.i18n.refresh(uevr.api,0)
        imgui.text=function() end
        _G.GothicVR_graphics_profiles={get=function() return requested and 2 or 1 end,
            select=function(id)requested=id>1 end}
    """)
    lua.execute(CONTROLS)
    return lua


class PublicMenu(unittest.TestCase):
    def test_compiled_chunks_and_callbacks(self):
        lua = LuaRuntime()
        for source in (GAME, OPTIMIZER):
            lua.execute("assert(load(...))", source)
        self.assertEqual(GAME.count("cb.on_draw_ui(function()"), 1)
        self.assertNotIn("cb.on_draw_ui(function()", OPTIMIZER)
        self.assertNotIn("imgui.button(", OPTIMIZER)
        self.assertNotIn("Дополнительные настройки и диагностика", GAME)
        self.assertIn("cb.on_script_reset(function()", OPTIMIZER)
        self.assertIn("pcall(pickup.player_settings,true)", GAME[GAME.index("cb.on_script_reset(function()"):])
        untouched = b"\xffnot a UI script\n"
        self.assertIs(public_lua(r"profile\scripts\gothic_menu_pointer.lua", untouched), untouched)
        with self.assertRaises(ValueError):
            public_lua("gothic_vr.lua", b"return {}")

    def test_fresh_preset_on_before_menu_and_saved_off(self):
        lua = start()
        lua.execute("""
            assert(cfg.enabled and cfg.weapon and cfg.stable_body and cfg.right_hand)
            assert(pickup.climb_enabled and direct_trial.ordinary and direct_trial.enabled and cfg.compact_arms==false)
            assert(not wheel.perf.enabled and writes==0)
            draw_ui();draw_ui();assert(writes==0 and pushes==0)
            inputs['Enable GothicVR']=false;draw_ui()
            assert(not cfg.enabled and not cfg.weapon and not cfg.right_hand and not direct_trial.enabled)
            assert(not pickup.climb_enabled and stored.enabled==false and writes==1)
            draw_ui();assert(writes==1 and not cfg.enabled)
        """)
        off = start("{version=1,enabled=false,height=34}")
        off.execute("""
            draw_ui();assert(not cfg.enabled and cfg.height==34 and not seen['VR graphics profile'])
            inputs['Enable GothicVR']=true;draw_ui()
            assert(stored.enabled and stored.height==34 and cfg.weapon and direct_trial.ordinary and pickup.climb_enabled)
        """)

    def test_calibration_graphics_and_live_settings(self):
        lua = start("{version=1,enabled=true,hx=-83.25,height=12,body_turn_limit=70,public_show_fps=true}")
        lua.execute("""
            assert(cfg.hx==-83.25 and cfg.height==12 and cfg.body_turn_limit==70 and wheel.perf.enabled)
            draw_ui();assert(not seen['Recenter view'])
            state.runtime_ready=true;state.hmd_active=true
            inputs['Eye height offset, cm']=34;inputs['Head turn before body follows, degrees']=58
            inputs['Performance metrics']=false;inputs['Recenter view']=true;inputs['Next profile']=true;draw_ui()
            assert(requested and centers==1 and stored.height==34 and stored.body_turn_limit==58)
            assert(writes==1 and not wheel.perf.enabled and stored.public_show_fps==false and stored.hx==-83.25)
            inputs['Raise 1 cm']=true;draw_ui();assert(stored.height==35)
            inputs['Lower 1 cm']=true;draw_ui();assert(stored.height==34)
            draw_ui();assert(writes==3)
        """)

    def test_font_and_unrecognized_settings_version(self):
        lua = start("{version=3,enabled=true}", with_font=True, language="ru")
        lua.execute("""
            draw_ui()
            assert(not cfg.enabled and seen['Включить GothicVR'] and not seen['Enable GothicVR'] and pushes==0)
            assert(writes==0)
        """)


if __name__ == "__main__":
    unittest.main()
