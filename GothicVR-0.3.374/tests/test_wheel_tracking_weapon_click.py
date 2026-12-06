from pathlib import Path

from lupa import LuaRuntime


release = Path(__file__).resolve().parents[1]
main = (release / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(main)
lua.execute("""
local input={}
local function packet(buttons,vr,world)
    local g={wButtons=buttons,sThumbRY=1234}
    Core.weapon_click(g,input,vr,world)
    assert(g.sThumbRY==1234)
    return g.wButtons
end
assert(packet(128+256,true,true)==256 and input.weapon_toggle)
input.weapon_toggle=nil
assert(packet(128,true,true)==0 and not input.weapon_toggle)
packet(0,true,true)
assert(packet(128,true,false)==128 and not input.weapon_toggle)
assert(packet(128,true,true)==0 and not input.weapon_toggle)
packet(0,true,true)
assert(packet(128+64,true,true)==64 and not input.weapon_toggle)
assert(packet(128,false,true)==128 and not input.weapon_toggle)
packet(0,true,true)
assert(packet(128,true,true)==0 and input.weapon_toggle)

local function vec(x,y,z) return {x=x,y=y,z=z} end
engine_vec=vec;diagnostic_vec=function(p) return p end
local basis={x=100,y=200,z=150,yaw=0}
local function local_point(t,p)
    local a=math.rad(t.yaw)
    local dx,dy=p.x-t.x,p.y-t.y
    return vec(dx*math.cos(a)+dy*math.sin(a),dy*math.cos(a)-dx*math.sin(a),p.z-t.z)
end
local function world_point(t,p)
    local a=math.rad(t.yaw)
    return vec(t.x+p.x*math.cos(a)-p.y*math.sin(a),t.y+p.x*math.sin(a)+p.y*math.cos(a),t.z+p.z)
end
local tracker={K2_GetComponentToWorld=function() return basis end,
    K2_GetComponentRotation=function() return {Yaw=basis.yaw,Pitch=0} end,
    K2_GetComponentLocation=function() return basis end}
local mathlib={InverseTransformLocation=function(_,t,p) return local_point(t,p) end,
    MakeTransform=function(_,p,rot,scale)return {p=p,scale=scale} end}
local instancing=true
uevr={api={find_uobject=function() return {get_class_default_object=function() return mathlib end,
    bUsedWithInstancedStaticMeshes=instancing} end}}
StructObject={new=function() return {} end}
local owner_count,plane_count,instance_count=0,0,0
local owner={SetActorHiddenInGame=function(self,value) self.hidden=value end}
local function node()
    return {K2_AttachToComponent=function(self,parent,_,location,rotation,scale,weld)
                assert(location==rotation and rotation==scale and not weld)
                assert(location==(parent==tracker and 1 or 2))
                self.parent=parent
                return true
            end,
            K2_DetachFromComponent=function(self,a,b,c) assert(a==1 and b==1 and c==1);self.parent=nil end,
            SetWorldScale3D=function(self,v) self.scale=v.x end,
            K2_SetRelativeLocation=function(self,v) self.offset=v end,
            K2_SetWorldLocationAndRotation=function(self,pos)self.point=local_point(basis,pos)end,
            SetMobility=function()end,SetCollisionEnabled=function(_,v)assert(v==0)end,
            SetGenerateOverlapEvents=function(_,v)assert(not v)end,SetStaticMesh=function()return true end,
            SetMaterial=function(self,i,mid)assert(i==0 and mid);self.mid=mid end,
            SetCastShadow=function(_,v)assert(not v)end,
            AddInstance=function(self,t,world)
                assert(not world and t.p.z<0 and t.scale.x<.08)
                local radius=math.sqrt(t.p.x*t.p.x+t.p.y*t.p.y)
                assert(radius==0 or math.abs(radius-16.2)<.001)
                local width=radius==0 and .0666 or .0576
                if t.p.z==-.10 then width=width-.0027 end
                assert(math.abs(t.scale.x-width)<.00001)
                instance_count=instance_count+1
            end,
            SetTranslucentSortPriority=function(_,priority)assert(priority<0)end,
            CreateDynamicMaterialInstance=function() return {SetVectorParameterValue=function(_,name,tint)
                assert(name=='TintColorAndOpacity' and tint.R<.5 and tint.A<1)
            end,SetTextureParameterValue=function(_,name,texture)
                assert(name=='SlateUI' and (texture.map or texture.white or texture.item or texture.stock))
            end} end,
            SetHiddenInGame=function() end,SetVisibility=function(self,v) self.visible=v end}
end
new_visual=function()
    owner_count=owner_count+1;local root=node();rig.owned[root]=owner;return root
end
destroy_visual=function(root)assert(rig.owned[root]==owner);rig.owned[root]=nil end
uevr.api.add_component_by_class=function(_,parent)
    assert(parent==owner);plane_count=plane_count+1;return node()
end
local hand=vec(150,200,150)
rig={owned={},right_driver={wrist='w',obj={GetSocketLocation=function() return hand end}}}
stable_body={ready=true,tracker=tracker};dialogue_input={};state={ticks=1}
wheel={nodes={},models={},read_icons=function() wheel.ids={[4]='Lute'} end,
    native_entries=function() return {[4]={id='Lute',cls={}}} end,
    icon=function(id) if not id then return nil,'' end
        if id=='Lute' then return {item=true},'Texture2D lute' end
        assert(id=='ItWr_Map_World');return {map=true},'Texture2D map' end}
pickup={ember_asset=function(_,path)
    if path:find('T_InventorySlot_Default') then return {stock=true} end
    assert(path:find('WhiteSquareTexture'));return {white=true} end}
live=function(o) return type(o)=='table' end
function test_motion()
    local pawn={}
    for tick=1,160 do
        state.ticks=tick
        local before=owner_count+plane_count
        wheel.step(pawn)
        assert(owner_count+plane_count-before<=1 and owner.hidden and not wheel.open)
    end
    assert(wheel.pool.warmed and instance_count==22)
    state.wheel_toggle=true;wheel.step(pawn)
    assert(wheel.open and wheel.slot==11 and wheel.nodes[11].visible and not wheel.nodes[5])
    assert(owner_count==1 and plane_count==4 and wheel.nodes[4].parent==wheel.pool.root)
    local center=wheel.points[11]
    assert(Core.distance(center,local_point(basis,hand))<.001)
    for i=1,10 do assert(math.abs(Core.distance(center,wheel.points[i])-16.2)<.001) end
    local first=wheel.points[1]
    hand=world_point(basis,vec(first.x,first.y,first.z+7.9));wheel.step(pawn)
    assert(not wheel.slot) -- the empty card does not intercept the hand
    local near=wheel.points[4]
    basis.x=600;basis.y=-100;basis.yaw=100
    wheel.step(pawn)
    assert(not wheel.slot and wheel.pool.tiles==2)
    hand=world_point(basis,wheel.points[4])
    wheel.step(pawn)
    assert(wheel.slot==4 and wheel.nodes[4].scale==.0549 and wheel.nodes[11].scale==.0423)
    assert(Core.distance(wheel.hand_point(rig.right_driver.obj,'w'),near)<.001)
    state.wheel_toggle=true;wheel.step(pawn)
    assert(not wheel.open and owner.hidden and wheel.nodes[4].scale==.0423 and not wheel.pool.root.parent)
    hand=world_point(basis,vec(62,12,0));state.wheel_toggle=true;wheel.step(pawn)
    assert(owner_count==1 and plane_count==4 and not owner.hidden and wheel.slot==11)
    assert(Core.distance(wheel.points[11],local_point(basis,hand))<.001)
    stable_body.tracker={};wheel.step(pawn)
    assert(not wheel.open and not wheel.pool and not next(rig.owned) and not next(wheel.nodes))
    -- A press during a brand-new session must never allocate eleven planes
    -- synchronously. It places the input targets immediately.
    stable_body.tracker=tracker;state.wheel_toggle=true;wheel.step(pawn)
    assert(wheel.open and wheel.open_measure.cold and #wheel.points==11)
    assert(owner_count==2 and plane_count==4 and wheel.open_measure.primed_nodes==0)
    wheel.step(pawn)
    assert(plane_count==5 and wheel.pool.map and wheel.nodes[11].visible)
    -- No cooked instancing permutation: use one ordinary card per tick,
    -- all sharing the native inventory-slot texture and material.
    instancing=false
    for tick=161,190 do
        state.ticks=tick;local before=plane_count
        wheel.step(pawn);assert(plane_count-before<=1)
    end
    assert(wheel.pool.stock_tiles==11 and wheel.pool.warmed and wheel.pool.tiles==2)
    assert(instance_count==22 and plane_count==17 and wheel.nodes[4].visible)
end
""")
lua.execute(main[main.index("function wheel.paint_icon("):main.index("function wheel.read_native(")])
lua.execute(main[main.index("function wheel.close("):main.index("function wheel.definition(")])
lua.execute(main[main.index("function wheel.hand_point("):main.index("function pickup.can_stow(")])
lua.execute("test_motion()")
print("PASS: opening wrist offset, moving head/travel, matching grip and hover; R3 edge and menu transition")
