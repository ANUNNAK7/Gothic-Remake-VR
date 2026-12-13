"""Reproduce the slow-frame logger with real Lua and deterministic game intervals."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
lua=LuaRuntime()
lua.globals().P=lua.execute((root/'scripts/gothic_vr_performance.lua').read_text('utf8'))
lua.globals().Core=lua.execute((root/'scripts/gothic_vr.lua').read_text('utf8'))
lua.execute("""
local h=P.new_history()
local point={level='MainMap',context='hmd_gameplay',x=123}
local index=0
local function tick(dt,combat,flag)
    index=index+1
    local v=h.begin()
    v.total=flag and 54 or 5;v.weapon_contact=flag and 50 or 2;v.input_ui_world=3
    if flag then h.event('npc_queries',24);h.event('queued',1) end
    h.push(v,dt,index,combat,point,'optimizer')
end
for i=1,766 do tick(.02,false) end
tick(.02,true,true);tick(.079,true);tick(.02,true);tick(.02,true)
local r=h.report()
assert(#r.recent==1 and #r.worst.context==5 and r.combat_frames==4 and r.combat_over_50ms==1)
assert(r.worst.tick==768 and r.worst.context[2].largest=='weapon_contact')
assert(r.worst.context[2].npc_queries==24 and not r.worst.context[3].npc_queries)
assert(r.worst.context[2].queued==1 and r.worst.context[3].dt_ms==79)
assert(#r.latest>=245 and r.latest[3][2]==7900 and r.latest[4][3]==5400)
for i=1,20 do
    for j=1,30 do tick(.02,false) end
    tick(.11,false);tick(.02,false);tick(.02,false)
end
r=h.report()
assert(#r.recent==12 and r.worst.dt==.11 and r.worst_combat.dt==.079)
assert(r.worst_combat.context[2].npc_queries==24)
assert(r.over_100ms==20 and r.over_50ms==21 and r.over_30hz==21)
h.boundary();tick(.04,true);tick(.02,true);tick(.02,true)
assert(#h.peaks[#h.peaks].context==3)
h.boundary();tick(.12,true);h.boundary();tick(.02,false);tick(.02,false)
assert(h.worst_combat.dt==.079)
local f=h.frames;h.enabled=false;tick(.2,true);assert(h.frames==f)
local stats=P.stats({.1,.05,1/30,.1001,.034})
assert(stats.over_30hz==4 and stats.over_50ms==2 and stats.over_100ms==1)
local c={dirty=true};local n=0
for t=1,450 do if Core.contact_report_due(c,t,false) then n=n+1 end end
assert(n==15 and Core.contact_report_due(c,451,true))
c.dirty=false;assert(not Core.contact_report_due(c,480,false))
local s='r.ScreenPercentage'
local scale=66.667
local a=P.new({read=function()return scale end,write=function(_,v)scale=v end,save=function() return true end})
a.values[s]={actual=scale,before=scale};a.quality=true
local slow={p95_ms=30,frames_over_22ms=200,frames=400,lua_phases={ms={total={count=60,p95=24}}}}
a:budget(slow);a:budget(slow)
assert(scale==66.667 and slow.scale_hold=='lua_p95')
slow.lua_phases.ms.total.p95=5;a:budget(slow);a:budget(slow);assert(scale==58)
""")
print("PASS: ring wrap, preceding contact, boundaries, archive, diagnostics, scale guard")
