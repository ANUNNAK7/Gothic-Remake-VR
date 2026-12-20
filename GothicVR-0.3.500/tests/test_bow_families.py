"""Use the equipped visual layouts from the 24 retail Gothic bow definitions."""
from pathlib import Path
from lupa import LuaRuntime

src = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text("utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(src)
lua.execute("pickup={}")
for start, end in [
    ("function pickup.end_bow(", "-- Read-only, once per script load"),
    ("function pickup.bow_aim_point(", "function pickup.capture_arrow_fingers("),
    ("function pickup.bow_tail(", "-- A cosmetic component"),
    ("function pickup.bow_grab(", "function pickup.bow_register_arrow("),
    ("function pickup.weapon_mesh(", "local function update_weapon("),
    ("function pickup.bow_tick(", "local function report("),
]:
    lua.execute(src[src.index(start):src.index(end, src.index(start))])
lua.execute("""
function live(v) return type(v)=='table' end
function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
local function transform(p)
    return {Translation=p,Rotation={X=0,Y=0,Z=0,W=1},Scale3D=engine_vec(1,1,1)}
end
local km={TransformLocation=function(_,_,p) return p end,InverseTransformLocation=function(_,_,p) return p end,
          FindLookAtRotation=function() return {Yaw=0} end}
uevr={api={find_uobject=function(_,n)
    if n:find('Kismet') then return {get_class_default_object=function() return km end} end
    return n:match('%.([^%.]+)$')
end}}
function bone_named(mesh,name) return mesh.bones[name] and name or nil end
local function typed(tag) return {TagName={to_string=function() return tag end}} end
assert(Core.is_hand_bow({GetItemType=function()return typed('Item.Weapon.Bow')end},'any'))
assert(not Core.is_hand_bow({GetItemType=function()return typed('Item.Weapon.Crossbow')end},'ItRw_Bow_fake'))
assert(not Core.is_hand_bow({},'crossbow_testweapon_narrow'))
cfg={enabled=true};state={hmd_active=true,ticks=0};dialogue_input={};wheel={}
local reach,hand,def,mesh,channel,arrow
local controller={GetControlRotation=function()return {Yaw=0} end,SetControlRotation=function()end}
local carry={GetEquippedItemDefinition=function()return def end}
local pawn={GetCarryComponent=function()return carry end}
local driver={wrist='wrist',obj={GetSocketLocation=function()return hand end}}
vr={get_aim_method=function()return 0 end,set_aim_method=function()end,set_mod_value=function()end}
menu_pointer={setting=function()return 'false' end}
json={dump_file=function()end}
function pose(side) return {x=side=='r' and reach or 0,y=0,z=0} end
pickup.bow_component=function()return channel end
pickup.bow_is_current_arrow=function(a)return a==arrow end
pickup.take_quiver_arrow=function()return true end
pickup.bow_parked_visual=function()end;pickup.bow_projectile=function()end
pickup.bow_register_arrow=function(s) assert(s.def==def and s.arrow==arrow) end
pickup.release_aim_heading=function()end;pickup.quiver_preview=function()end
pickup.inspect_bow=function()end
local queued
local skill_reads=0
pickup.runtime={GetVRRangedTraining=function(_,who,crossbow)assert(who==pawn and crossbow==false);skill_reads=skill_reads+1;return bow_skill or 2 end,
 ArmVRBowRelease=function(_,who,w)assert(who==pawn and w==def);return 1 end,
 get_class=function()return {find_function=function()return true end}end,
 QueueVRNockedRelease=function(_,serial,c,a)
   assert(serial==1 and c==channel and a==arrow);queued=queued+1;return true
 end}
function check_bow(item,asset,with_bones,switching)
    local p=assert(Core.bow_nocks[asset])
    def={get_full_name=function()return item end,GetItemType=function()return typed('Item.Weapon.Bow')end,
         m_AimingAccuracyParams={m_SpeedWhenMinStretch=2500,m_SpeedWhenMaxStretch=6000}}
    mesh={SkeletalMesh={},bones={rootbow=engine_vec(0,0,0)},morph={},
          is_a=function(_,t)return t=='SkeletalMeshComponent' end,
          GetSocketTransform=function(self,name,space)assert(space==2);return transform(assert(self.bones[name])) end,
          K2_GetComponentToWorld=function()return {} end,
          SetMorphTarget=function(self,k,v)self.morph[k]=v end,GetMorphTarget=function(self,k)return self.morph[k] end}
    if with_bones then mesh.bones.string_01=engine_vec(p[1],p[2],p[3]);mesh.bones.arrow=engine_vec(p[1],0,2) end
    local visual={m_MeshComp=mesh,K2_GetComponentsByClass=function()error('bow decorations must not override the primary mesh')end}
    rig={originals={},weapon=mesh,bow_pose=true,bow_morph='Bow_stretch',bow_nock=p,
         clone={},hand_driver={},right_driver=driver,arrow_carry_grip={}}
    local b=switching and pickup.bow or {inspected=true}
    pickup.bow=b;channel={GetCurrentArrow=function()return arrow end,m_CurrentArcheryState=6};arrow={}
    local selected,n=pickup.weapon_mesh(visual,true);assert(n==1 and selected.obj==mesh)
    queued=0
    local function tick(pressed,x,z)
        state.ticks=state.ticks+1;state.bow_trigger=pressed;hand=engine_vec(x,p[2],p[3]+z);reach=-x/100
        pickup.bow_tick(pawn,controller,.02);pickup.bow_visual()
    end
    tick(false,p[1],0)
    assert(b.string_rest and b.guide_rest and b.guide_rest.x>b.string_rest.p.x+10)
    assert(b.rest_source==(with_bones and 'string bone' or 'mesh nock'))
    tick(true,p[1],0);assert(b.carried and not b.active)
    local reads=skill_reads
    tick(true,p[1],0);assert(b.active and b.grab_gap<.01)
    if side_jerk then
        for i=1,8 do tick(true,p[1]-15,i*4.5) end
        assert(not b.active and b.carried and not b.shot and queued==0)
        tick(true,p[1],0)
        assert(b.active and b.carried and queued==0)
        reads=reads+1
    end
    tick(true,p[1]-15,2);tick(true,p[1]-32,4)
    if bow_skill and bow_skill<2 then
        local full_time=bow_skill==0 and 1.10 or .48
        assert(math.abs(mesh.morph.Bow_stretch*p[4]-4/full_time*.40)<1e-6)
        for i=1,20 do tick(true,p[1]-32,4) end
        local next_travel=math.min(.32,.46*.40/full_time)
        local expected=Core.bow_charge(0,next_travel)
        tick(false,p[1]-32,4)
        assert(math.abs(b.shot.velocity.draw-expected)<1e-6)
    else
        assert(mesh.morph.Bow_stretch>.35 and mesh.morph.Bow_Up>.1)
        tick(false,p[1]-32,4)
    end
    assert(skill_reads==reads+1 and queued==1 and b.shot and b.shot.direct)
    assert(b.shot.velocity.draw>0 and b.shot.velocity.x>0 and b.shot.velocity.speed<6000)
    for _,v in pairs(mesh.morph) do assert(v==0) end
end
""")
for family, count in (("small", 5), ("long", 12), ("war", 5)):
    for i in range(1, count + 1):
        item = f"{family}_{i:02}"
        asset = "long" if family == "long" and i >= 10 else item
        lua.globals().check_bow("ItRw_Bow_" + item, asset, item == "long_04", False)
for item, asset in (("Diego", "diego_sm_itrw_bow_diego"), ("Wolf", "wolf")):
    lua.globals().check_bow("ItRw_Bow_" + item, asset, False, False)
lua.globals().check_bow("ItRw_Bow_Long_04", "long_04", True, True)
lua.globals().check_bow("ItRw_Bow_Long_08", "long_08", False, True)
for skill in (0,1):
    lua.globals().bow_skill=skill
    lua.globals().check_bow("ItRw_Bow_Long_04", "long_04", True, False)
lua.globals().side_jerk = True
lua.globals().check_bow("ItRw_Bow_Long_04", "long_04", True, False)
print("PASS: real grab, six morphs, guide, physical release, stock arrow request and reset for all 24 bow definitions")
