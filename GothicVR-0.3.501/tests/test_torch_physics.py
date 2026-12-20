from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute(source[source.index("function Core.resolve_torch("):source.index("function pickup.torch_physics(")])
lua.execute("""
local function p(x,y,z) return {x=x,y=y,z=z} end
local target={}
local function wall(a,b)
    if a.x<=10 and b.x>=10 and b.x>a.x then
        local t=(10-a.x)/(b.x-a.x)
        return t,p(-1,0,0),{actor=target,point=p(10,b.y,b.z)}
    end
end
local function frame(c,x,y,hero_x,dt)
    return Core.resolve_torch(c,p(x,y,0),p(x,y,40),p(hero_x or 0,0,0),dt or .02,wall)
end
local left,right={},{}
assert(not select(2,frame(left,0,0)))
assert(not select(2,frame(right,9,0)))
local shift,hit,velocity=frame(left,14,3)
assert(shift.x < -4 and hit.actor==target and velocity.x==700)
assert(left.tip.x<10 and left.tip.y==3)
assert(not select(2,frame(right,10,0))) -- slow independent touch
for i=1,15 do
    assert(not select(2,frame(left,15,i))) -- pressed/sliding, never reapplies damage
    assert(left.tip.x<10 and left.tip.y==i)
end
for i=1,6 do frame(left,3,15) end
assert(left.tip.x==3 and select(2,frame(left,14,15)))
local walk={}
frame(walk,0,0,0)
assert(not select(2,frame(walk,15,0,15))) -- locomotion alone
assert(not select(2,frame({},13,0))) -- new object picked up already at the wall
assert(not select(2,frame(left,130,15))) -- teleport
""")
lua.execute("pickup={l={},r={}}; rig={};cfg={};function live(val) return type(val)=='table' end")
lua.execute(source[source.index("function pickup.held_torch("):source.index("-- Sweep three stations")])
lua.execute("""
local wheel,ground,equipped={},{get_full_name=function() return 'BP_ItMw_1H_Torch_World' end},{}
pickup.r.menu_visual=wheel;pickup.r.menu_id='ItMw_1H_Torch'
pickup.l.actor=ground;pickup.l.attached=true
assert(pickup.held_torch('r')==wheel and pickup.held_torch('l')==ground)
pickup.r.menu_visual=nil;pickup.l.actor=nil
assert(not pickup.held_torch('r') and not pickup.held_torch('l'))
rig.equipped_torch=equipped;rig.weapon={}
assert(pickup.held_torch('r')==equipped and not pickup.held_torch('l'))
cfg.weapon_left=true
assert(pickup.held_torch('l')==equipped and not pickup.held_torch('r'))
""")
lua.execute(source[source.index("function pickup.torch_physics("):source.index("function pickup.remember_body_surface(")])
lua.execute("""
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
local km={InverseTransformLocation=function(_,_,v) return v end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
StructObject={new=function() return {} end}
local parent={K2_GetComponentToWorld=function() return {} end}
local function component()
    return {AttachParent=parent,RelativeLocation=engine_vec(0,0,0),
        K2_GetComponentLocation=function(self) return self.RelativeLocation end,
        K2_SetRelativeLocation=function(self,p) self.RelativeLocation=p end}
end
local root,hand=component(),component()
local actor={RootComponent=root}
local pawn={K2_GetActorLocation=function() return engine_vec(0,0,0) end}
rig={anchors={[hand]=parent},actors={}}
state={}; cfg={enabled=true}; dialogue_input={};wheel={}
pickup.r={menu_id='ItMw_1H_Torch',menu_visual=actor,contact={obj=hand}};pickup.l={}
local tracking=0
pickup.torch_segment=function()
    local x=tracking+root.RelativeLocation.X
    return {x=x,y=0,z=0},{x=x,y=0,z=30},true
end
pickup.near_bodies=function() return {} end
pickup.body_hit=function() end
pickup.world_sweep=function(_,_,a,b,_,_,hit)
    if a.X<=10 and b.X>10 then
        hit.Time=(10-a.X)/(b.X-a.X);hit.ImpactNormal=engine_vec(-1,0,0);hit.Normal=hit.ImpactNormal
        return true,hit
    end
    return false,hit
end
pickup.torch_fire_contact=function(_,_,_,tip) if tip then assert(tip.x<=10) end end
pickup.torch_physics(pawn,'r',.02,false,hand)
tracking=18
for i=1,100 do
    if pickup.r.contact.shift then hand.RelativeLocation=engine_vec(0,0,0); pickup.r.contact.shift=nil end
    pickup.torch_physics(pawn,'r',.02,false,hand)
    assert(root.RelativeLocation.X < -8 and root.RelativeLocation.X > -8.2)
    assert(math.abs(root.RelativeLocation.X-hand.RelativeLocation.X)<1e-5)
end
pickup.r.menu_visual=nil
pickup.torch_physics(pawn,'r',.02,false,hand)
assert(root.RelativeLocation.X < -8 and not pickup.r.torch_physics)
""")
calls = source[source.index("safe_update_rig(pawn)", source.index("cb.on_post_engine_tick")):]
assert calls.index("pcall(pickup.torch_physics") < calls.index("update_arm_preview(pawn)") < calls.index("pcall(pickup.step,pawn")
native = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
queue = native[native.index("bool QueueTorchHit("):native.index("void FistTick()")]
assert "FVector HandVelocity)" in queue and "QueueFistHit(Hand, Actor, Point, HandVelocity)" in queue
assert "FVector Velocity)" not in queue  # AActor already exposes the Velocity property accessor
assert "ApplyDamageTo" not in queue and "QueueFistHit" in queue
assert "if (Hit.TorchStrike) Data.WeaponUsed = UItMw_1H_Torch::StaticClass()" in native
print("Torch contact, tangent, rearm, player motion, both hands, all three sources and native queue OK")
