"""Drive the actual palm update against a thin wall, rotating only the knuckles."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(src)
lua.execute("""
function v(x,y,z) return {X=x,Y=y,Z=z} end
engine_vec=v
function diagnostic_vec(p)return {x=p.X,y=p.Y,z=p.Z} end
function live(obj)return type(obj)=='table' end
function hit_actor(hit)return hit.actor end
cfg={enabled=true};state={crossbow_input={},ticks=1};wheel={};dialogue_input={}
pickup={l={},r={}}
function pickup.near_bodies()return {}end
function pickup.body_hit()end
function pickup.recall_body_surface()end
function pickup.push_near()end
local km={InverseTransformLocation=function(_,_,p)return p end}
uevr={api={find_uobject=function(_,p)return {get_class_default_object=function()return km end} end}}
StructObject={new=function()return {}end}
wall={is_a=function()return false end}
function pickup.world_sweep(_,_,a,b,r,_,h)
    calls=calls+1
    if b.X>=r or b.X>=a.X then return false,h end
    local t=math.max(0,(a.X-r)/(a.X-b.X))
    h.Time=t;h.actor=wall;h.Location=v(a.X+(b.X-a.X)*t,0,0)
    h.bStartPenetrating=a.X<r
    h.PenetrationDepth=h.bStartPenetrating and r-a.X or 0
    h.Normal=v(1,0,0);h.ImpactNormal=h.Normal
    h.ImpactPoint=v(h.bStartPenetrating and a.X or 0,0,0)
    return true,h
end
hand={RelativeLocation=v(0,0,0)}
function hand:GetSocketLocation(b)
    local x=b=='index' and -edge or (b=='pinky' and edge or 0)
    return v(center+x+self.RelativeLocation.X,self.RelativeLocation.Y+(b=='index' and 3 or -3),0)
end
function hand:K2_SetRelativeLocation(p)self.RelativeLocation=p end
anchor={K2_GetComponentToWorld=function()return {}end}
rig={anchors={[hand]=anchor},actors={}}
pawn={K2_GetActorLocation=function()return v(0,0,0)end}
driver={wrist='wrist',palm_index='index',palm_pinky='pinky'}
""")
lua.execute(src[src.index("function pickup.contact_hand("):src.index("function pickup.end_pouch(")])
lua.execute("""
for _,fps in ipairs({30,45,90}) do
  for _,sign in ipairs({-1,1}) do
    local front=sign>0 and 'index' or 'pinky'
    pickup.r.contact=nil;hand.RelativeLocation=v(0,0,0);center=4;edge=0;calls=0
    local function step()
        state.ticks=state.ticks+1;pickup.contact_hand(pawn,'r',driver,hand,1/fps)
    end
    step();step()
    local idle_calls=calls;step();assert(calls-idle_calls==1)
    for i=1,fps do
        edge=sign*6*i/fps;step()
        assert(hand:GetSocketLocation(front).X>=1.99,'rotating knuckle entered wall')
    end
    step();assert(hand:GetSocketLocation(front).X>=1.99,'held knuckle lost contact')
    center=14;step();assert(math.abs(hand.RelativeLocation.X)<1e-6,'release stuck')
  end
end
local h={ImpactPoint=v(-3,0,0),Location=v(-3,0,0),PenetrationDepth=5,
    Normal=v(1,0,0),ImpactNormal=v(1,0,0),bStartPenetrating=true}
local p=Core.palm_hit_plane(h,2);assert(math.abs(p.x)<1e-7)
-- The wood bridge can also supply an explicit surface point during an overlap.
h.ImpactPoint=v(1,0,0);assert(Core.palm_hit_plane(h,2).x==1)
""")
print("PASS: rotating and resting knuckles at 30/45/90 Hz, release, initial overlap and explicit surface point")
