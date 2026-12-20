from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("""
function vec(x,y,z) return {X=x,Y=y,Z=z} end
engine_vec=vec
live=function(obj) return obj~=nil end
pose=function(side) return tracked end
cfg={enabled=true}
state={crossbow_active=true,hmd_active=true,crossbow_input={}}
rig={hand_driver={obj={}},weapon={}}
menu_pointer={};dialogue_input={};wheel={}
crossbow_skill=2
pickup={l={},runtime={GetVRRangedTraining=function(_,who,crossbow)
    assert(who==pawn and crossbow==true);return crossbow_skill
end}}
front=vec(10,45,5); rear=vec(10,7,5); up=vec(0,0,1)
function pickup.crossbow_rail() return front,rear,up,forward end
function pickup.bow_pinch() return pinch end
function pickup.at_quiver(_,side) assert(side=='l');return shoulder,not shoulder and 'outside_quiver' or nil end
function pickup.has_quiver_bolt() counts=counts+1;return ammo>0,'no_bolts' end
function pickup.crossbow_preview(_,p,_,_,_,fraction) phase=p;progress=fraction end
function pickup.crossbow_string(p,fraction) morph=p=='loaded' and 1 or fraction end
function pickup.prime_crossbow() primed=primed+1;return true end
function pickup.fire_crossbow(_,_,origin,dir)
    assert(origin.X==rear.X and origin.Y==rear.Y and origin.Z==rear.Z and dir.X==0 and dir.Y==1 and dir.Z==0)
    assert(ammo>0); shots=shots+1; ammo=ammo-1; return true
end
function pickup.cancel_crossbow_shot() cancelled=(cancelled or 0)+1 end
function pickup.crossbow_flight_tick() end
""")
lua.execute(source[source.index("function pickup.clear_crossbow("):source.index("function pickup.capture_arrow_fingers(")])
lua.execute("""
tracked=true; ammo=2; counts=0; shoulder=true; shots=0; primed=0; pawn={}
function tick(left,right,pos,dt,alternate)
    local buttons=4096+(left and alternate and 256 or 0)
    local g={wButtons=buttons,bLeftTrigger=left and 180 or 0,bRightTrigger=right and 200 or 0}
    Core.crossbow_input(state.crossbow_input,g,state.crossbow_active and not wheel.open,
        pickup.crossbow_load and pickup.crossbow_load.phase)
    if state.crossbow_active and not wheel.open then
        assert(g.wButtons==4096 and g.bRightTrigger==0 and g.bLeftTrigger==0)
    else
        assert(g.wButtons==buttons and g.bRightTrigger==(right and 200 or 0))
    end
    pinch=pos or front
    pickup.crossbow_tick(pawn,{},dt or .02)
end
tick(true,true); assert(phase=='empty') -- held during equip
tick(false,false)
shoulder=false;tick(true,false);assert(phase=='empty')
assert(counts==0)
shoulder=true;tick(true,false);assert(phase=='held' and ammo==2 and counts==1)
tick(true,false,vec(10,44,-15)); assert(phase=='held') -- underneath
tick(true,false,rear);assert(phase=='held') -- cannot load at latch directly
tick(true,false,front);assert(phase=='drawing')
tick(true,false,rear);assert(phase=='held') -- tracking teleport
tick(true,false,front);tick(false,true);assert(phase=='empty' and shots==0 and cancelled==1 and primed==1)
function draw(right,alternate)
    tick(false,right);tick(true,right,front,.02,alternate);assert(phase=='held')
    for y=45,8,-1 do tick(true,right,vec(10,y,8),.02,alternate) end
    assert(phase=='loaded' and progress==1 and morph==1)
end
draw(true,true);assert(primed==2)
tick(false,true);tick(false,true);assert(shots==0) -- old right press cannot fire
tick(false,false);tick(false,true);assert(shots==1 and ammo==1 and phase=='empty')
tick(false,true);assert(shots==1)
draw(false,false);wheel.open=true;tick(false,true);assert(phase=='empty')
wheel.open=false;tick(false,true);assert(shots==1)
draw(false,false);rig.weapon={};tick(false,true);assert(phase=='empty' and shots==1)
draw(false,true)
-- 02 has a lateral morph delta. Flight still follows the mesh's fixed longitudinal axis.
front.X=front.X+.42;forward=vec(0,1,0)
tick(false,true);assert(shots==2 and ammo==0)
tick(false,false);tick(true,false);assert(phase=='empty' and primed==5)
local checked=counts
for i=1,15 do tick(true,false) end
assert(counts==checked and pickup.crossbow_load.reason=='no_bolts')
-- Rail rolled ninety degrees, then translated with the carrier.
local f,r,n=vec(30,0,0),vec(0,0,0),vec(0,1,0)
local s={phase='held'}
Core.crossbow_slide(s,vec(30,-9,0),f,r,n,true,.02);assert(s.phase=='held')
for x=30,0,-2 do
    local shift=(30-x)*3
    Core.crossbow_slide(s,vec(x,3,shift),vec(30,0,shift),vec(0,0,shift),n,true,.02)
end
assert(s.phase=='loaded')
-- If the trigger edge and the final controller sample arrive in the same
-- game frame, release exactly once. An early trigger press still expires.
ammo=5
function quick_draw(early)
    tick(false,false);tick(true,false,front)
    for y=45,14,-1 do tick(true,early and y<=21 or false,vec(10,y,6)) end
    assert(phase=='drawing')
    tick(true,true,vec(10,10,6))
end
quick_draw(true);assert(phase=='loaded' and shots==2)
tick(false,false);tick(false,true);assert(phase=='empty' and shots==3)
for i=1,3 do
    quick_draw(false);assert(phase=='empty' and shots==3+i)
    tick(false,true);assert(shots==3+i)
end
-- A request denied before native release can be retried with the same
-- physical bolt. Holding RT or returning from another weapon cannot fire it.
draw(false,false)
local normal=pickup.fire_crossbow
function pickup.fire_crossbow() pickup.crossbow_shot={pending=true};return true end
tick(false,true);assert(phase=='empty' and shots==6)
pickup.crossbow_shot.pending=false;pickup.crossbow_shot.retry_loaded=true
tick(false,true);assert(phase=='loaded' and progress==1 and shots==6)
pickup.fire_crossbow=normal;pickup.crossbow_shot=nil
tick(false,true);assert(shots==6);tick(false,false);tick(false,true);assert(shots==7 and ammo==0)
ammo=2
local busy={pending=true,issued=false}
pickup.crossbow_shot=busy
tick(false,false);tick(true,false);assert(phase=='empty' and pickup.crossbow_load.reason=='release_pending')
busy.issued=true
tick(true,false);assert(phase=='held') -- next physical round while the first is being tracked
for y=45,8,-1 do tick(true,false,vec(10,y,6)) end
tick(false,true);assert(phase=='loaded' and pickup.crossbow_load.trigger_wait and shots==7)
tick(false,false);busy.pending=false;tick(false,false);assert(phase=='empty' and shots==8)
pickup.crossbow_shot=nil
draw(false,false);busy.pending=true;pickup.crossbow_shot=busy
tick(false,true);assert(pickup.crossbow_load.trigger_wait);front.X=front.X+15;rear.X=rear.X+15
busy.pending=false;tick(false,false);assert(phase=='loaded' and shots==8 and not pickup.crossbow_load.trigger_wait)
busy.pending=true;tick(false,true)
for i=1,10 do tick(false,false) end
busy.pending=false;tick(false,false);assert(phase=='loaded' and shots==8 and not pickup.crossbow_load.trigger_wait)
tick(false,true);assert(shots==9 and ammo==0)
-- An early trigger and an early release of the loading hand cannot spend a
-- bolt. The displayed rail and the latch must both wait for accepted travel.
ammo=1;crossbow_skill=0
tick(false,false);tick(true,false,front)
for y=45,8,-2 do tick(true,false,vec(front.X,y,6)) end
tick(true,true,rear)
assert(phase=='drawing' and shots==9 and ammo==1 and progress<.30 and morph==progress)
tick(false,false);assert(phase=='empty')
tick(true,false,front)
for y=45,8,-2 do tick(true,false,vec(front.X,y,6)) end
for i=1,80 do tick(true,false,rear) end
assert(phase=='loaded' and progress==1)
tick(false,true);assert(shots==10 and ammo==0)
""")
print("PASS: left trigger with and without support grip, manual pull, tracking jump, moving rail and one bolt per fresh RT")
