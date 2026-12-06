"""Run final hand presentation with two independently late-updated tracking roots."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime(unpack_returned_tuples=True)
start = src.index("function pickup.restore_grip_display")
end = src.index("function pickup.contact_hand", start)
lua.execute("pickup={}; rig={anchors={}}")
lua.execute(src[start:end])
lua.execute("""
local function vec(x,y,z) return {X=x,Y=y,Z=z or 0} end
engine_vec=vec
local function tr(x,y,a)
    return {Translation=vec(x,y),Rotation=a,Scale3D=vec(1,1,1)}
end
local function apply(t,p)
    local c,s=math.cos(t.Rotation),math.sin(t.Rotation)
    return vec(t.Translation.X+c*p.X-s*p.Y,t.Translation.Y+s*p.X+c*p.Y)
end
local function compose(localPose,parent)
    local v=apply(parent,localPose.Translation)
    return tr(v.X,v.Y,parent.Rotation+localPose.Rotation)
end
local function inv(t)
    local p=apply(tr(0,0,-t.Rotation),vec(-t.Translation.X,-t.Translation.Y))
    return tr(p.X,p.Y,-t.Rotation)
end
local km={InvertTransform=function(_,t)return inv(t)end,ComposeTransforms=function(_,a,b)return compose(a,b)end,
    TransformLocation=function(_,t,p)return apply(t,p)end,Quat_Rotator=function(_,a)return {Yaw=a} end,
    MakeTransform=function(_,p,a)return tr(p.X,p.Y,a.Yaw)end}
function live(x)return x~=nil end
function pickup.support_ready()return true end
function copy_hand_pose(obj) obj.captures=(obj.captures or 0)+1 end
function pickup.raw_palm(driver,obj)return apply(obj:K2_GetComponentToWorld(),vec(3,0)) end
local function component(x,y,a,parent)
    local c={localPose=tr(x,y,a),AttachParent=parent}
    function c:K2_GetComponentToWorld()
        if self.AttachParent then return compose(self.localPose,self.AttachParent:K2_GetComponentToWorld()) end
        return self.localPose
    end
    function c:K2_AttachToComponent(p,_,loc,rot,scale,weld)
        assert(loc==1 and rot==1 and scale==1 and not weld)
        local old=self:K2_GetComponentToWorld()
        self.AttachParent=p
        self.localPose=compose(old,inv(p:K2_GetComponentToWorld()))
        return true
    end
    function c:K2_SetRelativeTransform(t)self.localPose=t end
    function c:GetRelativeTransform()return self.localPose end
    function c:GetSocketLocation()return apply(self:K2_GetComponentToWorld(),vec(3,4)) end
    function c:GetSocketTransform(_,space) assert(space==1);return tr(0,0,0.3) end
    return c
