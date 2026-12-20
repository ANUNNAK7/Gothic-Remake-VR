from pathlib import Path
from lupa import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
src = Path(__file__).resolve().parents[1] / "scripts/gothic_hero_model.lua"
lua.globals().adapter = lua.execute(src.read_text(encoding="utf-8"))
lua.execute("""
local writes=0
local function mesh()
    return {bRenderInMainPass=true,bRenderInDepthPass=false,CastShadow=true,
        SetRenderInMainPass=function(s,x) s.bRenderInMainPass=x;writes=writes+1 end,
        SetRenderInDepthPass=function(s,x) s.bRenderInDepthPass=x;writes=writes+1 end}
end
local m={world={},pawn={},asset={},source={},head_shadow=mesh(),body=mesh(),
    left_hand=mesh(),right_hand=mesh(),left_sleeve=mesh(),right_sleeve=mesh()}
local a=adapter.new(function() return m end)
assert(a.apply('baseline'));assert(a.apply('hands'));assert(a.valid('hands'))
assert(not m.left_hand.bRenderInMainPass and not m.right_hand.bRenderInMainPass)
assert(m.body.bRenderInMainPass and m.left_sleeve.bRenderInMainPass and m.head_shadow.bRenderInMainPass)
assert(a.apply('all'));assert(a.valid('all'));assert(m.head_shadow.bRenderInMainPass)
m.body.bRenderInMainPass=true;assert(not a.valid('all'))
assert(a.restore());assert(m.left_hand.bRenderInMainPass and not m.left_hand.bRenderInDepthPass)
m.right_sleeve.SetRenderInMainPass=function() error('simulated rejection') end
assert(not a.apply('all'));assert(m.body.bRenderInMainPass and m.left_hand.bRenderInMainPass and m.left_sleeve.bRenderInMainPass)
assert(a.apply('hands'))
local old=writes;m.world={}
assert(a.restore());assert(writes==old)

-- An absent optional file must not reach UEVR's noisy file parser. Writing
-- approval later and revoking it in the same session must still work.
local text,closed,parsed,applied,restored,file_errors=nil,0,0,0,0,0
io.open=function(name,mode)
    assert(name=='gothic_vr_hero_approved.json' and mode=='rb')
    if text then return {read=function() return text end,close=function() closed=closed+1 end} end
end
json={load_file=function() file_errors=file_errors+1 end,dump_file=function() end,
    load_string=function(raw) parsed=parsed+1;return raw=='valid' and {profile='verified'} or {} end}
local trial={eligible=function() return true,'verified' end,valid=function() return true end,
    apply_confirmed=function() applied=applied+1;return true,{} end,
    restore=function() restored=restored+1;return true end}
local model=adapter.new(function() return m end,nil,nil,nil,trial)
local probes=0
model.inspect=function() probes=probes+1;return true end
for i=1,30 do model.tick(2) end
assert(parsed==0 and applied==0 and file_errors==0 and probes==0)
text='';model.tick(2);assert(parsed==0 and closed==1)
text='valid';model.tick(2);assert(applied==1 and probes==1)
text='{}';model.tick(2);assert(restored==1 and closed==3)
""")
