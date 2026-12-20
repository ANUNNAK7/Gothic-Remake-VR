"""Use the actual draw, nock and render mount with independently moving tracking roots."""
from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text("utf-8")
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().Core = lua.execute(source)
lua.globals().Bolt = lua.execute((Path(__file__).resolve().parents[1] / "scripts/gothic_crossbow_bolt.lua").read_text("utf-8"))
lua.execute("pickup={}; rig={anchors={}}; state={}; function live(v) return v~=nil end")
for first, last in (
    ("function pickup.bow_pinch(", "function pickup.has_quiver_bolt("),
    ("function pickup.bow_tail(", "-- A cosmetic component"),
    ("function pickup.crossbow_rail(", "function pickup.weapon_mesh("),
    ("function pickup.clear_crossbow(", "function pickup.capture_arrow_fingers("),
    ("function pickup.present_bow_hand(", "function pickup.finish_bow_sleeve("),
    ("function pickup.restore_grip_display(", "function pickup.grip_center("),
):
    lua.execute(source[source.index(first):source.index(last, source.index(first))])

lua.execute("""
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
engine_vec=vec
local function frame(x,y,z,yaw,scale)
    return {p=vec(x,y,z),yaw=yaw or 0,s=scale or 1}
end
local function world(t,v)
    local c,s=math.cos(t.yaw)*t.s,math.sin(t.yaw)*t.s
    return vec(t.p.X+c*v.X-s*v.Y,t.p.Y+s*v.X+c*v.Y,t.p.Z+t.s*v.Z)
end
local function local_point(t,v)
    local c,s=math.cos(t.yaw)/t.s,math.sin(t.yaw)/t.s
    local x,y=v.X-t.p.X,v.Y-t.p.Y
    return vec(c*x+s*y,c*y-s*x,(v.Z-t.p.Z)/t.s)
end
local function component(parent,pose)
    local obj={AttachParent=parent}
    function obj:K2_SetRelativeTransform(t)
        self.tr=t;self.RelativeLocation=t.p
    end
    function obj:GetRelativeTransform() return self.tr end
    function obj:K2_GetComponentToWorld()
        if not self.AttachParent then return self.tr end
        local t=self.AttachParent:K2_GetComponentToWorld()
        local p=world(t,self.tr.p)
        return frame(p.X,p.Y,p.Z,t.yaw+self.tr.yaw,t.s*self.tr.s)
    end
    function obj:K2_AttachToComponent(p,_,loc,rot,scale,weld)
        assert(loc==1 and rot==1 and scale==1 and not weld)
        local before=self:K2_GetComponentToWorld()
        local t=p:K2_GetComponentToWorld()
        local v=local_point(t,before.p)
        self.AttachParent=p
        self:K2_SetRelativeTransform(frame(v.X,v.Y,v.Z,before.yaw-t.yaw,before.s/t.s))
        return true
    end
    function obj:K2_SetRelativeLocation(v)
        self:K2_SetRelativeTransform(frame(v.X,v.Y,v.Z,self.tr.yaw,self.tr.s))
    end
    obj:K2_SetRelativeTransform(pose)
    return obj
end
local km={InverseTransformLocation=function(_,t,p)return local_point(t,p)end,
          TransformLocation=function(_,t,p)return world(t,p)end}
uevr={api={find_uobject=function()return {}end}}
StructObject={new=function()return {}end}
local cal=frame(2,3,-4,.18)
local hand_root=component(nil,frame(0,0,0))
local hand=component(hand_root,cal)
rig.anchors[hand]=hand_root
local grip=component(nil,frame(80,45,24,.82))
rig.weapon=grip;rig.bow_pose=true;rig.bow_nock=Core.bow_nocks.long_04
local p=rig.bow_nock
local finger_phase
function copy_hand_pose() finger_phase=(state.bow_arrow_nocked or state.crossbow_string_held) and 'draw' or 'free' end
function hand:GetSocketLocation(k)
    local v
    if k=='thumb' then v=vec(2,3,1)
    elseif k=='index' then v=vec(finger_phase=='draw' and 4 or 8,5,3)
    else v=vec(0,0,0) end
    return world(self:K2_GetComponentToWorld(),v)
end
local d={obj=hand,wrist='wrist',source={},
         fingers={{finger='thumb',segment=3,bone='thumb'},{finger='index',segment=3,bone='index'}}}
rig.right_driver=d
local function error_cm(a,b)
    return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
end
function measure(tier,interrupt)
    local runtime={GetVRRangedTraining=function()return tier end}
    local b={math_library=km,carried=true,draw_time=Core.ranged_draw_time(runtime,{},false)}
    pickup.bow=b;d.bow_pose_last=nil;finger_phase='free'
    local left={x=0,y=0,z=0}
    local old_gap,worst=0,0
    local travel
    for i=0,14 do
        assert(not rig.grip_display and hand.AttachParent==hand_root and hand.tr==cal)
        travel=math.min(.40,i*.035)
        local right={x=.15+travel,y=0,z=0}
        assert(not Core.bow_step(b,left,right,true,.012,true,i==0) and b.active)
        local t=grip:K2_GetComponentToWorld()
        local desired=world(t,vec(p[1]-travel*100,p[2]+2,p[3]-3))
        -- Place the sensor so its calibrated, posed fingertips meet desired.
        local orientation=frame(0,0,0,-.4+i*.04)
        hand_root:K2_SetRelativeTransform(orientation)
        local tip=pickup.bow_pinch(d)
        hand_root:K2_SetRelativeTransform(frame(desired.X-tip.X,desired.Y-tip.Y,desired.Z-tip.Z,orientation.yaw))
        local raw_pose=hand_root.tr
        local raw=pickup.bow_pinch(d)
        local tail=pickup.bow_tail(d,true)
        old_gap=math.max(old_gap,error_cm(raw,tail))
        local bow_local=local_point(t,tail)
        local yaw=hand:K2_GetComponentToWorld().yaw
        state.bow_arrow_nocked=true
        pickup.present_bow_hand(d,tail)
        assert(hand_root.tr==raw_pose and hand.AttachParent==grip and finger_phase=='draw')
        assert(math.abs(hand:K2_GetComponentToWorld().yaw-yaw)<1e-10)
        worst=math.max(worst,error_cm(pickup.bow_pinch(d),tail))
        -- UEVR late-updates both controllers independently between tick and render.
        hand_root:K2_SetRelativeTransform(frame(-20,75,60,-.81))
        grip:K2_SetRelativeTransform(frame(82+i,48,21,.58+i*.06))
        worst=math.max(worst,error_cm(pickup.bow_pinch(d),world(grip.tr,bow_local)))
        pickup.restore_grip_display()
    end
    local right
    if not interrupt then right={x=.15+travel,y=0,z=0} end
    local fire=Core.bow_step(b,left,right,false,.012,true,false)
    assert(fire==(not interrupt and b.pull_travel>.12))
    state.bow_arrow_nocked=false;b.carried=false
    pickup.present_bow_hand(d,nil)
    assert(not rig.grip_display and hand.AttachParent==hand_root and hand.tr==cal and finger_phase=='free')
    return old_gap,worst
end

local function aim_pinch(point)
    hand_root:K2_SetRelativeTransform(frame(0,0,0,.4))
    local offset=pickup.bow_pinch(d)
    hand_root:K2_SetRelativeTransform(frame(point.X-offset.X,point.Y-offset.Y,point.Z-offset.Z,.4))
end
do
    local b={math_library=km,visual=grip,string_rest={p={x=p[1],y=p[2],z=p[3]}}}
    pickup.bow=b
    aim_pinch(world(grip.tr,vec(p[1]-10,p[2],p[3])))
    hand:K2_SetRelativeLocation(vec(cal.p.X,cal.p.Y+34,cal.p.Z))
    pickup.r={contact={obj=hand,shift=true,base={x=cal.p.X,y=cal.p.Y,z=cal.p.Z}}}
    assert(pickup.bow_line_gap(b)<1e-8)
    assert(error_cm(b.frame_pinch,pickup.bow_pinch(d))<1e-8)
    assert(error_cm(b.frame_pinch,pickup.bow_pinch(d,pickup.r.contact))>33.9)
    hand:K2_SetRelativeTransform(cal);pickup.r={}
end
function side_pull(hz,side_speed,side_travel,along_speed)
    rig.right_driver=d;rig.bow_pose=true;rig.weapon=grip
    local b={math_library=km,visual=grip,string_rest={p={x=p[1],y=p[2],z=p[3]}}}
    pickup.bow=b
    local left={x=0,y=0,z=0}
    local elapsed=0
    while elapsed<.7 do
        local side=math.min(side_travel,elapsed*side_speed)
        local axial=math.min(40,elapsed*along_speed)
        -- Both controllers translate and turn with the player.
        grip:K2_SetRelativeTransform(frame(50+72*elapsed,27,6,.5+elapsed))
        aim_pinch(world(grip.tr,vec(p[1]-axial,p[2]+side,p[3])))
        local right={x=(15+axial)/100,y=side/100,z=0}
        local gap=pickup.bow_line_gap(b)
        assert(math.abs(gap-side)<1e-8)
        Core.bow_step(b,left,right,true,1/hz,true,elapsed==0,gap)
        if not b.active then
            assert(not Core.bow_step(b,left,right,false,1/hz,true,false,gap))
            return side
        end
        elapsed=elapsed+1/hz
    end
    assert(Core.bow_step(b,left,{x=.55,y=math.min(side_travel,elapsed*side_speed)/100,z=0},false,1/hz,true,false))
    return 0
end

local noop=function()end
function crossbow_render(hz,model,tier,gesture)
    local dt=1/hz
    local owner,pawn={},{}
    cfg={enabled=true};state={crossbow_active=true,hmd_active=true,crossbow_input={}}
    wheel={};menu_pointer={};dialogue_input={}
    rig={hand_driver=d,right_driver={finger_math=km},anchors={[hand]=hand_root},weapon=grip,
        owned={[grip]=owner},crossbow_fitted=model,crossbow_model=model}
    local node={bVisible=true,SetHiddenInGame=noop,SetAbsolute=noop,SetWorldScale3D=noop,K2_SetRelativeRotation=noop,
        K2_SetWorldLocationAndRotation=noop,K2_DetachFromComponent=noop,
        K2_AttachToComponent=function(self,rail)self.parent=rail;return true end,
        K2_SetRelativeLocation=function(self,pos)self.pos=pos end,SetVisibility=function(self,v)self.bVisible=v end}
    rig.crossbow_bolt={pawn=pawn,owner=owner,hit={},math=km,node=node,leases={}}
    km.TransformDirection=function(_,t,v)return world(frame(0,0,0,t.yaw),v)end
    km.MakeRotFromXZ=noop;km.MakeRotFromX=noop
    grip.K2_GetComponentScale=function(self)return vec(self.tr.s,self.tr.s,self.tr.s)end
    grip.SetMorphTarget=function(self,k,v)assert(k=='Crossbow_stretch');self.weight=v end
    pickup.bow={math_library=km};pickup.l={};pickup.crossbow_load=nil
    pickup.runtime={GetVRRangedTraining=function(_,who,crossbow)assert(who==pawn and crossbow);return tier end}
    pickup.at_quiver=function(_,s)assert(s=='l');return true end
    pickup.has_quiver_bolt=function()return true end
    pickup.prime_crossbow=function()return true end
    pickup.crossbow_flight_tick=noop;pickup.crossbow_component=noop;pickup.cancel_crossbow_shot=noop
    pickup.crossbow_preview=Bolt.new(function()return rig end,pickup,uevr.api,live,vec,Core.crossbow_nocks)
    local shots=0
    pickup.fire_crossbow=function()shots=shots+1;return true end
    local lost_side
    pose=function(side)if side~=lost_side then return {} end end
    d.bow_pose_last=nil;finger_phase='free'
    local n=Core.crossbow_nocks[model]
    local count=0
    local gap=0
    local function step(lt,rt,progress,side,elapsed)
        if rig.grip_display then pickup.restore_grip_display() end
        assert(hand.tr==cal and hand.AttachParent==hand_root)
        count=count+1
        grip:K2_SetRelativeTransform(frame(42+count*.18,68,-7,.6+count*.005,1.15))
        local pos=vec(n[1]+progress*n[4]+side/1.15,n[2]+progress*n[5],n[3]+progress*n[6])
        aim_pinch(world(grip.tr,pos))
        local g={bLeftTrigger=lt and 230 or 0,bRightTrigger=rt and 220 or 0,wButtons=8}
        Core.crossbow_input(state.crossbow_input,g,true,state.crossbow_bolt_phase)
        assert(g.wButtons==8 and g.bLeftTrigger==0 and g.bRightTrigger==0)
        pickup.crossbow_tick(pawn,{},elapsed or dt)
        if state.crossbow_string_held then
            assert(finger_phase=='draw' and hand.AttachParent==grip and node.parent==grip)
            -- Apply independent headset/compositor motion after gameplay. Inspect
            -- the actual bolt component position and the submitted mesh morph.
            grip:K2_SetRelativeTransform(frame(41+count*.12,72,-6,.62+count*.006,1.15))
            hand_root:K2_SetRelativeTransform(frame(15,100,60,-.81))
            local f=pickup.bow_pinch(d)
            local string=world(grip.tr,vec(n[1]+grip.weight*n[4],n[2]+grip.weight*n[5],n[3]+grip.weight*n[6]))
            local tail=world(grip.tr,vec(node.pos.X,node.pos.Y,node.pos.Z-.65576171875/grip.tr.s))
            gap=math.max(gap,error_cm(f,string),error_cm(f,tail))
        else assert(hand.AttachParent==hand_root) end
        return state.crossbow_bolt_phase
    end
    assert(step(false,false,0,0)=='empty')
    assert(step(true,false,0,0)=='held')
    assert(step(true,false,0,0)=='drawing')
    local saved=grip.weight
    assert(step(true,false,.25,0,.24)=='drawing' and grip.weight==saved)
    if gesture=='left_lost' or gesture=='right_lost' then
        lost_side=gesture=='left_lost' and 'l' or 'r'
        assert(step(true,true,.3,0)=='empty' and not state.crossbow_string_held and shots==0)
        return gap
    end
    if gesture=='jerk' then
        for i=1,math.ceil(.2*hz) do
            local phase=step(true,false,.25,i*dt*240)
            if phase=='held' then
                assert(shots==0 and not state.crossbow_string_held)
                assert(step(false,true,.25,40)=='empty' and shots==0)
                return gap
            end
        end
        error('deliberate pull failed to detach')
    end
    -- Slow movement below the rail used to release the string at just 4 cm.
    for i=1,math.ceil(hz*.65) do assert(step(true,false,.25,i*dt*46)=='drawing') end
    for i=1,math.ceil(1.7*hz) do step(true,false,math.min(1,.25+i*dt*3),30) end
    assert(state.crossbow_bolt_phase=='loaded' and state.crossbow_string_held)
    assert(step(true,false,1,30,.24)=='loaded' and state.crossbow_string_held)
    if gesture=='latched_jerk' then
        for i=1,math.ceil(.15*hz) do assert(step(true,false,1,30+i*dt*240)=='loaded') end
        assert(not state.crossbow_string_held and shots==0)
    end
    assert(step(false,false,1,30)=='loaded' and not state.crossbow_string_held)
    assert(step(false,true,1,30)=='empty' and shots==1)
    return gap
end
""")
lua.execute("""
local b={draw_time=1.1}
local bow={x=0,y=0,z=0}
local hand={x=.12,y=0,z=0}
Core.bow_step(b,bow,hand,true,.02,true,true,0)
hand.x=.34
for i=1,20 do Core.bow_step(b,bow,hand,true,.02,true,false,0) end
local before=b.pull_travel
hand.x=.52
Core.bow_step(b,bow,hand,true,.24,true,false,8)
assert(b.active and b.pull_travel==before)
assert(Core.bow_step(b,bow,hand,false,.02,true,false,8))
""")
for tier in range(3):
    for interrupted in (False, True):
        baseline, corrected = lua.globals().measure(tier, interrupted)
        if tier < 2:
            assert baseline > 20
        assert corrected < 1e-8
    print(f"Tier {tier}, 40 cm gesture: peak raw fingertip-to-nock gap {baseline:.2f} cm, mounted {corrected:.5f} cm")