end
local arms={component(3,8,0.2),component(15,9,-0.5)}
local hands={component(0,0,0,arms[1]),component(0,0,0,arms[2])}
local blade=component(0,0,0);local wall=component(61,14,0.7)
-- 351 leaves the visible mesh on its own tracked root after its palm correction.
-- Start exactly aligned, then let that root rotate 30 degrees and move by 8 cm.
local oldRoot=component(0,0,0)
local oldHand=component(-3,0,0,oldRoot)
oldRoot.localPose=tr(8,0,math.rad(30))
local oldPalm=apply(oldHand:K2_GetComponentToWorld(),vec(3,0))
assert(math.abs(oldPalm.X-8)<1e-8 and math.abs(oldHand:K2_GetComponentToWorld().Rotation-math.rad(30))<1e-8)
rig.weapon=blade;rig.stopped_weapon=wall
rig.weapon_grip={support={wrist_rotation={pitch=0,yaw=-0.7,roll=0}}}
for i=1,2 do rig.anchors[hands[i]]=arms[i] end
for _,side in ipairs({'l','r'}) do
    local ix=side=='l' and 1 or 2
    local h={side=side,hand=hands[ix],primary_hand=hands[3-ix],driver={},primary={},km=km,
        offset=vec(-12,0),pivot=vec(2,0),hit={}}
    for _,driver in ipairs({h.driver,h.primary}) do
        driver.fingers={{finger='ring',segment=3,bone='ring'},{finger='middle',segment=3,bone='middle'}}
    end
    rig.support_hold=h
    local baseline={}
    for frame=1,5 do
        rig.wall_active=frame==3 or frame==4
        local parent=rig.wall_active and wall or blade
        pickup.present_grip()
        for i=1,2 do
            local hand=hands[i]
            assert(hand.AttachParent==parent)
            local target=i==ix and -12 or 2
            local function measure()
                local relative=compose(hand:K2_GetComponentToWorld(),inv(parent:K2_GetComponentToWorld()))
                if side=='l' and i==ix then assert(math.abs(relative.Rotation+0.3+0.7)<1e-8) end
                local palm=apply(relative,vec(3,0))
                local fingertip=apply(relative,vec(7,2))
                local opposing=apply(relative,vec(3,4))
                assert(math.abs((palm.X+opposing.X)/2-target)<1e-8 and math.abs((palm.Y+opposing.Y)/2)<1e-8)
                assert(math.abs(math.sqrt((palm.X-target)^2+palm.Y^2)-2)<1e-8)
                if not baseline[i] then baseline[i]={fingertip,relative.Rotation} end
                local initial=baseline[i]
                assert(math.abs(fingertip.X-initial[1].X)<1e-8 and math.abs(fingertip.Y-initial[1].Y)<1e-8)
                assert(math.abs(relative.Rotation-initial[2])<1e-8)
            end
            measure()
            arms[i].localPose=tr(frame*20*i,-frame*15,frame*0.9*i)
            blade.localPose=tr(-3*frame,7*frame,frame*.7)
            measure()
        end
        pickup.restore_grip_display()
        for i=1,2 do assert(hands[i].AttachParent==arms[i] and hands[i]:GetRelativeTransform().Rotation==0) end
    end
    pickup.present_grip()
    local original=hands[1].K2_AttachToComponent
    hands[1].K2_AttachToComponent=function()error("expired parent handle")end
    pickup.restore_grip_display()
    assert(#rig.grip_display==1 and hands[2].AttachParent==arms[2])
    hands[1].K2_AttachToComponent=original
    pickup.restore_grip_display()
    assert(not rig.grip_display and hands[1].AttachParent==arms[1])
    pickup.present_grip()
    local foreign=component(0,0,0)
    hands[1]:K2_AttachToComponent(foreign,'None',1,1,1,false)
    pickup.restore_grip_display()
    assert(not rig.grip_display and hands[1].AttachParent==foreign)
    hands[1]:K2_AttachToComponent(arms[1],'None',1,1,1,false)
    hands[1].localPose=tr(0,0,0)
    rig.support_hold=nil;pickup.present_grip()
    assert(not rig.grip_display)
end
assert(hands[1].captures==2 and hands[2].captures==2)
local simple={TransformLocation=function(_,_,p)return p end}
local probe={K2_GetComponentToWorld=function()return tr(0,0,0)end,
    GetSocketLocation=function(_,bone)
        if bone=='i' then return vec(0,3,6) elseif bone=='p' then return vec(0,-3,6) end
        return vec(0,0,0)
    end}
for _,side in ipairs({'r','l'}) do
    local c=pickup.grip_center(probe,{wrist='w',palm_index='i',palm_pinky='p'},side,simple,{})
    assert(math.abs(c.X-(side=='r' and 0.8 or 5.2))<1e-8)
end
""")
attach=src.index("if rig.support_hold then pickup.present_grip() end")
assert attach<src.index("update_arm_preview(pawn)",attach)<src.index("update_right_arm_preview(pawn)",attach)
print("PASS: axis midway between palm and opposing finger, each 2 cm from axis; both layouts and sleeves, five frames, late tracking and wall transitions; failed restore retry and foreign parent")
