from pathlib import Path
from shutil import copyfile
from tempfile import TemporaryDirectory
from lupa import LuaRuntime

base = Path(__file__).resolve().parents[1]
main = (base / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
bridge = (base / 'native/GothicVRBridge/Script/GothicVRInventoryBridge.as').read_text(encoding='utf-8')
assert 'UItMi_Lute.GetDefaultObject().AddItemSpec(GameplayTag::Item_Property_QuickConsumable)' in bridge
lua = LuaRuntime()
lua.globals().lute = lua.execute((base / 'scripts/gothic_lute.lua').read_text(encoding='utf-8'))
lua.execute("""
local function p(x,y,z) return {x=x,y=y,z=z} end
local a,n,t=lute.contact(p(0,18,5),p(0,-19,5))
assert(a and math.abs(a.y-6.54)<.0001 and n.y>.99 and t>0 and t<1)
a,n,t=lute.contact(p(0,-19,4),p(0,19,4))
assert(a and a.y< -6 and n.y<-.99)
a,n,t=lute.contact(p(18,5,48),p(-18,5,48))
assert(a and a.x<5 and n.x>.98)
assert(not lute.contact(p(-15,14,5),p(15,14,5)))
assert(not lute.contact(p(0,9,5),p(0,18,5)))
for _,fps in ipairs({30,60,90}) do
    local calls,s=0,{}
    for j=0,2*fps do
        local x=-8*math.cos(math.pi*j/fps)
        if lute.strum(s,p(x,7,8),.65,1/fps) then calls=calls+1 end
    end
    assert(calls==2,'strokes at '..fps..': '..calls)
    for j=1,fps do assert(not lute.strum(s,p(-8,7,8),0,1/fps)) end
end
for _,case in ipairs({{7,8,0},{25,8,4},{7,35,4}}) do
    local s={}
    lute.strum(s,p(-4,case[1],case[2]),case[3],.02)
    assert(not lute.strum(s,p(4,case[1],case[2]),case[3],.02))
end
""")

# Execute actual wheel and release paths. Fake the engine at its boundary.
lua.globals().Core = lua.execute(main)
lua.execute("""
pickup={l={},r={},consumable_data=function() return {items={}} end}
local item={}
local actor={SetActorHiddenInGame=function() end}
local stop_count=0
function pickup.attach_menu_visual(_,h,side)
    assert(side=='l' and h==pickup.l)
    h.menu_visual=actor
    h.lute={music={stop=function() stop_count=stop_count+1 end}}
    state.lute_held=true
end
function pickup.at_shoulder() return true end
inv={};pawn={GetInventory=function() return inv end}
rig={actors={},hand_driver={wrist='w',palm_index='i',palm_pinky='p'}}
rig.clone={GetSocketLocation=function() return {x=0,y=0,z=0} end}
wheel={open=true,ids={'ItMi_Lute'},classes={item},points={{x=0,y=0,z=0}},
      close=function() wheel.open=false end,
      native_entries=function() return {{id='ItMi_Lute',cls=item}} end}
json={dump_file=function() end};cfg={enabled=true};state={};stable_body={};dialogue_input={}
wheel.tracker={K2_GetComponentLocation=function() return {x=0,y=0,z=100} end}
stable_body.tracker=wheel.tracker
wheel.hand_point=function(hand,bone) return hand:GetSocketLocation(bone) end
live=function(o) return type(o)=='table' end
actor.K2_DestroyActor=function() assert(stop_count==1) end
diagnostic_vec=function(p) return p end
""")
lua.execute(main[main.index('function pickup.lute_audience('):main.index('function pickup.lute_tick(')])
lua.execute(main[main.index('function pickup.clear_menu('):main.index('function pickup.release(')])
lua.execute(main[main.index('function wheel.target('):main.index('function wheel.report_open(')])
lua.execute(main[main.index('function pickup.menu_step('):main.index('pickup.settling={}')])
lua.execute("""
pickup.l.actor={}
pickup.menu_step(pawn,pickup.r,'r',rig.hand_driver,rig.clone,true,true)
assert(not pickup.l.lute and wheel.open)
pickup.l.actor=nil
pickup.menu_step(pawn,pickup.r,'r',rig.hand_driver,rig.clone,true,true)
assert(pickup.l.menu_def and not pickup.r.menu_def and not wheel.open and not pickup.l.menu_edible)
pickup.menu_step(pawn,pickup.l,'l',rig.hand_driver,rig.clone,false,false)
assert(pickup.l.lute.wait_grip)
pickup.menu_step(pawn,pickup.l,'l',rig.hand_driver,rig.clone,true,true)
assert(not pickup.l.lute.wait_grip)
pickup.menu_step(pawn,pickup.l,'l',rig.hand_driver,rig.clone,false,false)
assert(not pickup.l.menu_visual and not pickup.l.lute and not state.lute_held)
""")

# Fit to the calibrated left wrist with independent axis rotations on the
# controller, skeleton, actor root and offset instrument mesh.
lua.globals().Core = lua.execute(main)
lua.execute("""
pickup.lute_shape=lute
local function axis(x,y,z,angle)
    local s=math.sin(angle*.5)/math.sqrt(x*x+y*y+z*z)
    return {x=x*s,y=y*s,z=z*s,w=math.cos(angle*.5)}
end
local function engine(q) return {X=q.x,Y=q.y,Z=q.z,W=q.w} end
local function plain(q) return {x=q.X,y=q.Y,z=q.Z,w=q.W} end
local function same(a,b)
    local dot=a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w
    assert(math.abs(1-math.abs(dot))<1e-7,'relative wrist/neck orientation drift')
end
engine_vec=function(x,y,z) return {X=x,Y=y,Z=z} end
local mesh_in_actor=axis(1,1,0,.42)
local actor_q=axis(0,0,1,.75)
local pos=engine_vec(8,-5,99)
local offset={x=3,y=7,z=-5}
mesh={StaticMesh={get_full_name=function() return 'StaticMesh /Game/Items/SM_ItMi_Lute.SM_ItMi_Lute' end}}
function mesh:K2_GetComponentToWorld()
    local t=Core.rotate_by_quat(actor_q,offset)
    return {Rotation=engine(Core.quat_mul(actor_q,mesh_in_actor)),pos=engine_vec(t.x+pos.X,t.y+pos.Y,t.z+pos.Z)}
end
actor={RootComponent={K2_GetComponentToWorld=function() return {Rotation=engine(actor_q)} end}}
function actor:K2_GetComponentsByClass() return {mesh} end
function actor:K2_SetActorRotation(rot) actor_q=plain(rot) end
function actor:K2_GetActorLocation() return pos end
function actor:K2_SetActorLocation(p) pos=p end
km={}
function km:MakeTransform(_,r) return {Rotation=r} end
function km:Quat_Rotator(r) return r end
function km:TransformLocation(tr,p)
    local v=Core.rotate_by_quat(plain(tr.Rotation),{x=p.X,y=p.Y,z=p.Z})
    return engine_vec(v.x+tr.pos.X,v.y+tr.pos.Y,v.z+tr.pos.Z)
end
local visible=engine(axis(0,1,0,.81))
local d={wrist='w'}
bone_named=function(_,name)return name end
diagnostic_vec=function(p)return {x=p.X,y=p.Y,z=p.Z} end
local tracked=axis(1,0,0,-.61)
local hand_scale=1
hand={GetSocketLocation=function(_,name)
          if name=='w' then return engine_vec(5,4,6) end
          local p=name=='index_01_l' and {x=9.883,y=-.030,z=3.063} or {x=8.241,y=.039,z=-3.930}
          local rotated=Core.rotate_by_quat(tracked,p)
          return engine_vec(5+rotated.x*hand_scale,4+rotated.y*hand_scale,6+rotated.z*hand_scale)
      end,
      GetSocketTransform=function()return {Rotation=engine(tracked)} end,
      GetBoneRotationByName=function(_,bone,space) assert(bone=='w' and space==1);return visible end,
      K2_GetComponentToWorld=function() return {Rotation=engine(tracked)} end}
function km:InverseTransformDirection(frame,v)
    local q=plain(frame.Rotation)
    local p=Core.rotate_by_quat({x=-q.x,y=-q.y,z=-q.z,w=q.w},{x=v.X,y=v.Y,z=v.Z})
    return engine_vec(p.x,p.y,p.z)
end
StructObject={new=function() return {} end};uevr={api={find_uobject=function() return {} end}}
test_fit=function()
    local s
    for mode=1,3 do
        tracked=axis(mode,2,1,.42*mode)
        hand_scale=({1,.90,1.10})[mode]
        -- Locked calibration, same-frame re-equip during cleanup, ordinary unlocked wrist.
        d.grip=mode==1 and engine(axis(1,-1,0,-1.12)) or nil
        d.lute_wrist=mode<=2 and {neutral=engine(axis(0,1,1,.48))} or nil
        local neutral=d.grip or (d.lute_wrist and d.lute_wrist.neutral) or visible
        s=pickup.fit_lute({},actor,hand,d,km)
        assert(s.mesh==mesh and s.music and s.wrist_rotation==neutral)
        same(s.wrist_q,plain(neutral))
        local pose=mesh:K2_GetComponentToWorld()
        same(Core.quat_mul(plain(pose.Rotation),lute.wrist_in_mesh),Core.quat_mul(tracked,plain(neutral)))
        local g=lute.grip
        local at=km:TransformLocation(pose,engine_vec(g.x,g.y,g.z))
        local shift=Core.rotate_by_quat(Core.quat_mul(tracked,plain(neutral)),lute.reference_seat)
        local delta=hand_scale-1
        assert(math.abs(at.X-5-shift.x*delta)<1e-6 and math.abs(at.Y-4-shift.y*delta)<1e-6 and math.abs(at.Z-6-shift.z*delta)<1e-6)
    end
    return s
end
""")
lua.execute(main[main.index('function pickup.lute_mesh('):main.index('function pickup.attach_menu_visual(')])
bootstrap = main[main.index("package.loaded['gothic_lute']=nil"):
                 main.index("package.loaded['gothic_torch_shadows']=nil")]
with TemporaryDirectory() as root:
    scripts = Path(root) / 'profile' / 'scripts'
    game = Path(root) / 'game' / 'Binaries' / 'Win64'
    scripts.mkdir(parents=True)
    game.mkdir(parents=True)
    for name in ('gothic_lute.lua', 'gothic_lute_music.lua'):
        copyfile(base / 'scripts' / name, scripts / name)
    lua.globals().profile_path = (scripts / '?.lua').as_posix()
    lua.globals().game_path = (game / '?.lua').as_posix()
    lua.execute("""
    package.path=game_path;package.cpath=''
    local found,err=pcall(require,'gothic_lute_music')
    assert(not found and err:find('not found',1,true))
    package.path=profile_path
    """)
    lua.execute(bootstrap)
    lua.execute("""
    -- Deliberately clear the shared require cache too: the game callback must
    -- hold its own constructor reference even when another loader invalidates it.
    package.loaded.gothic_lute_music=nil;package.path=game_path
    local s=test_fit();assert(s.music.source=='idle')
    s.music:update(nil,false,.016);s.music:stop()
    """)
    (scripts / 'gothic_lute_music.lua').unlink()
    lua.execute("package.path=profile_path")
    lua.execute(bootstrap)
    lua.execute("""
    package.path=game_path
    local reports=0
    json.dump_file=function(path,row)
        assert(path=='gothic_vr_lute_error.json' and row.stage=='audio_init' and row.error:match('not found'))
        reports=reports+1
    end
    local require_calls=0
    table.insert(package.searchers,1,function() require_calls=require_calls+1 end)
    local s=test_fit();assert(s.music.source=='unavailable' and s.music.error:match('gothic_lute_music'))
    for i=1,60 do s.music:update(s.mesh,true,.016) end
    s.music:stop();test_fit()
    assert(reports==1 and require_calls==0)
    """)
print('PASS lute grip, strum, wheel release, profile-only module loading and silent equip')
