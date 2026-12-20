"""Exercise the actual wheel and grip code on an isolated tracker, without UEVR."""
from pathlib import Path

from lupa import LuaRuntime


release = Path(__file__).resolve().parents[1]
src = (release / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("wheel={};pickup={l={},r={}}")
for first, last in (
    ("function wheel.close(", "function wheel.definition("),
    ("function wheel.paint_icon(", "function wheel.read_native("),
    ("function wheel.hand_point(", "function pickup.can_stow("),
):
    vm.execute(src[src.index(first):src.index(last)])
for name in ("open_colony_map", "update_colony_map", "menu_step", "step"):
    start = src.index("function pickup." + name + "(")
    vm.execute(src[start:src.index("\nend\n", start) + 4])

vm.execute("""
local function vec(x,y,z) return {x=x,y=y,z=z} end
local function noop() end
engine_vec=vec;diagnostic_vec=function(p)return p end
live=function(x)return type(x)=='table' end
json={dump_file=noop};menu_pointer={};dialogue_input={}
cfg={enabled=true,control_scheme=2}
state={ticks=0}
wheel.models={};wheel.nodes={}
local left,right=vec(52,-12,0),vec(50,14,0)
local tracker={K2_GetComponentLocation=function()return vec(0,0,0)end,
    K2_GetComponentRotation=function()return {Yaw=0,Pitch=0}end,K2_GetComponentToWorld=noop}
stable_body={ready=true,tracker=tracker}
rig={owned={},hand_driver={wrist='w',palm_index='i',palm_pinky='p'},
    clone={GetSocketLocation=function()return left end},
    right_driver={wrist='w',obj={GetSocketLocation=function()return right end}}}
rig.anchors={[rig.clone]={}}
local mathlib={InverseTransformLocation=function(_,_,p)return p end,MakeTransform=function(_,p)return p end}
local instanced=true
local allocations,instances,reads,loads,papers=0,0,0,0,0
local function node()
    allocations=allocations+1
    return {SetCastShadow=noop,SetMobility=noop,SetCollisionEnabled=noop,SetGenerateOverlapEvents=noop,
        SetStaticMesh=function()return true end,K2_AttachToComponent=function()return true end,
        K2_DetachFromComponent=noop,K2_SetWorldLocationAndRotation=function(self,p)self.center=p end,
        SetHiddenInGame=function(self,v)self.hidden=v end,SetVisibility=function(self,v)self.visible=v end,
        K2_SetRelativeLocation=function(self,p)self.offset=p end,SetWorldScale3D=function(self,v)self.scale=v.x end,
        SetTranslucentSortPriority=noop,SetMaterial=noop,AddInstance=function()instances=instances+1 end,
        CreateDynamicMaterialInstance=function(self)
            return {SetVectorParameterValue=noop,SetTextureParameterValue=function(_,key,texture)
                assert(key=='SlateUI');self.texture=texture.path
            end}
        end}
end
StructObject={new=function()return {}end}
uevr={api={add_component_by_class=node,find_uobject=function()
    return {get_class_default_object=function()return mathlib end,bUsedWithInstancedStaticMeshes=instanced}
end}}
function new_visual(_,_,mesh)
    local n=node()
    if mesh.path then assert(mesh.path:find('SM_ItWr_Read_Map_Anim_World'));papers=papers+1
    else rig.owned[n]={SetActorHiddenInGame=function(self,v)self.hidden=v end} end
    return n
end
function destroy_visual(root) assert(rig.owned[root]);rig.owned[root]=nil end
local fail_icon=false
function pickup.ember_asset(kind,path)
    loads=loads+1
    if fail_icon and path:find('T_Icon_Misc') then return end
    return {path=path}
end
pickup.fit_colony_map=noop
pickup.clear_menu=function(h)h.colony_map=nil end
pickup.pouch_step=function()error('shortcut leaked to a world pickup')end
function wheel.native_entries() reads=reads+1;return {[4]={id='Lute'}} end
function wheel.read_icons() reads=reads+1;wheel.ids={[4]='Lute'};wheel.source='native' end
function wheel.icon(id)return {path=id},id end
local pawn={} -- deliberately no GetInventory or world lookup
local function tick(button)
    state.wheel_toggle=button;state.ticks=state.ticks+1
    local before=allocations
    wheel.step(pawn)
    assert(allocations-before<=1)
end
local function grip(side,slot)
    if side=='l' then left=wheel.points[slot] else right=wheel.points[slot] end
    tick();assert(wheel.slot==slot)
    local driver,obj=wheel.hand(side)
    state['grip_'..side]=true;pickup[side].down=false
    pickup.step(pawn,side,driver,obj)
end
local function open_y()
    left=vec(52,-12,0);right=vec(50,14,0)
    state.grip_l=false;state.grip_r=false;state.wheel_command=nil
    tick('menu');assert(wheel.open and wheel.left and #wheel.points==3)
    assert(Core.distance(wheel.pool.root.center,left)<.001 and not wheel.target(left,10))
    for i,pt in ipairs(wheel.points) do
        local off=wheel.pool.menu.nodes[i].offset
        assert(pt.z==off.x and pt.y==left.y+off.y and pt.x==left.x)
    end
end

-- Cold Y must not accept invisible items or look at B's inventory.
fail_icon=true;tick('menu')
assert(wheel.left and allocations==1 and not wheel.target(wheel.points[1],10))
for i=1,30 do tick() end
assert(reads==0 and not wheel.target(wheel.points[1],10) and wheel.target(wheel.points[2],10)==2)
fail_icon=false
for i=1,200 do tick() end
local menu=wheel.pool.menu
assert(menu.warmed and instances==6 and reads==0 and not wheel.nodes[11])
for i,name in ipairs({'T_Icon_Misc','T_Icon_Xbox_Options','T_ItemIcon_ItWr_Map_World'}) do
    assert(menu.nodes[i].visible and menu.nodes[i].texture:find(name) and not menu.nodes[i].hidden)
end
tick('menu');assert(not wheel.open and not wheel.left)
for i=1,90 do tick() end
local a,l,r=allocations,loads,reads
assert(wheel.pool.warmed and instances==26 and r==1)
for i=1,600 do tick() end
assert(a==allocations and l==loads and r==reads)
tick(true);assert(not wheel.left and #wheel.points==10 and not wheel.target(right,10))
assert(wheel.nodes[4].visible and not wheel.nodes[4].hidden and not wheel.nodes[11])
for _,plane in ipairs(menu.planes) do assert(plane.hidden) end
open_y();for _,plane in ipairs(wheel.pool.planes) do assert(plane.hidden) end
right=wheel.points[2];tick();assert(wheel.slot==2 and menu.nodes[2].scale==.0549)
state.wheel_toggle=true;state.grip_r=true
pickup.step(pawn,'r',wheel.hand('r'));assert(not state.wheel_command)
tick(true);assert(wheel.open and not wheel.left and menu.nodes[2].scale==.0423)
tick(true);assert(not wheel.open and a==allocations and l==loads)

for _,side in ipairs({'l','r'}) do
    local prior=papers
    for i,command in ipairs({'inventory','pause'}) do
        open_y();grip(side,i)
        assert(not wheel.open and state.wheel_command==command and papers==prior)
        state.wheel_command=nil
        pickup.step(pawn,side,wheel.hand(side))
        assert(not state.wheel_command)
    end
    open_y()
    if side=='l' then state.grip_r=true;pickup.r.down=false end
    grip(side,3)
    local map=assert(pickup.l.colony_map)
    assert(papers==prior+1 and not wheel.open and not state.wheel_command and map.right_down and map.grip_down==(side=='l'))
    map.retry_at=math.huge;pickup.update_colony_map()
    assert(pickup.l.colony_map==map)
    if side=='l' then assert(pickup.r.down) end
    pickup.l.colony_map=nil
end
open_y();pickup.l.menu_def={};grip('r',3)
assert(wheel.open and not pickup.l.colony_map and papers==2)
grip('r',1);assert(state.wheel_command=='inventory' and pickup.l.menu_def)
pickup.l.menu_def=nil
open_y();pickup.l.colony_map={page_claim=true};grip('r',2)
assert(state.wheel_command=='pause' and pickup.l.colony_map)
pickup.l.colony_map=nil
-- A drawn sword in the right hand must not move Y to that wrist.
state.melee_drawn=true;cfg.weapon_left=false
open_y();assert(wheel.pool.root.center.x==left.x and wheel.pool.root.center.y==left.y)
grip('l',3);assert(pickup.l.colony_map and papers==3)
pickup.l.colony_map=nil;cfg.weapon_left=true
open_y();grip('r',3);assert(not pickup.l.colony_map and wheel.open and papers==3)
tick('menu');state.melee_drawn=false;cfg.weapon_left=false
open_y();state.station_candidate=true;tick();assert(not wheel.open and not state.wheel_command)
state.station_candidate=false;dialogue_input.active=true;tick('menu');assert(not wheel.open)
dialogue_input.active=false

-- Switch schemes in place. The original B centre must reappear with no Y assets.
instanced=false;cfg.control_scheme=1;tick('menu');assert(not wheel.open)
for i=1,80 do tick() end
assert(not wheel.pool.menu and wheel.pool.stock_tiles==11 and wheel.nodes[11].visible)
tick(true);assert(#wheel.points==11 and wheel.target(right,10)==11);tick(true)
cfg.control_scheme=2
for i=1,80 do tick() end
assert(wheel.pool.stock_tiles==10 and wheel.pool.menu.stock_tiles==3 and not wheel.nodes[11])
a,l,r=allocations,loads,reads
for i=1,60 do
    open_y()
    for _,plane in ipairs(wheel.pool.planes) do assert(plane.hidden) end
    for _,plane in ipairs(wheel.pool.menu.planes) do assert(not plane.hidden) end
    tick(true)
    for _,plane in ipairs(wheel.pool.planes) do assert(not plane.hidden) end
    for _,plane in ipairs(wheel.pool.menu.planes) do assert(plane.hidden) end
    tick(true)
end
for i=1,600 do tick() end
assert(a==allocations and l==loads and reads==r+60) -- one inventory snapshot per B press
open_y();stable_body.tracker={};tick()
assert(not wheel.open and not wheel.left and not wheel.pool and not next(rig.owned))
""")
print("PASS 396: left Y, both grips, inventory/pause/map, busy hands, B switches, cold and idle costs, scheme reset")
