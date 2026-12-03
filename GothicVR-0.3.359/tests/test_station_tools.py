from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.globals().tools_source = (root / "scripts/gothic_station_tools.lua").read_bytes()
lua.globals().profile_scripts = (root / "scripts").as_posix()
lua.execute("""
function V(x,y,z) return {X=x,Y=y,Z=z} end
local function rot() return {Roll=0,Pitch=0,Yaw=0} end
local function frame(p,r,s) return {Translation=p,Rotation=r or rot(),Scale3D=s or V(1,1,1)} end
local km={
    MakeTransform=function(_,p,r,s)return frame(p,r,s) end,
    Quat_Rotator=function(_,q)return q end,
    TransformRotation=function(_,t,r)return {Pitch=0,Roll=0,Yaw=t.Rotation.Yaw+r.Yaw}end,
    InverseTransformRotation=function(_,t,r)return {Pitch=0,Roll=0,Yaw=r.Yaw-t.Rotation.Yaw}end,
    ComposeTransforms=function(_,a,b)return frame(b.Translation,a.Rotation) end,
    InvertTransform=function(_,a)return a end,
    TransformLocation=function(_,a,p)return V(a.Translation.X+p.X*a.Scale3D.X,a.Translation.Y+p.Y*a.Scale3D.Y,a.Translation.Z+p.Z*a.Scale3D.Z) end,
    TransformDirection=function(_,a,p)return p end, InverseTransformDirection=function(_,a,p)return p end,
    MakeRotator=function(_,r,p,y)return {Roll=r,Pitch=p,Yaw=y} end, MakeRotFromZX=rot,MakeRotFromXY=rot,
    ComposeRotators=function(_,a,b)return {Roll=b.Roll,Pitch=b.Pitch,Yaw=a.Yaw+b.Yaw}end,
}
local function bounds()return {Origin=V(0,0,0),BoxExtent=V(20,20,20)}end
-- Match the live UObject API: assets/actors expose get_full_name, not get_name.
function mesh(name) return {get_full_name=function()return 'StaticMesh /Game/Station.'..name end,GetBounds=bounds} end
local function component(name,pos)
    return {StaticMesh=mesh(name),p=pos or V(0,0,0),bVisible=true,RelativeRotation=rot(),GetNumChildrenComponents=function()return 0 end,
        is_a=function(_,cls)return cls=='StaticMeshComponent' end,
        K2_GetComponentToWorld=function(s)return frame(s.p)end,K2_GetComponentLocation=function(s)return s.p end,
        K2_GetComponentRotation=rot,K2_SetRelativeRotation=function(s,r)s.RelativeRotation=r end,
        SetVisibility=function(s,b)s.bVisible=b end}
end
local function actor(list)
    return {get_full_name=function()return 'Actor /Game/Test:PersistentLevel.station' end,K2_GetComponentsByClass=function()return list or {} end,
        GetActorForwardVector=function()return V(1,0,0)end,K2_GetActorLocation=function()return V(0,0,0)end}
end
local function noop()end
local made={}
uevr={api={find_uobject=function(_,p)
        if p:find('KismetMathLibrary') then return {get_class_default_object=function()return km end} end
        return p:match('%.([^%.]+)$')
    end,add_component_by_class=function(_,owner)
        local c={GetOwner=function()return owner end,SetVisibility=function(s,b)s.bVisible=b end,SetMobility=noop,SetCollisionEnabled=noop,
            SetGenerateOverlapEvents=noop,SetCastShadow=noop,SetOwnerNoSee=noop,SetHiddenInGame=noop,
            SetStaticMesh=function(s,b)s.StaticMesh=b;return true end,
            K2_AttachToComponent=function(s,p)s.parent=p;return true end,
            SetAbsolute=function(s,loc,rot,sc)assert(not loc and not rot and sc);s.world_scale=sc end,
            K2_SetWorldTransform=function(s,t)s.t=t;s.parent_x=s.parent.x end,
            K2_GetComponentToWorld=function(s)
                local p=s.t.Translation
                return frame(V(p.X+s.parent.x-s.parent_x,p.Y,p.Z),s.t.Rotation,s.t.Scale3D)
            end,K2_SetRelativeTransform=function(s,t)s.t=t end,
            K2_SetRelativeLocation=function(s,p)s.t.Translation=p end,
            K2_DestroyComponent=function(s)s.dead=true end}
        made[#made+1]=c;return c
    end}}
StructObject={new=function()return {}end}
local fx
package.preload.gothic_station_effects=function() return {new=function()
    fx={events={},update=function(s,k,m,active)s.active=active end,
        trigger=function(s,event)assert(event~='stir' or s.active);s.events[event]=(s.events[event] or 0)+1 end,
        reset=function(s,b)s.reset_safe=b end}
    return fx
end}end
-- The profile path is available at script startup, and absent inside game ticks.
package.path=profile_scripts..'/?.lua'
tools=assert(load(tools_source))()
package.path='';package.cpath=''
package.preload.gothic_station_effects=nil
package.loaded.gothic_station_effects=nil;package.loaded.gothic_station_alchemy=nil
local reports={}
json={dump_file=function(_,r)reports[#reports+1]=r end}
local function hand(p)
    return {p=p,GetSocketTransform=function(s)return frame(s.p,s.wrist) end,
        K2_GetComponentToWorld=function(s)return frame(s.p,s.component) end}
end
local lc,rc=hand(V(-80,0,120)),hand(V(4,0,4))
local original=component('sm_itmi_stuff_pan_01')
local fire=component('sm_pan_fire_01',V(0,0,20))
local joint={to_string=function()return 'index_01_r' end}
local ctx={kind='pan',pawn=actor(),station=actor({fire,original}),left=lc,right=rc,left_wrist='l',right_wrist='r',right_joints={{bone=joint}},
    mesh={GetSocketTransform=function(_,n,space)
            if n==joint then assert(space==3);return frame(rc.p,{X=.22,Y=0,Z=0,W=.976}) end
            return frame(n=='l' and lc.p or rc.p,{Yaw=37,Pitch=0,Roll=0}) end,
        DoesSocketExist=function(_,n)return n=='weapon_r' end,
        children={},GetNumChildrenComponents=function(s)return #s.children end,
        GetChildComponent=function(s,i)return s.children[i+1] end,is_a=function()return false end},
    live=function(o)return type(o)=='table' and not o.dead end,asset=function(_,path)return mesh(path)end,vec=V,dt=1/45}
local function tracker()
    local owner=actor()
    return {x=0,GetOwner=function()return owner end}
end
ctx.left_anchor,ctx.right_anchor=tracker(),tracker()
assert(tools.classify('NH_Interact_Campfire_Montage','')=='pan')
assert(tools.classify('NH_Interact_Cauldron_Montage','')=='pot')
assert(tools.classify('NH_Interact_AlchemyLab_Montage','')=='alchemy')
assert(not tools.classify('NH_SitDown_Bench',''))
local function step()assert(tools.update(ctx),reports[#reports] and reports[#reports].error)end
step();assert(#made==7 and not original.bVisible and fx.active)
local pan_l,pan_r=tools.poses()
assert(not pan_l and pan_r.side=='r' and pan_r.wrist.Yaw==37 and pan_r.fingers.index_01_r.x==.22)
rc.wrist={Yaw=37,Pitch=0,Roll=0};step();assert(made[1].t.Rotation.Yaw==0)
rc.component={Yaw=25,Pitch=0,Roll=0};step();assert(made[1].t.Rotation.Yaw==25)
local function check_food()
    for i=2,7 do
        local piece=made[i]
        assert(piece.parent==made[1] and piece.bVisible)
        local a=piece.t.Translation
        assert(a.Y^2+(a.Z-41)^2<14^2)
        for j=2,i-1 do
            local b=made[j].t.Translation
            assert((a.Y-b.Y)^2+(a.Z-b.Z)^2>6.2^2,'meat overlapped in the bowl')
        end
    end
end
check_food()
assert(made[1].parent==ctx.right_anchor and made[1]:GetOwner()==ctx.right_anchor:GetOwner() and made[1].world_scale)
-- The controller can move between the game tick and the eye render.
local at_tick=made[1]:K2_GetComponentToWorld().Translation.X
ctx.right_anchor.x=18;assert(made[1]:K2_GetComponentToWorld().Translation.X==at_tick+18)
ctx.right_anchor.x=0
local l,r=tools.grips();assert(not l and r)
local x=made[2].t.Translation.Y
local late=component('sm_itmi_stuff_pan_01')
ctx.mesh.children={late}
local excursion=0
for i=1,100 do
    rc.p=V(4+i*2,i*2,4+i%12);step();check_food()
    excursion=math.max(excursion,math.abs(made[2].t.Translation.Y-x))
end
assert(not late.bVisible,'stock attachment remained visible')
assert(not fx.active,'pan remained hot away from fire')
assert(excursion>.1,'meat stayed still')
-- A cosmetic backend exception during cooking must not remove the held pan.
fx.update=function()error('audio unavailable')end
step();assert(made[1].bVisible and not made[1].dead and fx.reset_safe and not original.bVisible)
tools.reset();assert(late.bVisible and original.bVisible and made[7].dead and fx.reset_safe)
ctx.mesh.children={}
local soup=component('plane_simple2',V(0,0,75));local spoon=component('sm_cauldron_coop')
local original_soup,stock_writes=mesh('MI_Soup'),0
local game_mid={Parent=original_soup,SetVectorParameterValue=function()stock_writes=stock_writes+1 end}
soup.material=game_mid
soup.GetMaterial=function(s)return s.material end
soup.SetMaterial=function(s,_,m)s.material=m end
soup.CreateDynamicMaterialInstance=function(s,index,source)
    assert(index==0 and source==original_soup)
    s.material={SetVectorParameterValue=function(m,key,c)m[key]=V(c.R,c.G,c.B)end}
    return s.material
end
ctx.kind='pot';ctx.station=actor({soup,spoon});ctx.station.SoupPlane=soup;ctx.station.SM_CauldronSpoon=spoon
ctx.station.SoupMID=game_mid
lc.p=V(-10,-28,177);rc.p=V(-7,-19,144);ctx.grip_right=true
step();l,r=tools.grips();assert(l and r and not spoon.bVisible and made[8].parent==ctx.left_anchor)
ctx.grip_right=false;step();l,r=tools.grips();assert(l and not r)
for i=1,80 do
    lc.p=V(-10+14*math.cos(i*.13),-28+14*math.sin(i*.13),177);step()
    local tr=made[8].t
    local top,tip=km:TransformLocation(tr,V(-24.75,-42.08,144.7)),km:TransformLocation(tr,V(-14.36,-8.43,20.45))
    for _,k in ipairs({'X','Y','Z'}) do
        assert(soup.material.PointA[k]==top[k] and soup.material.PointB[k]==tip[k])
    end
end
assert((fx.events.stir or 0)>0 and stock_writes==0 and soup.RelativeRotation.Yaw==0)
lc.p=V(-17,-28,177);step();local a=soup.material.PointB.X
lc.p=V(-3,-28,177);step();assert(soup.material.PointB.X>a+8)
lc.p=V(-17,-28,177);step();assert(math.abs(soup.material.PointB.X-a)<.0001)
lc.p=V(128,17,240);step();assert(tools.correction('l').x < -70 and tools.correction('l').z < -40)
tools.reset();assert(spoon.bVisible and soup.RelativeRotation.Yaw==0 and soup.material==game_mid)
ctx.kind='alchemy';ctx.station=actor();lc.p=V(0,0,115);step()
local flask,small_spoon=made[9],made[10]
assert(flask.parent==ctx.left_anchor and small_spoon.parent==ctx.right_anchor)
assert(flask:GetOwner()~=small_spoon:GetOwner() and small_spoon.bVisible)
local flask_point=flask.t.Translation
rc.p=V(15,65,114);ctx.right_pinch=V(18,68,115);step()
assert(small_spoon.t.Translation==ctx.right_pinch and flask.t.Translation.X==flask_point.X)
local spoon_x=small_spoon.t.Translation.X
for i=1,65 do lc.p=V(0,0,115+9*math.sin(i*.4));step()end
l,r=tools.grips();assert(l and r and small_spoon.t.Translation.X==spoon_x and (fx.events.shake or 0)>=2)
tools.abandon();assert(fx.reset_safe==false and not tools.grips())
-- Reproduce 293's actual pot trace. The tracked spoon exists before its owner
-- or SoupPlane resolves. On discovery the normal rim constraint takes over.
ctx.kind='pot';ctx.station=nil;ctx.grip_right=false
lc.p=V(2,3,94);step()
local pending=made[#made]
assert(pending.bVisible and pending.parent==ctx.left_anchor and not pending.dead)
local px=pending.t.Translation.X
lc.p=V(17,3,94);step();assert(math.abs(pending.t.Translation.X-px-15)<.001)
ctx.station=actor({soup,spoon});ctx.station.SoupPlane=soup;ctx.station.SoupMID=game_mid
step();assert(pending.dead and made[#made].bVisible and not spoon.bVisible)
local replacement=mesh('next_station_material');soup.material=replacement
tools.reset()
assert(soup.material==replacement,'exit overwrote a new owner of the surface material')
-- An incomplete optional installation also leaves the tracked flask playable.
tools=assert(load(tools_source))()
ctx.kind='alchemy';ctx.station=actor();step()
assert(made[#made-1].bVisible and made[#made-1].parent==ctx.left_anchor and reports[#reports].cosmetic_error)
tools.reset()
assert(made[#made-1].dead and made[#made].dead)
for _,hz in ipairs({30,45,90}) do
    local p={x=0,y=0,h=0,vx=0,vy=0,vz=0}
    for i=1,hz do tools.step_food(p,110,90,i==1,1/hz) end
    assert(p.x*p.x+p.y*p.y<=2.2^2+.00001 and p.h>=0 and p.h<.15)
    if previous then assert(math.abs(p.x-previous)<.001) end;previous=p.x
end
""")
print("PASS: pan heat/rim/inertia, pot constraint/two hands/stock soup plane, flask shake, leases and 30/45/90 Hz")
