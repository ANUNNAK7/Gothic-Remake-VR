"""Check the line shown in the world and the hit used by Slate against the same panel."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text("utf8")
vm = LuaRuntime(unpack_returned_tuples=True)
vm.globals().pointer_src = (root / "scripts/gothic_menu_pointer.lua").read_text("utf8")
vm.globals().menu_pointer = vm.execute(vm.globals().pointer_src)
vm.execute("""
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function live(obj) return obj~=nil end
UEVR_Vector3f={new=function()return {x=0,y=0,z=0,w=0} end};UEVR_Quaternionf=UEVR_Vector3f
local origin=engine_vec(1000,500,700)
local hand=engine_vec(1020,520,690)
local forward=engine_vec(1,0,0)
local yaw=0
local units=100
local tracked=true
local writes,shows,spawns=0,0,0
function menu_pointer.setting(key) assert(key=='VR_WorldScale');return tostring(units/100) end
pawn={K2_GetActorLocation=function()return origin end,get_outer=function()return {WorldSettings={WorldToMeters=100}} end}
pc={}
vr={get_right_controller_index=function()return 2 end,get_hmd_index=function()return 0 end,
    -- Legacy loader reports an upward-tilted raw pose. The bound component
    -- already uses the device's aim orientation and attachment smoothing.
    get_pose=function(index,p,q)
        if index==2 and tracked then
            p.x,p.y,p.z=.2,-.1,-.2
            q.x,q.y,q.z,q.w=math.sin(math.rad(15)),0,0,math.cos(math.rad(15))
        elseif index==0 then
            p.x,p.y,p.z=.3,.5,-.4;q.x,q.y,q.z,q.w=0,math.sin(-yaw/2),0,math.cos(-yaw/2)
        end
    end}
function bind_visual(obj,which) obj.device=which end
local function inverse(v) return engine_vec(v.X*math.cos(yaw)+v.Y*math.sin(yaw),
    -v.X*math.sin(yaw)+v.Y*math.cos(yaw),v.Z) end
local km={InverseTransformLocation=function(_,_,v)
        return inverse(engine_vec(v.X-origin.X,v.Y-origin.Y,v.Z-origin.Z)) end,
    InverseTransformDirection=function(_,_,v)return inverse(v) end,
    TransformDirection=function(_,_,v)return engine_vec(v.X*math.cos(yaw)-v.Y*math.sin(yaw),
        v.X*math.sin(yaw)+v.Y*math.cos(yaw),v.Z) end,
    MakeTransform=function(_,loc,rot,scale)return {loc=loc,dir=rot,scale=scale} end,
    FindLookAtRotation=function(_,a,b)return engine_vec(b.X-a.X,b.Y-a.Y,b.Z-a.Z) end}
uevr={api={get_local_pawn=function()return pawn end,find_uobject=function(_,path)
    if path:find('KismetMathLibrary',1,true) then return {get_class_default_object=function()return km end} end
    return path end}}
StructObject={new=function()return {}end}
function new_visual()
    spawns=spawns+1
    return {SetCastShadow=function()end,SetHiddenInGame=function()end,
        K2_GetComponentLocation=function(o)assert(o.device==1);return hand end,
        GetForwardVector=function(o)assert(o.device==1);return forward end,
        K2_GetComponentToWorld=function(o)assert(o.device==2);return {} end,
        K2_SetWorldTransform=function(_,pose)last=pose;writes=writes+1 end,
        SetVisibility=function(_,show)if show then shows=shows+1 end end}
end
""" + src[src.index("function menu_pointer.hide()"):src.index("pickup.leg_animation={}")] + """
local base={x=.3,y=.5,z=-.4}
local q={x=0,y=0,z=0,w=1}
local function near(a,b) assert(math.abs(a-b)<.00001,tostring(a)..' / '..tostring(b)) end
local function check()
    local p,d,line=menu_pointer.scene_ray(pc)
    local u,v,t=menu_pointer.project(p,d,base,q,2,2,1.6,0,0)
    assert(u and v and t)
    menu_pointer.draw_ray(line,t)
    -- Reconstruct the visible cube's forward end independently in world units.
    local length=math.sqrt(last.dir.X^2+last.dir.Y^2+last.dir.Z^2)
    local half=last.scale.X*50/length
    near(last.loc.X+last.dir.X*half,origin.X+2*units)
    near(last.loc.Y+last.dir.Y*half,origin.Y+(u-.5)*3.2*units)
    near(last.loc.Z+last.dir.Z*half,origin.Z+(.5-v)*2*units)
    return u,v
