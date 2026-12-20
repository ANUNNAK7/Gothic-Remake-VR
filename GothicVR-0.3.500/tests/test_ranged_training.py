"""Replay a 200 ms controller stroke followed by a steady hold, without XR."""
from pathlib import Path

from lupa.lua54 import LuaRuntime


root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core = lua.execute((root / "scripts/gothic_vr.lua").read_text("utf-8"))
measure = lua.eval("""function(tier, hz)
    local step=1/hz
    local bridge={GetVRRangedTraining=function(_,pawn,crossbow)
        assert(pawn=="hero");return tier
    end}
    local bow={draw_time=Core.ranged_draw_time(bridge,"hero",false)}
    local rail={phase="held",draw_time=Core.ranged_draw_time(bridge,"hero",true)}
    local left={x=0,y=0,z=0}
    local front={X=0,Y=0,Z=0}
    local rear={X=40,Y=0,Z=0}
    local up={X=0,Y=0,Z=1}
    Core.bow_step(bow,left,{x=.12,y=0,z=0},true,step,true,true)
    Core.crossbow_slide(rail,front,front,rear,up,true,step)
    local bow_time,rail_time
    for frame=1,hz*2 do
        local time=frame*step
        local fraction=math.min(1,time/.20)
        local right={x=.12+fraction*.40,y=0,z=0}
        Core.bow_step(bow,left,right,true,step,true,false)
        Core.crossbow_slide(rail,{X=fraction*40,Y=0,Z=0},front,rear,up,true,step)
        if not bow_time and bow.draw>=1-1e-8 then bow_time=time end
        if not rail_time and rail.phase=="loaded" then rail_time=time end
        if bow_time and rail_time then break end
    end
    assert(bow_time and rail_time)
    assert(Core.bow_step(bow,left,{x=.52,y=0,z=0},false,step,true))
    local shot=Core.bow_release({x=50,y=0,z=0},{x=0,y=0,z=0},bow.start,
                                bow.start+bow.pull_travel,2500,6000)
    assert(shot.draw>.999999 and shot.speed>5999.99)
    return bow_time,rail_time
end""")

for hz in (30, 60, 90, 120):
    for tier, bow_seconds, crossbow_seconds in ((0, 1.10, 1.45), (1, .48, .60), (2, .20, .175)):
        bow, rail = measure(tier, hz)
        assert abs(bow - bow_seconds) <= 1 / hz + 1e-8
        assert abs(rail - crossbow_seconds) <= 1 / hz + 1e-8
        if hz == 90:
            print(f"90 Hz, tier {tier}: bow {bow:.3f} s, crossbow latch {rail:.3f} s")

lua.execute("""
local dt=.02
local b={draw_time=1.10}
local l={x=0,y=0,z=0}
local function tick(hand,down,valid)
    return Core.bow_step(b,l,{x=hand+.10,y=0,z=0},down,dt,valid~=false,true)
end
tick(0,true)
for i=1,100 do tick(0,true) end -- cannot bank pull time before moving
tick(.2,true);tick(.4,true)
assert(b.draw<.05 and b.pull_fraction<.05)
assert(not tick(.4,false)) -- below the accepted minimum draw
tick(0,false);tick(0,true)
for i=1,20 do tick(i*.01,true) end
assert(b.draw>.2)
tick(.02,true);assert(math.abs(b.pull_travel-.02)<1e-7)
tick(.28,true);assert(b.pull_travel<.03)
tick(.28,true,false);assert(b.pull_travel==0 and not tick(.28,false))
assert(Core.ranged_draw_time(nil,"hero",false)==1.10)
assert(Core.ranged_draw_time(nil,"hero",true)==1.45)
""")
print("PASS: independent training tiers, tracked pull at mastery, partial release, let-down and interrupted draw")
