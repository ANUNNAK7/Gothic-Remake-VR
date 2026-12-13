from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.execute("""
clock=0
os={clock=function()return clock end}
packets={}
json={dump_file=function(k,v)packets[k]=v end}
UEVR_Vector3f={new=function()return {x=0,y=0,z=0}end}
UEVR_Quaternionf={new=function()return {x=0,y=0,z=0,w=1}end}
pc={}
controller_x=0
vr={is_runtime_ready=function()return true end,is_hmd_active=function()return true end,
    get_mod_value=function()end,get_right_controller_index=function()return 2 end,
    get_hmd_index=function()return 0 end,get_ui_width=function()return 1600 end,
    get_ui_height=function()return 1000 end,get_pose=function(i,p,q)if i==2 then p.x=controller_x;p.z=-.1;q.w=1 end end,
    set_mod_value=function()end,get_rotation_offset=function()end,get_standing_origin=function()end}
uevr={params={vr=vr,functions={is_drawing_ui=function()return false end}},
    api={get_player_controller=function()return pc end}}
""")
lua.globals().M = lua.execute((root / 'scripts/gothic_menu_pointer.lua').read_text('utf8'))
lua.execute("""
local page={}
local kind='inventory'
M.scan=function()
    M.widget_kind=kind;M.widget=page;M.widget_mounted=true;return true
end
local samples=0
M.ray=function()
    samples=samples+1
    return {x=.05,y=0,z=-.1},{x=0,y=0,z=-1}
end
local function frame(buttons,rt,stick)
    local g={wButtons=buttons or 0,bLeftTrigger=0,bRightTrigger=rt or 0,
        sThumbRX=0,sThumbRY=stick or 0,sThumbLX=0,sThumbLY=0}
    M.click_input(g);M.route_sticks(g,M.menu_kind);M.input_age=0
    clock=clock+.04
    if kind=='saves' then M.update(0,true,false,false,pc,'frontend')
    else M.update(0,true,false,false) end
    return packets['gothic_vr_mouse.json'],g
end
frame()
local first=frame()
assert(first.active and pc.bShowMouseCursor)
controller_x=.001
local jitter=frame()
assert(jitter.u==first.u and jitter.v==first.v)
controller_x=.16
local moving=frame()
assert(moving.u>first.u+.04 and samples==0) -- paused avatar bones never own the ray
local nav,g=frame(0,0,-32767)
assert(nav.active and g.wButtons==0 and pc.bShowMouseCursor)
local accept,g=frame(4096)
assert(accept.active and g.wButtons==0)
controller_x=.35
assert(frame(4096).active) -- holding A never displaces the mouse
local selected=frame()
assert(selected.active and pc.bShowMouseCursor)
assert(frame(0,255).down)
local moved=selected.u
controller_x=controller_x+.002
assert(frame(0,255).u==moved)
clock=clock+.1;M.input_age=2;M.update(0,true,false,false)
assert(not packets['gothic_vr_mouse.json'].down)
assert(not frame(0,255).down) -- a stale click needs a new release
frame()
assert(frame(0,255).down)
local tracked=vr.get_pose
vr.get_pose=function()end
local lost=frame(0,255)
assert(not lost.active and not lost.down and not pc.bShowMouseCursor)
vr.get_pose=tracked
assert(not frame(0,255).down)
frame()
assert(frame(0,255).down)
kind='saves';local off=frame()
assert(not M.active and M.blocking and not off.active and not pc.bShowMouseCursor)
local save,sg=frame(4096,255,-32767)
assert(not save.active and sg.wButtons==4098 and sg.bRightTrigger==0)
M.stop()
local tip=M.controller_ray(vr)
assert(tip.x==controller_x and samples==0)
""")