end
assert(menu_pointer.scene_ray(pc)==nil)
for i=1,120 do check() end
assert(writes==1 and shows==1 and spawns==3)
local u,v=check();near(v,.55);near(u,.5625)
-- Raw 30-degree pitch at the same origin would point far above this cell.
local raw=menu_pointer.controller_ray(vr)
local _,raw_v=menu_pointer.project({x=.5,y=.4,z=-.6},menu_pointer.rotate({x=.258819,y=0,z=0,w=.965926},
    {x=0,y=0,z=-1}),base,q,2,2,1.6,0,0)
assert(raw and raw_v and v-raw_v>.5)
for _,size in ipairs({75,100,125}) do
    units=size;menu_pointer.scale_due=nil
    for _,angle in ipairs({-.48,0,.7}) do
        yaw=angle
        for _,pitch in ipairs({-.3,0,.3}) do
            forward=engine_vec(math.cos(pitch),0,math.sin(pitch));check()
        end
    end
end
-- Explicit aim on newer bindings, stale input and reconnect.
vr.get_aim_pose=vr.get_pose;check();tracked=false;assert(not menu_pointer.scene_ray(pc))
menu_pointer.hide();tracked=true;check();assert(shows==2)
-- The actual UI update must deliver the pixel under that visible end to Slate.
local old=menu_pointer
uevr.params={vr=vr,functions={is_drawing_ui=function()return false end}}
uevr.api.get_player_controller=function()return pc end
vr.is_runtime_ready=function()return true end;vr.is_hmd_active=vr.is_runtime_ready
vr.get_ui_width=function()return 1920 end;vr.get_ui_height=function()return 1200 end
vr.get_mod_value=function(_,key) if key=='VR_WorldScale' then return '1' end end
vr.set_mod_value=function()end
local out
json={dump_file=function(name,v)if name=='gothic_vr_mouse.json' then out=v end end}
pc.SetMouseLocation=function(_,x,y)pc.mx,pc.my=x,y end
menu_pointer=assert(load(pointer_src))()
local m=menu_pointer
m.scene_ray,m.draw_ray,m.hide=old.scene_ray,old.draw_ray,old.hide
m.layout_lib={GetViewportSize=function()return {X=1440,Y=900}end}
m.placement={close=function()end,panel=function()return {origin=base,q=q,d=2,x=0,y=0,size=2}end}
local page={};local mounted=true
m.scan=function()m.widget_kind=mounted and 'inventory';m.widget_mounted=mounted;m.widget=mounted and page;return mounted end
local function tick()
    m.scan_time=1;m.input_age=0;m.update(.04,true,false)
end
units=100;yaw=.35;forward=engine_vec(1,0,0)
tick();tick();m.trigger=0;tick()
local function verify_out()
    assert(out.active and pc.bShowMouseCursor)
    near(pc.mx,math.floor(out.u*1439+.5));near(pc.my,math.floor(out.v*899+.5))
    local size=math.sqrt(last.dir.X^2+last.dir.Y^2+last.dir.Z^2)
    local half=last.scale.X*50/size
    near(last.loc.Y+last.dir.Y*half,origin.Y+(out.u-.5)*3.2*units)
    near(last.loc.Z+last.dir.Z*half,origin.Z+(.5-out.v)*2*units)
end
verify_out()
local first=out.u
hand=engine_vec(hand.X,hand.Y+.2,hand.Z+.1)
m.trigger=200;tick();assert(out.down and out.u==first);verify_out()
hand=engine_vec(hand.X,hand.Y+6,hand.Z+3);tick();assert(out.u>first);verify_out()
mounted=false;tick();assert(not out.active and not out.down and not m.beam_shown)
for i=1,20 do tick() end
assert(not m.active and not m.requested);mounted=true;tick();verify_out()
""")
print("PASS: visible world endpoint matches the Slate cursor at three scales, three head yaws and three hand pitches")
