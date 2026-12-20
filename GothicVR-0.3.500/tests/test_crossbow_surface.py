from pathlib import Path

from lupa import LuaRuntime


source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("""
function v(x,y,z) return {x=x,y=y,z=z} end
for model=1,4 do
    local p,n,t=Core.crossbow_surface(model,v(15,0,36),v(-15,0,36),2.2,1)
    assert(p and n.x>.99 and t>0 and t<.5)
    assert(not Core.crossbow_surface(model,v(15,0,36),v(-15,0,36),2.2,.05))
    assert(not Core.crossbow_surface(model,v(0,16,32),v(0,17,33),2.2,1))
    local limb=({{19.2,57},{22.2,62},{18,57},{21.6,60}})[model]
    assert(Core.crossbow_surface(model,v(12,limb[1],limb[2]),v(-12,limb[1],limb[2]),2.2,1))
    assert(not Core.crossbow_surface(model,v(p.x+2.1,0,36),v(15,0,36),2.2,1))
end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(a) return v(a.X,a.Y,a.Z) end
function live(x) return type(x)=='table' end
local origin=engine_vec(0,0,0)
local function transform(x) return {x=x,Scale3D=engine_vec(1,1,1)} end
local tr=transform(0)
km={TransformLocation=function(_,t,p)return engine_vec(p.X+t.x,p.Y,p.Z) end,
    InverseTransformLocation=function(_,t,p)return engine_vec(p.X-t.x,p.Y,p.Z) end,
    TransformDirection=function(_,t,p)return p end}
stock={K2_GetComponentToWorld=function()return tr end}
anchor={K2_GetComponentToWorld=function()return transform(0) end}
hand={RelativeLocation=origin,GetSocketLocation=function(s)return engine_vec(raw+s.RelativeLocation.X,0,36)end,
    K2_SetRelativeLocation=function(s,p)s.RelativeLocation=p end}
d={wrist='w',palm_index='i',palm_pinky='p',finger_math=km}
rig={anchors={[hand]=anchor},actors={},weapon=stock,crossbow_fitted=1,crossbow_model=1}
pickup={l={},r={},near_bodies=function()return {} end,body_hit=function()end,
    recall_body_surface=function()end,push_near=function()end,at_quiver=function()return shoulder end,
    world_sweep=function(_,sys,a,b,pad,ignored,hit)return false,hit end}
state={ticks=0,crossbow_input={},crossbow_bolt_phase='empty',crossbow_active=true,hmd_active=true}
cfg={enabled=true};menu_pointer={};dialogue_input={};wheel={}
StructObject={new=function()return {}end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end} end}}
pawn={K2_GetActorLocation=function()return origin end}
function tick(x,grip,trigger)
    raw=x;state.ticks=state.ticks+1
    local g={wButtons=grip and 256 or 0,bLeftTrigger=trigger and 200 or 0,bRightTrigger=0}
    Core.crossbow_input(state.crossbow_input,g,true,state.crossbow_bolt_phase)
    pickup.contact_hand(pawn,'l',d,hand,.02)
end
function move_stock(x)tr=transform(x)end
""")
lua.execute(source[source.index('function pickup.crossbow_hand_surface('):source.index('function pickup.lute_contact(')])
lua.execute(source[source.index('function pickup.contact_hand('):source.index('function pickup.end_pouch(')])
lua.execute("""
tick(13,false);tick(10,false);tick(1,false)
assert(pickup.l.contact.solved_goal.x>5 and not state.crossbow_support)
tick(1,true);assert(state.crossbow_support and not state.crossbow_input.seeking)
local offset=pickup.l.contact.solved_goal.x
move_stock(7);tick(1,true);assert(math.abs(pickup.l.contact.solved_goal.x-offset-7)<1e-6)
tick(25,false);assert(not state.crossbow_support and not pickup.l.crossbow_hold and hand.RelativeLocation.X==0)
state.crossbow_bolt_phase='drawing';tick(8,true)
assert(not pickup.l.contact.solved_goal and not state.crossbow_support)
state.crossbow_bolt_phase='loaded';tick(9,true);assert(not state.crossbow_support)
tick(8,false);tick(8,true);assert(state.crossbow_support)
state.menu_active=true;tick(8,true);assert(not state.crossbow_support and not pickup.l.crossbow_hold)
state.menu_active=false;state.crossbow_bolt_phase='empty'
tick(25,false);tick(8,false);shoulder=true;tick(8,true)
assert(state.crossbow_support and not state.crossbow_input.seeking)
tick(8,false);tick(8,true,true)
assert(state.crossbow_input.seeking and not state.crossbow_support)
""")
print('PASS: stock and limbs, moving two-hand contact, release, loading and shoulder priority')
