"""World teardown and equipped blade integration, with a planar mock of Kismet traces."""
from pathlib import Path
import re
import sys
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (Path(sys.argv[1]) if len(sys.argv) == 2 else root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)


def excerpt(start, end):
    return source[source.index(start):source.index(end, source.index(start))]


profile_start = re.search(r'^(?:local )?function (?:[\w]+\.)?weapon_profile\(', source, re.M)
assert profile_start
lua.execute("""
function noop() end
function live(v) return v~=nil end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
local v=engine_vec
state={session_world={},ticks=11};world={}
rig={actors={}};stable_body={};walk_input={};wheel={};training={};direct_trial={};menu_pointer={}
pickup={gaze={clear=noop},air={reset=noop},paper_ink={forget_world=noop},
        forget_water_session=noop,forget_bow_session=noop}
contact={count=0,hits=0,swing={}}
cfg={blade_contact=true,blade_base=10,blade_tip=82.942,swing_min_speed=2}
function transform(pos) return {Translation=pos,Rotation={X=0,Y=0,Z=0,W=1},Scale3D=v(1,1,1)} end
km={MakeTransform=function(_,p,q,s) return {Translation=p,Rotation=q,Scale3D=s} end,
    Quat_Rotator=function(_,q) return q end,
    TransformLocation=function(_,t,p) return v(t.Translation.X+p.X,t.Translation.Y+p.Y,t.Translation.Z+p.Z) end}
queries=0
sys={SphereTraceSingle=function(_,pawn,a,b,r,channel,complex,ignored,debug,hit)
    queries=queries+1
    if wall and a.X<40 and b.X>=40 then
        hit.Time=(40-a.X)/(b.X-a.X);hit.ImpactNormal=v(-1,0,0);hit.ImpactPoint=v(40,0,0)
        return true
    end
    return false
end,LineTraceSingle=function() return false end}
pickup.trunk_hit=function(pawn,sys,a,b,r,ignore,hit,color,found) return found,hit end
pickup.body_hit=noop
pickup.near_bodies=function() return bodies end
hit_actor=noop
uevr={api={find_uobject=function(_,name)return name end}}
StructObject={new=function() return {} end}
vr={is_using_controllers=function() return true end}
tracked_hand_view=function() return {relative={x=0,y=0,z=0}} end
local function component(pos)
    return {K2_GetComponentToWorld=function() return transform(pos) end,
            SetVisibility=function(self,val) self.visible=val end,
            SetHiddenInGame=noop,K2_SetWorldTransform=function(self,t) self.pose=t end}
end
pawn={K2_GetActorLocation=function() return v(0,0,0) end}
new_visual=function() return component(v(0,0,0)) end
function equip()
    rig.weapon=component(v(0,0,0))
    rig.asset={GetBounds=function() return {Origin=v(35,0,0),BoxExtent=v(30,1,2)} end}
    rig.source={StaticMesh=rig.asset,GetNumMaterials=function() return 0 end,GetOwner=function()return pawn end}
    pickup.runtime={ClearBody=noop,SubmitBlade=function(_,a,b,r) sent={a=a,b=b,r=r} end,
        HasContactWeapon=function()return true end,ResolveVRBladeClash=function(_,actor) clash=actor end,
        QueueVRBladeRecoil=function(_,actor,swing)
            assert(actor==clash and swing>=0)
            recoils=(recoils or 0)+1;last_recoil=swing;return true
        end}
    state.melee_drawn=true
end
function opponent()
    local blade=component(v(35,0,0));blade.bVisible=true
    local owner={}
    local actor={GetCarryComponent=function()return {GetItemVisual=function()return owner end} end}
    bodies={{actor=actor,weapon_checked=true,blade={comp=blade,owner=owner,actor=actor,
             p=v(0,-15,0),q=v(0,15,0),radius=2}}}
    return actor
end
""" + excerpt(profile_start.group(), 'local function update_blade_markers') +
    excerpt('function pickup.suspend_blade()', '-- BP_AnimNotifyGrassCut') +
    excerpt('function Core.world_sweep(', 'wheel.perf=') +
    excerpt('local function update_contact(', 'function pickup.native_weapon_grip(') +
    """
pickup.blade_trace_types=function() return {km=km,sys=sys} end
function load_world()
""" + excerpt('    if state.session_world and state.session_world~=world then', '    if state.cinema_frontend then') + """
end
function step(dt)
    state.ticks=state.ticks+1
    update_contact(pawn,dt or .016)
    assert(not contact.error,contact.error)
end
equip()
pickup.l={};pickup.r={}
step()
assert(sent.a.X==5 and sent.b.X==65 and sent.r==1.5)
local old_profile=rig.guard_profile
world={};load_world()
assert(state.session_world==world and not rig.weapon and not rig.guard_profile and not contact.previous)
equip();wall=true
local before=queries
step()
assert(queries>before and rig.wall_active and rig.stopped_weapon.visible and not rig.weapon.visible)
assert(sent.b.X==39.25 and sent.a.X==-20.75 and sent.r==1.5)
assert(rig.stopped_weapon.pose.Translation.X==-25.75 and rig.guard_profile~=old_profile)
local cached=rig.guard_profile
wall=false
local actor=opponent()
pickup.suspend_blade()
step()
assert(clash==actor and rig.clash_actor==actor and rig.wall_active and rig.stopped_weapon.visible)
assert(sent.b.X<35 and rig.guard_profile==cached)
rig.bow_pose=true
step()
assert(not pickup.blade and not rig.wall_active and rig.weapon.visible and not rig.stopped_weapon.visible)
""")
print('PASS: world replacement, mesh-based blade cache, wall and NPC blade, visible proxy, submitted segment and suspension')


