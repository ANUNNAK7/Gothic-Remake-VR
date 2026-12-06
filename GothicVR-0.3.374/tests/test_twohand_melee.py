from pathlib import Path

from lupa import LuaRuntime


root = Path(__file__).resolve().parents[1] / "scripts"
source = (root / "gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core = lua.execute(source)
lua.globals().spans = lua.execute((root / "gothic_twohand_handles.lua").read_text(encoding="utf-8"))
lua.execute("""
    local pick=spans.sm_itmw_2h_axe_pickaxe
    local pivot={x=0,y=0,z=0}
    local function at(z)return {x=0,y=0,z=z} end
    assert(Core.support_point(pick,at(-23),pivot).z==-23)
    assert(Core.support_point(pick,at(47),pivot).z==47)
    assert(not Core.support_point(pick,at(62),pivot))
    assert(not Core.support_point(pick,at(2),pivot))
    assert(not Core.support_point(spans.sm_itmw_2h_sword_01,at(30),pivot))
    local p,q=Core.support_pose({x=1000,y=2000,z=2998},{x=0,y=0,z=0,w=1},
        {x=1000,y=2000,z=3000},{x=1000,y=2000,z=3030},{x=1030,y=2000,z=3000})
    assert(math.abs(p.x-998)<1e-6 and p.z==3000)
    assert(math.abs(Core.rotate_by_quat(q,at(30)).x-30)<1e-6)
    assert(not Core.support_pose(at(0),{},at(0),at(20),at(80)))
""")
lua.execute("""
    function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
    function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
    function live(v) return type(v)=='table' end
    local ident={Rotation={X=0,Y=0,Z=0,W=1},Translation=engine_vec(0,0,0)}
    km={InverseTransformLocation=function(_,t,p)return p end,TransformLocation=function(_,t,p)return p end,
        Quat_Rotator=function(_,q)return q end}
    local function transform()return ident end
    local function hand(z)
        return {RelativeLocation=engine_vec(0,0,0),GetSocketLocation=function()return engine_vec(0,0,z) end,
            K2_SetRelativeLocation=function(s,p)s.RelativeLocation=p end}
    end
    left=hand(37);right=hand(0);anchor={K2_GetComponentToWorld=transform}
    rig={support_handle=spans.sm_itmw_2h_axe_pickaxe,clone=left,weapon_grip_fit={},
        hand_driver={finger_math=km,wrist='hand_l'},right_driver={obj=right,wrist='hand_r'},
        weapon={K2_GetComponentToWorld=transform,K2_SetWorldLocationAndRotation=function(s,p,q)s.fitted=q end}}
    rig.anchors={[left]=anchor,[right]=anchor}
    cfg={enabled=true};state={melee_drawn=true,hmd_active=true}
    dialogue_input={};wheel={};menu_pointer={};pickup={l={},r={}}
    uevr={api={find_uobject=function()return {} end}};StructObject={new=function()return {} end}
    base={x=0,y=0,z=0};contact={obj=left,base=base}
""")
lua.execute(source[source.index("function pickup.support_ready"):source.index("function pickup.contact_hand")])
lua.execute("""
    local function grab(z)return pickup.support_hand(contact,base,anchor,left,engine_vec(0,0,z),{}) end
    assert(not grab(35) and not rig.support_hold)
    state.grip_l=true;pickup.l.down=true;assert(not grab(35))
    pickup.l.down=false;wheel.open=true;assert(not grab(35))
    wheel.open=false;assert(not grab(75))
    assert(grab(35) and rig.support_hold.offset.Z==35)
    pickup.l.down=true;pickup.fit_support();assert(rig.weapon.fitted)
    assert(grab(37) and rig.support_hold.offset.Z==35)
    state.grip_l=false;pickup.fit_support();assert(not rig.support_hold)
    state.grip_l=true;pickup.l.down=false;assert(grab(-22) and rig.support_hold.offset.Z==-22)
    state.menu_active=true;pickup.fit_support();assert(not rig.support_hold)
""")
print("PASS: optional left-grip edge, sword handle and pick shaft, pivot steering, release and menu cleanup")