for hz in (30, 60, 90, 120):
    side_pull = lua.globals().side_pull
    assert side_pull(hz, 50, 34, 400) == 0  # slow side drift, fast axial pull
    assert side_pull(hz, 240, 14, 380) == 0  # sharp short wobble
    detached = side_pull(hz, 240, 48, 180)
    assert 32 - 1e-8 <= detached <= 32 + 240 / hz
    for model in range(1, 5):
        for tier in range(3):
            for gesture in ("latch", "jerk", "latched_jerk", "left_lost", "right_lost"):
                assert lua.globals().crossbow_render(hz, model, tier, gesture) < 1e-8
    print(f"{hz} Hz: slow drift and short wobble held, bow detached at {detached:.1f} cm. "
          "Four crossbows and three tiers, string/bolt/fingertip gap <0.00001 cm.")

# A rendered hand cannot feed back into the next gameplay sample. The sleeve
# uses the mounted wrist while contact code still has its tracked pose.
tick = source[source.index("cb.on_post_engine_tick(function(_,dt)"):]
assert tick.index("pickup.restore_grip_display()") < tick.index("safe_update_rig(pawn)") < tick.index("pcall(pickup.bow_tick,")
assert tick.index("pcall(pickup.bow_visual)") < tick.index("pcall(pickup.finish_bow_sleeve,pawn)")
