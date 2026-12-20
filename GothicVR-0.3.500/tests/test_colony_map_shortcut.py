from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text('utf-8')
lua = LuaRuntime()
lua.execute("""
clock=0;os={clock=function()return clock end}
last={};json={dump_file=function(_,row) last=row end}
state={ticks=10};cfg={enabled=true};dialogue_input={};menu_pointer={};pickup={l={},r={}}
Core={colony_map_fingers={}};stable_body={}
function live(v)return type(v)=='table' end
function engine_vec(x,y,z)return {X=x,Y=y,Z=z} end
function diagnostic_vec(v)return {x=v.X,y=v.Y,z=v.Z} end
function bone_named(_,name)return name end
local joints={w=engine_vec(0,0,0),i=engine_vec(8,3,0),p=engine_vec(8,-3,0),
    thumb_03_l=engine_vec(10,3,2),index_03_l=engine_vec(10,3,0)}
local obj={GetSocketLocation=function(_,name)return assert(joints[name]) end}
function curl_fingers(_,_,_,side)assert(side=='l' and state.item_grip_l==Core.colony_map_fingers) end
rig={clone=obj,anchors={[obj]={}},hand_driver={wrist='w',palm_index='i',palm_pinky='p'},owned={}}
wheel={close=function()wheel.open=false end};local paper;local actor={}
function new_visual(pawn,kind,mesh)
    assert(kind=='StaticMeshComponent' and mesh.name:match('SM_ItWr_Read_Map_Anim_World$'))
    paper={K2_AttachToComponent=function(_,p)return p==rig.anchors[obj] end,
        SetHiddenInGame=function(_,v)assert(not v)end,SetVisibility=function(_,v)assert(v)end,
        K2_SetWorldTransform=function(_,t)last_pose=t end}
    rig.owned[paper]=actor
    return paper
end
removed=0;function destroy_visual(p)assert(p==paper);removed=removed+1 end
pickup.ember_asset=function(kind,name)assert(kind=='StaticMesh');return {name=name} end
sent=0;fail=false
local hud={OpenMapMenu=function()assert(not fail);sent=sent+1 end}
local pc={GetPlayerWidget=function()return hud end}
local km={}
function km:MakeRotFromXY(e,s)
    assert(math.abs(e.X*s.X+e.Y*s.Y+e.Z*s.Z)<1e-6)
    return {e,s,engine_vec(e.Y*s.Z-e.Z*s.Y,e.Z*s.X-e.X*s.Z,e.X*s.Y-e.Y*s.X)}
end
function km:MakeTransform(p,r,s)return {p=p,r=r,s=s} end
function km:TransformLocation(t,v)
    local p={}
    for _,axis in ipairs({'X','Y','Z'}) do
        p[axis]=t.p[axis]+t.r[1][axis]*v.X*t.s.X+t.r[2][axis]*v.Y*t.s.Y+t.r[3][axis]*v.Z*t.s.Z
    end
    return p
end
function check_pose(sx,sy,sz)
    local p=km:TransformLocation(last_pose,engine_vec(-13.5,7.59,.80))
    assert(math.abs(p.X-10)+math.abs(p.Y-3)+math.abs(p.Z-1)<1e-6)
    assert(last_pose.s.X==(sx or 2) and last_pose.s.Y==(sy or 2) and last_pose.s.Z==(sz or 2))
end
StructObject={new=function()return {} end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end} end,
    get_player_controller=function(_,index)assert(index==0);return pc end}}
""")
lua.execute(source[source.index('function Core.relative('):source.index('function Core.speed(')])
lua.execute(source[source.index('function Core.surface_normal('):source.index('function Core.hand_strike(')])
lua.execute(source[source.index('function pickup.close_colony_ink(map)'):source.index('function pickup.track_throw(')])
lua.execute(source[source.index('function pickup.fit_colony_map('):source.index('function pickup.menu_step(')])
lua.execute("""
local pawn={K2_GetActorRotation=function()return {Yaw=0} end}
Core.at_station=function()return false end
pickup.inventory_bridge=function()return {}end
closed_ink=0
pickup.paper_ink={
    open=function(m)m.ink={};assert(not fail) end,
    close=function(m,destroy)
        assert(m.ink and not m.ink.closed and destroy==destroy_visual)
        m.ink.closed=true;closed_ink=closed_ink+1
    end,
    update=function(m)if ready then return {stage='printed'} end end
}
wheel.open=true;pickup.l.actor={};pickup.open_colony_map(pawn)
assert(wheel.open and not pickup.l.colony_map and sent==0)
pickup.l.actor=nil;state.grip_l=true;pickup.open_colony_map(pawn);assert(not wheel.open and sent==0)
check_pose()
assert(last_pose.r[1].Y==1 and math.abs(last_pose.r[2].X+math.cos(math.rad(10)))<1e-6 and last_pose.r[2].Z>0)
pickup.update_colony_map();assert(last.stage=='paper_held' and pickup.l.colony_map and removed==0)
ready=true;pickup.update_colony_map();assert(last.stage=='printed' and pickup.l.colony_map.printed)
assert(not menu_pointer.handheld_map_page and not menu_pointer.widget_menu)
state.grip_l=false;clock=20;pickup.update_colony_map()
state.grip_l=true;pickup.update_colony_map();assert(removed==1 and not pickup.l.colony_map)
assert(closed_ink==1 and state.item_grip_l==nil and sent==0)
pickup.l.forearm={a={x=0,y=0,z=0},b={x=0,y=0,z=15},tick=10,active=true,obj=rig.clone}
pickup.open_colony_map(pawn);clock=26;ready=false;pickup.update_colony_map()
check_pose()
assert(last_pose.r[1].Y==1 and math.abs(last_pose.r[2].Z+math.cos(math.rad(10)))<1e-6)
assert(last.stage=='waiting_texture' and removed==1 and pickup.l.colony_map)
clock=40;pickup.update_colony_map();assert(removed==1 and pickup.l.colony_map)
ready=true;pickup.update_colony_map();assert(last.stage=='printed' and pickup.l.colony_map.printed)
state.grip_l=false;pickup.update_colony_map();state.grip_l=true;pickup.update_colony_map()
assert(removed==2 and not pickup.l.colony_map)
fail=true;pickup.open_colony_map(pawn);pickup.update_colony_map()
assert(last.stage=='paper_fallback' and removed==2 and pickup.l.colony_map and not pickup.l.colony_map.ink and closed_ink==3)
clock=51;fail=false;pickup.update_colony_map()
assert(last.stage=='printed' and removed==2 and sent==0)
-- Native looting can start while the player is holding a map. It keeps
-- ownership of its input and the private render resources are released once.
local body_loot={name='W_LootContainer_Corpse_C'}
menu_pointer.widget_menu=body_loot
pickup.update_colony_map();pickup.update_colony_map()
assert(menu_pointer.widget_menu==body_loot and removed==3 and closed_ink==4 and not pickup.l.colony_map)
menu_pointer.widget_menu=nil;state.seated=true;state.native_hands='sit';pickup.open_colony_map(pawn);pickup.update_colony_map();assert(pickup.l.colony_map)
state.session_pawn={};pickup.update_colony_map()
assert(removed==4 and closed_ink==5 and not pickup.l.colony_map)
-- The attachment must anchor the same actual pinch at every physical sheet size.
for _,scale in ipairs({engine_vec(23.4/26.7,32.76/18,2),engine_vec(1.25,1.25,2),engine_vec(2,2,2)}) do
    local doc={HeldSheetScale=function()return scale end}
    pickup.fit_colony_map({K2_SetWorldTransform=function(_,t)last_pose=t end},rig.clone,rig.hand_driver,pawn,doc)
    check_pose(scale.X,scale.Y,scale.Z)
end
""")
