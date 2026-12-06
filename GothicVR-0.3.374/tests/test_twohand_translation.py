"""Exercise both controller palms and the self-obstruction branch of the shipped Lua."""
from pathlib import Path
from runpy import run_path

test_dir = Path(__file__).parent
fixture = run_path(str(test_dir / "test_twohand_melee.py"))
lua = fixture["lua"]
source = fixture["source"]
pose_start = source.index("    local grip=side=='r' and state.crossbow_active")
pose_end = source.index("    if side=='l' and state.crossbow_active", pose_start)
lua.execute("function select_pose(side)\n" + source[pose_start:pose_end] + "return grip,left_pose end")
lua.execute("""
local right={side='r',fingers={index_01_r=1}}
right.support={side='l',fingers={index_01_l=2}}
rig.weapon_grip=right
cfg.weapon_left=false
rig.support_hold={side='l'}
assert(select_pose('l')==right.support and select_pose('r')==right)
rig.support_hold=nil
assert(select_pose('l')==nil and select_pose('r')==right)
cfg.weapon_left=true
rig.support_hold={side='r'}
for _,side in ipairs({'l','r'}) do
    local grip,pose=select_pose(side)
    assert(grip==nil and pose=='closed')
end
rig.support_hold=nil
local freed,mode=select_pose('r');assert(freed==nil and mode==nil)
local leading,closed=select_pose('l');assert(leading==nil and closed=='closed')
""")
lua.execute("""
local zero=engine_vec(0,0,0)
local identity={X=0,Y=0,Z=0,W=1}
local free={Translation=zero,Rotation=identity}
function km:TransformLocation(t,p)
    local q=t.Rotation
    local v=Core.rotate_by_quat({x=q.X,y=q.Y,z=q.Z,w=q.W},diagnostic_vec(p))
    return engine_vec(v.x+t.Translation.X,v.y+t.Translation.Y,v.z+t.Translation.Z)
end
function rig.weapon:K2_GetComponentToWorld() return self.pose or free end
function rig.weapon:K2_SetWorldLocationAndRotation(p,q) self.pose={Translation=p,Rotation=q} end
rig.right_driver.finger_math=km
for mode=1,2 do
    cfg.weapon_left=mode==2
    state.menu_active=false
    local s=cfg.weapon_left and 'r' or 'l'
    local other=cfg.weapon_left and left or right
    local hand=cfg.weapon_left and right or left
    local primary=zero
    local secondary=engine_vec(0,0,20)
    other.GetSocketLocation=function() return primary end
    hand.GetSocketLocation=function() return secondary end
    pickup[s].down=false
    state['grip_'..s]=true
    rig.weapon.pose=nil
    assert(pickup.support_hand(contact,base,anchor,hand,secondary,{}))
    -- Both controllers travel sideways; the support palm goes around the main palm by 90 degrees.
    primary=engine_vec(0,18,0); secondary=engine_vec(20,18,0)
    pickup.fit_support()
    local h=assert(rig.support_hold)
    local pose=rig.weapon.pose
    local p=km:TransformLocation(pose,h.pivot)
    local q=km:TransformLocation(pose,h.offset)
    assert(Core.distance(diagnostic_vec(p),diagnostic_vec(primary))<0.00001)
    assert(Core.distance(diagnostic_vec(q),diagnostic_vec(secondary))<0.00001)
    rig.wall_active=true
    rig.wall_pose={Rotation=identity,Translation=engine_vec(0,-62,0)}
    assert(pickup.support_hand(contact,base,anchor,hand,secondary,{}))
    assert(rig.support_hold==h)
    local blocked=km:TransformLocation(rig.wall_pose,h.offset)
    assert(Core.distance(diagnostic_vec(secondary),diagnostic_vec(blocked))>80)
    assert(Core.distance(diagnostic_vec(hand.RelativeLocation),
        Core.relative(diagnostic_vec(blocked),diagnostic_vec(secondary)))<0.00001)
    rig.wall_active=false;rig.wall_pose=nil
    state['grip_'..s]=false; pickup.fit_support(); assert(not rig.support_hold)
    if mode==2 then
        state['grip_'..s]=true; rig.support_hold=h
        vr={is_using_controllers=function() return false end}
        pickup.fit_support(); assert(not rig.support_hold)
        vr=nil
    end
end
assert(not Core.support_pose({x=0,y=0,z=0},{x=0,y=0,z=0,w=1},{x=0,y=0,z=0},
    {x=0,y=0,z=20},{x=0/0,y=0,z=20},{x=0,y=0,z=0}))
""")
# Re-use the exact eligibility branches for the friendly forearm, fist and enemy blade.
def obstruction_count(code, hold):
    first = code.index("for _,blade in ipairs(weapons) do", code.index("local function block_segment"))
    last = code.index("if result then", first)
    lua.globals().held = hold
    return lua.execute("""
        local rig={support_hold=held}; local sh={forearm={active=true,tick=1},box_active=true,box_tick=1}
        local state={ticks=1}; local weapons={{actor=1}}; local enemy, own=0,0
        local function block_segment(a,b,r,opponent)
            if opponent then enemy=enemy+1 else own=own+1 end
        end
    """ + code[first:last] + "return own,enemy")


assert obstruction_count(source, True) == (0, 1)
assert obstruction_count(source, False) == (4, 1)
old = test_dir.parents[1] / "GothicVR-0.3.350/scripts/gothic_vr.lua"
if old.is_file():
    baseline = old.read_text(encoding="utf-8")
    assert obstruction_count(baseline, True) == (4, 1)
    lua.globals().uevr = None
    lua.globals().oldcore = lua.execute(baseline)
    old_y = lua.execute("""
        local p=oldcore.support_pose({x=0,y=0,z=0},{x=0,y=0,z=0,w=1},
            {x=0,y=0,z=0},{x=0,y=0,z=20},{x=20,y=18,z=0},{x=0,y=18,z=0})
        return p.y
    """)
    assert old_y == 0
print("PASS: lateral 18 cm and 90 degrees, both palms <0.00001 cm error on both sides; release; own block checks 4 -> 0; opponent remains 1")

