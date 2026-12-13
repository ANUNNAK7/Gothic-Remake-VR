"""Run the 355 pickup/release paths with tracked palms and a native part stand-in."""
from pathlib import Path
from lupa import LuaRuntime

build=Path(__file__).resolve().parents[1]
src=(build/"scripts/gothic_vr.lua").read_text("utf8")
def block(a,b):return src[src.index(a):src.index(b,src.index(a))]
lua=LuaRuntime()
lua.execute("""
state={hmd_active=true};cfg={enabled=true};pickup={l={},r={},grips={unclassified={}}}
rig={anchors={}};menu_pointer={};dialogue_input={};wheel={};Core={}
function live(x)return x and not x.dead end
function engine_vec(x,y,z)return {X=x,Y=y,Z=z}end
function diagnostic_vec(p)return {x=p.X,y=p.Y,z=p.Z} end
function Core.distance(a,b)return ((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)^.5 end
function Core.rebase_point(p)error('visual grip is already in displayed world space')end
function Core.relative(a,b)return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}end
function Core.melee_hand_free(s,armed,left,support)return not (armed and s==(left and 'l' or 'r')) and not (support and support.side==s) end
function bone_named(obj,name)return name end
function pickup.tracked_body_rotation(a)error('controller basis cannot position the visible grip')end
function pickup.clear_menu(h)state.cleaned=(state.cleaned or 0)+1 end
pawn={};obj={};rig.anchors[obj]={};driver={wrist='wrist',palm_index='index'}
function obj:GetSocketLocation(b)return engine_vec(b=='index' and 10 or 0,0,0)end
function obj:GetSocketRotation(b)assert(b==driver.wrist);return {Yaw=15}end
part={RootComponent={}}
function part:BindLoosePalm(i,source,b)assert(source==obj and b==driver.wrist);self.bound=i;self.binds=(self.binds or 0)+1 end
function part:MoveLooseGrip(i,p,r) assert(self.bound==i);self.updates=(self.updates or 0)+1;assert(p.X==4.5 and r.Yaw==15);return true end
function part:ReleaseLooseGrip(i)assert(i==self.holding);self.releases=(self.releases or 0)+1;self.holding=nil end
parts={gap=3}
function parts:GrabNear(i,p,gap)if gap>self.gap then part.holding=i;return part end end
pickup.runtime={LooseParts=parts};pickup.runtime_pawn=pawn
""")
lua.execute(block('function pickup.adopt_part(','function pickup.step('))
lua.execute(block('function pickup.release(h,','    local reading=h.throw_motion')+'end')
lua.execute(block('function pickup.step(pawn,','    if h.swept_grip and h.swept_grip.actor~=h.actor')+'end')
lua.execute("""
for _,side in ipairs({'l','r'}) do
    local h=pickup[side];cfg.weapon_left=side=='r';state.melee_drawn=true
    assert(not pickup.grab_part(pawn,h,side,driver,obj,2))
    assert(not pickup.grab_part(pawn,h,side,driver,obj,5,{x=6,y=0,z=0}))
    wheel.open=true;assert(not pickup.grab_part(pawn,h,side,driver,obj,5));wheel.open=false
    cfg.weapon_left=not cfg.weapon_left;assert(not pickup.grab_part(pawn,h,side,driver,obj,5));cfg.weapon_left=not cfg.weapon_left
    assert(pickup.grab_part(pawn,h,side,driver,obj,5) and h.actor==part and h.loose_part==part)
    state['control_grip_'..side]=true;pickup.step(pawn,side,driver,obj);assert(h.down and h.actor==part)
    state['control_grip_'..side]=false;pickup.step(pawn,side,driver,obj);assert(not h.down and not h.actor and not h.loose_part)
    assert(pickup.grab_part(pawn,h,side,driver,obj,5))
    state['control_grip_'..side]=true;state.loading=true;pickup.step(pawn,side,driver,obj)
    assert(not h.actor and not h.loose_part);state.loading=false
end
assert(part.releases==4 and state.cleaned==4 and part.binds==4)
for _,side in ipairs({'l','r'}) do
    local h=pickup[side];cfg.weapon_left=side=='r'
    local index=side=='l' and 0 or 1
    -- Existing grip transferred by Runtime: the button is already held.
    part.holding=index;part.bound=nil;pickup.adopt_part(h,side,part)
    state['control_grip_'..side]=true;pickup.step(pawn,side,driver,obj)
    assert(h.loose_source==obj and part.bound==index)
    local n=part.binds
    pickup.step(pawn,side,driver,obj);assert(part.binds==n)
    state['control_grip_'..side]=false;pickup.step(pawn,side,driver,obj)
    assert(not h.loose_source and not h.actor)
end
assert(part.releases==6 and state.cleaned==6)
""")
lua.execute(block("function pickup.pull(h,","-- A pouch is"))
lua.execute("""
local corpse={}
function corpse:GetSocketLocation()return engine_vec(1,2,3) end
function corpse:GetSocketTransform()return {} end
function corpse:DoesSocketExist()return true end
local mathlib={InverseTransformLocation=function(_,t,p)return p end,TransformLocation=function(_,t,p)return p end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return mathlib end} end}}
local g={actor={Mesh=corpse},mesh={dead=true},body={},was_downed=true,point={x=2,y=2,z=3},bone='pelvis',offset={x=1,y=0,z=0}}
local h={npc=g}
function pickup.runtime:VRGripDisposition()return self.mode end
function pickup.runtime:GetVRGripPoint(_,__,p)return p end
function pickup.body_input(s,grab)assert(grab==g and grab.mesh==corpse and grab.local_point.x==2)end
pickup.runtime.mode=0;pickup.pull(h,{x=2,y=2,z=3},.02,'r');assert(h.npc==g)
pickup.runtime.mode=1;pickup.pull(h,{x=2,y=2,z=3},.02,'r');assert(h.npc==nil)
""")
print("OK: either free hand, nearest surface, UI, tracked hold/physical release, corpse mesh handoff")
