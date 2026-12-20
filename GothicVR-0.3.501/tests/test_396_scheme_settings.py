"""Exercise player defaults, pre-397 profiles, explicit opt-out and Script UI."""
from os.path import relpath
from pathlib import Path

from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / 'scripts'
source = (scripts / 'gothic_vr.lua').read_text(encoding='utf-8-sig')
lua = LuaRuntime()
lua.globals().modules = relpath(scripts / '?.lua')
lua.execute("package.path=modules..';'..package.path")
lua.globals().follow_body_yaw = lua.execute(source).follow_body_yaw
defaults = source[source.index('local cfg = {'):source.index('local state = {')]
settings = source[source.index('pickup.settings_file='):source.index('cb.on_script_reset(function()')]
lua.globals().defaults = lua.execute('return function()\n' + defaults + '\nreturn cfg end')
lua.globals().load_profile = lua.execute('return function()\n' + settings + '\nend')
lua.execute("""
local Settings=require('gothic_vr_settings')
local i18n=require('gothic_i18n')
local function persist()pickup.player_settings(true) end
local function noop()end
local controls
local function restart()
    pickup={};wheel={perf={enabled=false}};direct_trial={};cfg=defaults()
    cfg.public_show_fps=wheel.perf.enabled
    controls=Settings.new(cfg,wheel.perf,noop,persist,noop,noop,noop,nil,{})
    load_profile()
end
local writes=0
local saved
json={load_file=function()return saved end,dump_file=function(_,data)saved=data;writes=writes+1 end}
restart()
assert(cfg.control_scheme==2 and cfg.roll_camera==true and cfg.body_turn_limit==30 and writes==0)
assert(controls.value(13,'ru')=='2 · Акробатика' and controls.value(14)==i18n.text('on'))
for _,side in ipairs({-1,1}) do
    assert(follow_body_yaw(0,30*side,0,.02,cfg.body_turn_limit)==0)
    assert(follow_body_yaw(0,31*side,0,.02,cfg.body_turn_limit)==side)
end
saved={version=1,seated=true,seat_eye=69,arm_cm_l=60.5,arm_cm_r=63,other_height=4,height=-6,public_show_fps=true,body_turn_limit=40}
restart()
assert(cfg.control_scheme==2 and cfg.roll_camera==true and cfg.body_turn_limit==40 and writes==0 and wheel.perf.enabled)
local action
local function toggle(text)
    if action~=text then return false end
    action=nil;return true
end
local function turn(text,value,lo,hi)
    if text~=i18n.text('turn_deg') then return false end
    assert(lo==30 and hi==85 and value==cfg.body_turn_limit)
    return toggle(text),57
end
imgui={text=noop,slider_float=turn,button=toggle,checkbox=toggle}
local function click(label)
    action=label
    controls.draw(nil,false)
    assert(action==nil)
end
local function scheme()click(controls.name(13)..'  '..controls.value(13)) end
click(controls.name(14))
assert(saved.control_scheme==2 and saved.roll_camera==false and writes==1)
scheme()
assert(saved.control_scheme==1 and saved.roll_camera==false and writes==2)
click(i18n.text('turn_deg'))
controls.draw(nil,false);persist()
assert(saved.body_turn_limit==57 and writes==3)
restart()
assert(cfg.control_scheme==1 and cfg.roll_camera==false and cfg.body_turn_limit==57 and cfg.seated and cfg.seat_eye==69)
assert(follow_body_yaw(0,55,0,.02,cfg.body_turn_limit)==0)
assert(cfg.arm_cm_l==60.5 and cfg.arm_cm_r==63 and cfg.other_height==4 and cfg.height==-6 and wheel.perf.enabled)
assert(controls.value(14)=='—')
controls.change(14,1);assert(writes==3 and not cfg.roll_camera)
scheme();restart()
assert(cfg.control_scheme==2 and not cfg.roll_camera and cfg.body_turn_limit==57 and writes==4)
click(controls.name(14));restart()
assert(cfg.control_scheme==2 and cfg.roll_camera and cfg.body_turn_limit==57 and writes==5)
saved={version=1,control_scheme=1,roll_camera=false,body_turn_limit=65}
restart()
assert(cfg.control_scheme==1 and not cfg.roll_camera and cfg.body_turn_limit==65 and writes==5)
controls.change(7,1);restart()
assert(cfg.control_scheme==1 and not cfg.roll_camera and cfg.body_turn_limit==30 and writes==6)
for _,bad in ipairs({0,1.5,3,-1,1001,'2',true}) do
    saved.control_scheme=bad;saved.roll_camera='false';saved.body_turn_limit=bad
    restart()
    assert(cfg.control_scheme==2 and cfg.roll_camera==true and cfg.body_turn_limit==30 and writes==6)
end
saved.body_turn_limit=120;restart()
assert(cfg.body_turn_limit==85 and writes==6)
""")
print("PASS: acrobatics/roll camera/30° defaults, manual opt-out, reload, old settings, calibration reset, Script UI limits and sanitization")
