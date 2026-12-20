"""Reversible stock limit, definition, user overrides and combat boundary."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
vm=LuaRuntime()
vm.globals().P=vm.execute((root/'scripts/gothic_vr_performance.lua').read_text('utf8'))
vm.execute("""
local cap,sharp,af='t.MaxFPS','r.Tonemapper.Sharpen','r.MaxAnisotropy'
local v={}
for _,row in ipairs(P.quality_settings) do v[row[1]]=row[2] end
v[sharp]=-1;v[af]=8
local enabled=true
local io={read=function(name)return v[name]end,
 write=function(name,val)v[name]=val end,save=function()return true end,uncap=function()return enabled end}
local p=P.new(io)
for _,quality in ipairs({true,false}) do
    for _,limit in ipairs({0,45,60,72,80,90,120,144,-1}) do
        v[cap]=limit
        assert(p:apply(quality) and not next(p.errors))
        assert(v[cap]==(limit==120 and 0 or limit) and v[sharp]==.35 and v[af]==16)
        p:restore()
        assert(v[cap]==limit and v[sharp]==-1 and v[af]==8)
    end
end
enabled=false;v[cap]=120;v[sharp]=.6;p:apply()
assert(v[cap]==120 and not p.owned[cap] and v[sharp]==.6)
p:restore();enabled=true;p:apply();assert(v[cap]==0)
v[cap]=72;p:restore();assert(v[cap]==72 and p.conflicts[cap])
v[cap]=120;p:apply()
local q=P.new(io);q:recover(p.owned);assert(v[cap]==120 and not next(q.owned))
local h=P.new_history()
for i=1,5 do h.push({total=1},i==3 and .12 or .015,i,i==2,{},'optimizer') end
local r=h.report()
assert(r.worst_combat.tick==3 and r.worst_combat.after_combat and r.combat_frames==1)
h.boundary();h.push({total=2},.2,6,false,{},'optimizer')
for i=7,8 do h.push({total=1},.015,i,false,{},'optimizer') end
assert(h.report().worst_combat.tick==3)
local bad=P.stats({.01,24.278,.147},.18)
assert(bad.timing_mismatch and bad.worst_ms>24000 and bad.callback_hz>16)
local good=P.stats({.01,.01,.01},.0301)
assert(not good.timing_mismatch and good.callback_hz>99)
p.quality=true;p.slow=1;p.good=0;p:budget(bad)
assert(bad.scale_hold=='timing_mismatch' and p.slow==0)
local trail=P.new_history()
trail.push({total=1},.02,1,true,{},'optimizer')
trail.push({total=1},24.278,2,true,{},'optimizer')
trail.push({total=1},.02,3,true,{},'optimizer')
trail.push({total=1},.02,4,true,{},'optimizer')
assert(trail.worst.callback_ms>=0 and trail.worst.dt==24.278)
""")
print("PASS: cap opt-in, recovery, both profiles, preserving external edits and combat timing")
