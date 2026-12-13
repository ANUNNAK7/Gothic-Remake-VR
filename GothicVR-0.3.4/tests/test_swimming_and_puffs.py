from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime();l.globals().Core=l.execute(s)
l.execute('''
local zero={x=0,y=0,z=0}
local function stroke(axis,sign,fps)
    local m={};local total=0
    for i=0,fps do
        local p={x=0,y=0,z=0};p[axis]=sign*(85-50*i/fps)
        local f=Core.swim_stroke(m,p,1/fps,true)
        assert(f[axis]*sign>=0)
        total=total+f[axis]/fps*sign
    end
    return total,m
end
for _,axis in ipairs({'x','y','z'}) do
    for _,sign in ipairs({-1,1}) do assert(stroke(axis,sign,72)>25) end
end
local a=stroke('x',1,45);local b=stroke('x',1,90)
assert(a>55) -- a moderate broadside stroke now produces appreciable propulsion
assert(math.abs(a-b)/a<.04) -- time-based filtering, not a per-frame gain
local _,m=stroke('z',-1,72)
local reset=Core.swim_stroke(m,{x=200,y=0,z=0},.016,true)
assert(Core.distance(reset,zero)==0) -- tracking jump
reset=Core.swim_stroke(m,nil,.016,false);assert(not m.last and Core.distance(reset,zero)==0)
m={}
for i=0,72 do
    local f=Core.swim_stroke(m,{x=30+50*i/72,y=0,z=0},1/72,true,false,{x=0,y=0,z=1})
    assert(Core.distance(f,zero)==0) -- edge-on recovery adds no thrust
end
-- The same broadside stroke works on either side of the chest and on all axes.
for _,axis in ipairs({'x','y','z'}) do
    for _,sign in ipairs({-1,1}) do
        local hand={};local n={x=0,y=0,z=0};n[axis]=sign
        for i=0,10 do
            local pos={x=0,y=0,z=0};pos[axis]=sign*(15+2*i)
            local f=Core.swim_stroke(hand,pos,.02,true,false,n)
            if i>0 then assert(f[axis]*sign<0) end
        end
    end
end
local manual={}
local cycle={}
local forward={x=1,y=0,z=0}
local function sweep(x,z,n)
    return Core.swim_stroke(cycle,{x=x,y=0,z=z},.02,true,false,n,forward)
end
for i=0,20 do assert(sweep(16+i,0,forward).x==0) end
for i=1,20 do assert(sweep(36-i,0,forward).x>0) end
-- A curved recovery starting behind the chest after a pause never pushes
-- the player backwards. Test each hand's anatomical palm orientation.
for _,side in ipairs({'l','r'}) do
    local hand={}
    local down={x=0,y=0,z=side=='l' and -1 or 1}
    for i=0,18 do
        local f=Core.swim_stroke(hand,{x=-30+2*i,y=0,z=-10+i},.02,true,false,down,forward,side)
        assert(f.x>=0 and f.z>=0)
    end
    for i=1,16 do
        local f=Core.swim_stroke(hand,{x=6,y=0,z=8-2*i},.02,true,false,down,forward,side)
        assert(f.z>0)
    end
    for i=1,16 do
        local f=Core.swim_stroke(hand,{x=6,y=0,z=-24+2*i},.02,true,false,down,forward,side)
        assert(f.z>=0)
    end
end
for i=1,20 do assert(sweep(16+i,0,forward).x>=0) end
for i=1,20 do assert(sweep(36-i,0,forward).x>0) end
for i=1,10 do
    local force=sweep(16,i,{x=0,y=0,z=1})
    if i>=5 then assert(force.z<0) end
end
Core.swim_stroke(manual,{x=30,y=0,z=0},.02,true,true)
local thrust=Core.swim_stroke(manual,{x=33,y=0,z=0},.02,true,true)
assert(thrust.x==0 and not manual.last)
assert(Core.swim_stroke(manual,nil,.02,false,false).x==0 and not manual.last)
local near,away=Core.mouth_zone(14,'ItMi_Joint_01')
assert(near and not away)
near,away=Core.mouth_zone(19,'ItMi_Joint_01')
assert(not near and not away)
near,away=Core.mouth_zone(24,'ItMi_Joint_01')
assert(not near and away)
local vert={}
assert(Core.swim_vertical(vert,{x=100,y=0,z=20},.02)==nil)
assert(Core.swim_vertical(vert,{x=50,y=0,z=-55},.02)=='down')
assert(Core.swim_vertical(vert,zero,.12)=='down')
assert(Core.swim_vertical(vert,zero,.21)==nil)
assert(Core.swim_vertical(vert,{x=30,y=0,z=100},.02)=='up')
local g={wButtons=4,bRightTrigger=0}
Core.apply_swim_key(g,'Gamepad_FaceButton_Left');Core.apply_swim_key(g,'Gamepad_FaceButton_Left')
assert(g.wButtons==16388)
Core.apply_swim_key(g,'Gamepad_RightTrigger');assert(g.bRightTrigger==255)
''')
print('PASS: 3D power/recovery strokes, frame-rate stability, tracking loss and cigarette mouth thresholds')

# Reject an old or distant Flux readback, keep the last fallback waterline
# across a dive, and clear it completely on shore.
l.execute('''
pickup={};state={};cfg={enabled=true};wheel={};dialogue_input={};live=function(o) return o~=nil end
local water={IsAfterReadback=true,SurfaceActor={},FluxSurfaceLocation={X=100,Y=100,Z=52}}
testwater=water
pawn={K2_GetActorLocation=function() return {X=100,Y=100,Z=30} end,
  K2_GetComponentsByClass=function(_,cls) return cls=='data' and {water} or {} end}
uevr={api={find_uobject=function(_,name) return name:find('GothicFluxData') and 'data' or 'swim' end}}
stable_body={head_bone='head',source={GetSocketLocation=function() return {Z=49} end}}
pickup.runtime={CanSampleWater=function() return true end,CanSwim=function() return true end}
''')
l.execute(s[s.index('function pickup.flux_surface('):s.index('function pickup.swim_tick(')])
l.execute('''
pickup.water_pose(pawn,.1);assert(state.swim_surface_z==52 and not state.swim_diving)
testwater.FluxSurfaceLocation.X=900
pickup.water_pose(pawn,.1);assert(state.swim_surface_z==52 and not pickup.water.flux_z)
local surface_eye=state.swim_eye_z
pawn.K2_GetActorLocation=function() return {X=100,Y=100,Z=6} end
stable_body.source.GetSocketLocation=function() return {Z=25} end
pickup.water_pose(pawn,.1);assert(state.swim_surface_z==52 and state.swim_eye_z<=surface_eye-20)
testwater.FluxSurfaceLocation.X=100;testwater.IsAfterReadback=false
pickup.runtime.WaterDiving=true;pickup.water_pose(pawn,.1)
assert(state.swim_diving and state.swim_surface_z==52)
pickup.runtime.CanSwim=function() return false end;pickup.runtime.HasWadingSurface=true;pickup.runtime.WadingSurfaceZ=33
pickup.water_pose(pawn,.1);assert(state.swim_surface_z==33 and not pickup.water.estimated)
pickup.runtime.CanSampleWater=function() return false end
pickup.water_pose(pawn,.1);assert(not pickup.water and not state.swim_surface_z and not state.swim_pose)
state.swim_key='Gamepad_FaceButton_Right';state.swim_polled_key=state.swim_key;state.swim_serial=3
pickup.water={};pickup.swim={};pickup.forget_water_session()
assert(not state.swim_key and not pickup.water and not pickup.swim)
assert(state.swim_polled_key and state.swim_serial==3)
''')

# Exercise the real submission path with realistic diagonal, alternating
# hand trajectories. There is no grip button and one hand is at rest.
l.execute(s[s.index('function pickup.swim_tick('):s.index('cb.on_post_engine_tick(function(_,dt)')])
l.execute('''
diagnostic_vec=function(p) return p end
engine_vec=function(x,y,z) return {x=x,y=y,z=z} end
stable_body={body_yaw=0,tracker={K2_GetComponentLocation=function() return {x=0,y=0,z=165} end}}
snapshot={yaw=0,x=0,y=0,z=0};sampled_base=snapshot
local command
pickup.runtime.SubmitSwim=function(_,force,z) assert(math.abs(z)<=145);command=z end
pickup.runtime.SubmitSwimView=function() end
state.hmd_active=true;state.swim_pose=true
pickup.water={};pickup.l={};pickup.r={}
local function cycle(sign,side,hz)
    pickup.swim=nil
    local h=pickup[side];local other=pickup[side=='l' and 'r' or 'l'];other.contact=nil
    local nz=sign*(side=='l' and 1 or -1)*.55
    local seconds=0
    local function frame(x,z)
        seconds=seconds+1/hz
        state.ticks=(state.ticks or 0)+1
        h.contact={goal={x=x,y=15,z=z},tick=state.ticks,palm_normal={x=-.83,y=0,z=nz}}
        pickup.swim_tick(1/hz)
    end
    local x,z=25,125
    frame(x,z)
    for i=1,math.floor(hz*.4) do x=x+32/hz;z=z+sign*75/hz;frame(x,z) end
    local peak=command
    assert(sign*peak < -50, 'deliberate oblique stroke: '..tostring(peak))
    assert(pickup.swim.vertical==(sign==1 and 'down' or 'up'))
    for i=1,hz*3 do frame(x,z) end
    assert(not state.swim_key and math.abs(command+5)<.08, 'idle drift: '..tostring(command))
    return peak
end
for _,side in ipairs({'l','r'}) do
    for _,sign in ipairs({-1,1}) do
        local a=cycle(sign,side,45);local b=cycle(sign,side,90)
        assert(math.abs(a-b)<6)
    end
end
''')
print('PASS: alternating single-hand vertical strokes, reach rejection, idle descent goal, native key release')

l.execute('''
local forward,reverse,sideways,total,goalx,goaly
pickup.runtime.SubmitSwim=function(_,force,_,goal)
    forward=force.x;sideways=force.y;goalx=goal.x;goaly=goal.y
end
for _,hz in ipairs({45,90}) do
    for _,count in ipairs({1,2}) do
        pickup.swim=nil;stable_body.body_yaw=0
        total,reverse=0,0
        local drift=0
        for i=0,6*hz do
            state.ticks=state.ticks+1
            for _,hand in ipairs({'l','r'}) do
                local sign=hand=='l' and 1 or -1
                local t=(i/hz+(hand=='r' and .23 or 0))%1
                local drive=t<.4
                local p=drive and t/.4 or (t-.4)/.6
                local x=drive and 46-58*p or -12+58*p
                local y=(drive and 4 or 13)*math.sin(math.pi*p)
                -- Broadside return from the hip sweeps out and rises as
                -- the working arm pulls below it. The idle hand stays live.
                if count==1 and hand=='r' then x=12;y=0 end
                pickup[hand].contact={tick=state.ticks,
                    goal={x=x,y=-sign*(17+y),z=drive and 130 or 130+14*math.sin(math.pi*p)},
                    palm_normal={x=(drive and -.8 or .89)*sign,y=.38,z=.26*sign}}
            end
            pickup.swim_tick(1/hz)
            if i>=hz then
                total=total+goalx/hz
                drift=drift+goaly/hz
                reverse=reverse+math.max(0,-forward)/hz
            end
        end
        assert(total>240 and math.abs(drift)<.10*total and reverse<1 and (pickup.swim.reverse_switches or 0)==0,
            ('hip-return forward %.1f side %.1f reverse impulse %.2f'):format(total,drift,reverse))
        print(('hip return %d hand(s) at %d Hz: requested %.1f forward, %.1f lateral cm/s, reverse impulse %.2f'):format(
            count,hz,total/5,drift/5,reverse))
    end
end
local saved_line,saved_source=state.swim_surface_z,pickup.water.line_source
state.swim_surface_z=145;pickup.water.line_source='fluid_flux';state.swim_diving=false
for _,height in ipairs({154,134}) do
    pickup.swim=nil
    for i=0,25 do
        state.ticks=state.ticks+1
        for _,hand in ipairs({'l','r'}) do
            local sign=hand=='l' and 1 or -1
            pickup[hand].contact={tick=state.ticks,goal={x=10+i,y=-sign*18,z=height},palm_normal={x=sign,y=0,z=0}}
        end
        pickup.swim_tick(1/72)
    end
    if height>145 then assert(forward==0 and goalx==0,'dry palms pushed water')
    else assert(forward< -40 and goalx< -10,'wet palms lost intentional reverse') end
end
state.swim_surface_z=saved_line;pickup.water.line_source=saved_source
''')

# Exercise full cycles with a moving tracked origin, the real SubmitSwim
# arguments, and a simple water-drag plant. This is a model, not a capture
# of Gothic physics. The optional planar target must coast then settle.
l.execute('''
local function lane(hz)
    pickup.swim=nil
    local dt=1/hz
    local x,v,goal,last_v=0,0,0,0
    local reverse_elapsed,crossed
    stable_body.tracker.K2_GetComponentLocation=function() return {x=x,y=0,z=165} end
    pickup.runtime.SubmitSwim=function(_,force,z,g)
        goal=g.x
        assert(math.abs(goal)<=300.001 and math.abs(g.y)<.01)
        local difference=goal-v
        local measured=math.abs(v)
        if math.abs(force.x)>12 then
            local correction=1050+math.max(0,math.abs(goal)-170)*3
            v=v+math.max(-correction,math.min(correction,12*difference))*dt
        elseif math.abs(goal)>1 and v*goal>0 and measured>1 and difference*goal>0 then
            local coast=math.min(math.abs(difference)*8,360)*dt
            v=(v<0 and -1 or 1)*math.min(measured+coast,math.max(measured,last_v))
        end
        last_v=measured
        v=v*math.exp(-2.5*dt)
        x=x+v*dt
        if reverse_elapsed then
            reverse_elapsed=reverse_elapsed+dt
            if not crossed and v< -5 then crossed=reverse_elapsed end
        end
    end
    local function frame(reach,face,single)
        state.ticks=state.ticks+1
        for _,side in ipairs({'l','r'}) do
            local sign=side=='l' and 1 or -1
            pickup[side].contact={tick=state.ticks,goal={x=x+(single and side=='r' and 12 or reach),y=-18*sign,z=135},
                palm_normal={x=face*sign,y=0,z=math.sqrt(1-face*face)*sign}}
        end
        pickup.swim_tick(dt,{X=x,Y=0})
    end
    local function sweep(a,b,face,t,single)
        local steps=math.floor(t*hz+.5)
        for i=1,steps do frame(a+(b-a)*i/steps,face,single) end
    end
    frame(52,-.76)
    for i=1,4 do
        sweep(52,12,-.76,16/45)
        sweep(12,52,0,25/45)
        assert(v>15 and goal>15,'lost forward coast on recovery')
    end
    local forward_x=x
    sweep(52,12,-.76,16/45)
    local turning=x
    v=102;last_v=v;pickup.swim.glide_x=102;reverse_elapsed=0
    for i=1,5 do
        sweep(12,52,.76,16/45,true)
        sweep(52,12,0,25/45,true)
        if i>1 then assert(v< -10 and goal< -10,'lost reverse coast on recovery') end
    end
    local reverse_x=x-turning
    for i=1,5*hz do frame(12,0,true) end
    assert(forward_x>150 and reverse_x< -60)
    assert(crossed and crossed<1.45,'failed to reverse from +102 cm/s')
    assert(math.abs(v)<1 and math.abs(goal)<1)
    return forward_x,reverse_x,crossed
end
local a,b,t=lane(45);local c,d,u=lane(90)
assert(math.abs(a-c)<.04*math.max(a,c) and math.abs(b-d)<15)
print(('simulated net displacement (45/90 Hz) forward %.1f/%.1f, reverse %.1f/%.1f cm'):format(a,c,b,d))
print(('simulated reversal from +102 cm/s in %.2f/%.2f s'):format(t,u))
stable_body.tracker.K2_GetComponentLocation=function() return {x=0,y=0,z=165} end
''')

# Use the same length/cadence at both refresh rates. Compare ordinary
# and intensive power phases through the actual pickup->bridge arguments.
bridge=(Path(__file__).resolve().parents[1]/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
assert 'PlanarGoal.Y, 0.0f).GetClampedToMaxSize(300.0f)' in bridge
assert 'Math::Max(175.0f, GlideSpeed)' in bridge
l.execute('''
local function effort_lane(hz,length,period)
    pickup.swim=nil;local goal,velocity,previous,peak=0,0,0,0
    local dt=1/hz
    pickup.runtime.SubmitSwim=function(_,force,z,g)
        goal=g.x
        assert(math.abs(goal)<=300.001 and math.abs(g.y)<.01 and z>=-5.01 and z<=-4.99)
        local measured=velocity
        if math.abs(force.x)>12 then
            local cap=1050+3*math.max(0,goal-170)
            velocity=velocity+math.max(-cap,math.min(cap,12*(goal-velocity)))*dt
            velocity=math.min(math.max(175,goal,measured),velocity)
        elseif goal>1 and velocity>1 then
            velocity=math.min(math.max(measured,previous),velocity+math.max(0,math.min(360,8*(goal-velocity)))*dt)
        end
        previous=measured
        velocity=velocity*math.exp(-2.5*dt)
        peak=math.max(peak,goal)
    end
    local function frame(t)
        state.ticks=state.ticks+1
        for _,hand in ipairs({'l','r'}) do
            local phase=(t/period+(hand=='l' and 0 or .46))%1
            local pull=phase<.42
            local progress=pull and phase/.42 or (1-phase)/.58
            local sign=hand=='l' and 1 or -1
            pickup[hand].contact={tick=state.ticks,goal={x=48-length*progress,y=-sign*19,z=136},
                palm_normal={x=(pull and -.85 or 0)*sign,y=0,z=.45*sign}}
        end
        pickup.swim_tick(dt)
    end
    local mean,model=0,0
    for i=1,7*hz do
        frame(i/hz)
        if i>3*hz then mean=mean+goal*dt;model=model+velocity*dt end
    end
    for i=1,6*hz do frame(7) end
    assert(math.abs(goal)<1 and math.abs(velocity)<1)
    return mean/4,model/4,peak
end
for _,hz in ipairs({45,90}) do
    local gentle,vg=effort_lane(hz,24,1.45)
    local routine,vr=effort_lane(hz,40,1.10)
    local hard,vh,peak=effort_lane(hz,52,.72)
    assert(gentle>0 and gentle<80 and routine>gentle and hard>routine+50 and vh>170 and peak>240)
    print(('effort %d Hz, target %.1f / %.1f / %.1f, model %.1f / %.1f / %.1f cm/s'):format(hz,gentle,routine,hard,vg,vr,vh))
end
''')

l.execute('''
local forward={x=1,y=0,z=0}
for _,hz in ipairs({45,90}) do
    for _,side in ipairs({'l','r'}) do
        local polarity=side=='l' and 1 or -1
        for _,direction in ipairs({{1,0},{0,1},{0,-1}}) do
            local x,y=direction[1],direction[2]
            local hand={}
            local peak=0
            local n={x=x*polarity*.7,y=y*polarity*.7,z=.714}
            local function sample(distance,normal)
                return Core.swim_stroke(hand,{x=25+distance*x,y=15+distance*y,z=15},
                    1/hz,true,false,normal,forward,side)
            end
            for i=0,math.floor(hz*.45) do
                local f=sample(80*i/hz,n)
                peak=math.max(peak,-(x*f.x+y*f.y))
            end
            assert(peak>215,'weak side/back drive: '..tostring(peak))
            for i=1,math.floor(hz*.45) do
                local f=sample(80*(math.floor(hz*.45)-i)/hz,{x=0,y=0,z=1})
                assert(x*f.x+y*f.y<.01,'reverse on recovery')
            end
        end
    end
end
''')
print('PASS: left/right broadside sweeps, backward paddle, edge-on recovery at 45/90 Hz')

l.execute('''
local function rotated_lane(hz,body_angle,hands)
    local fx,fy,gx,gy
    pickup.swim=nil;stable_body.body_yaw=body_angle
    local dt=1/hz
    pickup.runtime.SubmitSwim=function(_,f,_,g) fx,fy,gx,gy=f.x,f.y,g.x,g.y end
    local function frame(reach,turn)
        state.ticks=state.ticks+1
        snapshot={yaw=turn,x=0,y=0,z=0};sampled_base=snapshot
        local a=math.rad(turn)
        for _,side in ipairs({'l','r'}) do
            local sign=side=='l' and 1 or -1
            local s=(side=='l' or hands==2) and reach or 0
            local u,v=-.8,.6
            if side=='r' and hands==2 then u,v=-.6,.8 end
            local x,y=43+s*u,-sign*18+s*v
            local c,d=math.cos(a),math.sin(a)
            pickup[side].contact={tick=state.ticks,goal={x=c*x-d*y,y=d*x+c*y,z=145},
                palm_normal={x=sign*(c*u-d*v),y=sign*(d*u+c*v),z=0}}
        end
        pickup.swim_tick(dt)
    end
    frame(0,0)
    for i=1,hz do frame(0,90*i/hz);assert(math.abs(fx)+math.abs(fy)+math.abs(gx)+math.abs(gy)<.001,'false stroke on stick turn') end
    for i=1,math.floor(.45*hz) do frame(80*i/hz,90) end
    local power=math.sqrt(gx*gx+gy*gy)
    -- Sweep (-.8,+.6) rotated 90 degrees, body reaction (+.6,+.8).
    local nx,ny=.6,.8
    if hands==2 then nx,ny=math.sqrt(.5),math.sqrt(.5) end
    local agreement=(gx*nx+gy*ny)/math.max(.001,power)
    assert(power>25 and agreement>.996,'world-space path '..agreement..' speed '..power)
    local last=power
    for i=1,math.floor(.5*hz) do
        frame(80*math.floor(.45*hz)/hz,90+i/hz*60)
        local speed=math.sqrt(gx*gx+gy*gy)
        assert(speed<=last+.0001 and math.abs(fx)+math.abs(fy)<.01,'coast gained new energy')
        last=speed
    end
    return agreement
end
for _,hz in ipairs({45,90}) do
    for _,angle in ipairs({0,61,137}) do
        for _,hands in ipairs({1,2}) do rotated_lane(hz,angle,hands) end
    end
end
snapshot={yaw=0,x=0,y=0,z=0};sampled_base=snapshot;stable_body.body_yaw=0
print('PASS: world reaction at three torso angles, two distinct hand paths, stationary stick turn and bounded coast')
''')

# Submit real two-hand trajectories through the game-tick path. Switch
# modes immediately on successive strokes, with no idle tracking frames.
l.execute('''
local command,integral
pickup.runtime.SubmitSwim=function(_,force) command=force.x end
for _,hz in ipairs({45,90}) do
    pickup.swim=nil
    local function frame(reach,face,width,right_reach)
        state.ticks=state.ticks+1
        for _,side in ipairs({'l','r'}) do
            local sign=side=='l' and 1 or -1
            pickup[side].contact={goal={x=(side=='r' and right_reach) or reach,y=-sign*width,z=140},tick=state.ticks,
                palm_normal={x=sign*face,y=sign*math.sqrt(1-face*face),z=0}}
        end
        pickup.swim_tick(1/hz)
        integral=integral+command/hz
    end
    local function sweep(a,b,face,width)
        integral=0
        local count=math.floor(hz*.44)
        for i=1,count do frame(a+(b-a)*i/count,face,width) end
        return integral
    end
    integral=0
    frame(48,-.8,16)
    assert(sweep(48,12,-.8,16)>20)
    local reverse=sweep(12,48,.86,16)
    assert(reverse< -25,'two-handed push after swimming forward: '..reverse)
    for i=1,2 do
        sweep(48,12,0,16)
        assert(sweep(12,48,.86,16)< -40)
    end
    local ahead=sweep(48,12,-.8,16)
    assert(ahead>10 and command>120,'switch back to forward: '..ahead)
    -- A narrow broadside recovery (hands together) must remain unpowered.
    sweep(12,48,.86,4)
    assert(command>=0 and pickup.swim.l.stroke_mode=='forward')
    sweep(48,12,-.8,16)
    integral=0
    for i=1,math.floor(.55*hz) do
        local function reach(t) return 12+math.min(36,math.max(0,t)*88) end
        frame(reach(i/hz),.86,16,reach(i/hz-.1))
    end
    assert(integral< -20,'staggered open palms must still propel backwards')
    print(('bilateral push at %d Hz: %.1f cm/s integrated command, next forward %.1f'):format(hz,reverse,ahead))
    -- Both palms start well forward of the old chest box. The first has
    -- already stopped when the other has moved far enough to confirm.
    sweep(70,43,-.8,15)
    integral=0
    local switches=pickup.swim.reverse_switches or 0
    for i=1,math.ceil(.78*hz) do
        local function reach(t) return 43+math.min(17,math.max(0,t)*76) end
        frame(reach(i/hz),.41,15,reach(i/hz-.28))
    end
    assert(integral< -16 and (pickup.swim.reverse_switches or 0)>switches,
        ('wide-window push not submitted %.2f'):format(integral))
    print(('staggered 280 ms oblique push %d Hz: %.1f cm/s'):format(hz,integral))
    -- Mixed vertical/planar strokes occur in the 246 field log. It lacks
    -- wrist poses, so exercise synthetic oblique palms and a missing bone
    -- normal explicitly rather than reconstructing a pose from net force.
    sweep(60,24,-.82,16)
    for cycle=1,3 do
        integral=0
        for step=1,math.floor(.48*hz) do
            local travel=step/hz*70
            state.ticks=state.ticks+1
            for _,side in ipairs({'l','r'}) do
                pickup[side].contact={tick=state.ticks,goal={x=24+travel,y=(side=='l' and -18 or 18),z=140-.88*travel},
                    palm_normal=side=='l' and {x=.14,y=.54,z=-.83} or nil}
            end
            pickup.swim_tick(1/hz)
            integral=integral+command/hz
        end
        assert(integral< -60,'oblique push lost when the wrist turned: '..integral)
        sweep(57,24,0,18)
        assert(command<=.01,'reverse recovery pushed forward: '..command)
    end
    -- A continuous front crawl produces broadside returns half a cycle
    -- apart. Run both hands together through the real bilateral detector.
    for _,period in ipairs({1,.6}) do
    pickup.swim=nil
    for i=0,5*hz do
        local phase=(i/hz/period)%1
        local x=25+21*math.cos(2*math.pi*phase)
        state.ticks=state.ticks+1
        for _,side in ipairs({'l','r'}) do
            local sign=side=='l' and 1 or -1
            local ph=(phase+(side=='l' and 0 or .5))%1
            pickup[side].contact={goal={x=side=='l' and x or 50-x,y=-sign*16,z=140},tick=state.ticks,
                palm_normal={x=(ph<.5 and -.8 or .92)*sign,y=0,z=.38*sign}}
        end
        pickup.swim_tick(1/hz)
        if i>hz then assert(command>=0 and (pickup.swim.reverse_switches or 0)==0) end
    end
    end
end
''')

# Integrate the force actually delivered to native over six complete
# alternating cycles, including the broadside part of the return.
l.execute('''
local function alternating(hz,yaw,broad)
    local fwd={x=math.cos(yaw),y=math.sin(yaw)}
    local hands={l={},r={}}
    local total,reverse=0,0
    for frame=0,6*hz do
        local net=0
        for _,side in ipairs({'l','r'}) do
            local phase=(frame/hz+(side=='l' and 0 or .5))%1
            local wave=math.cos(2*math.pi*phase)
            local reach=25+21*wave
            local wide=(side=='l' and -1 or 1)*(22+4*math.sin(2*math.pi*phase))
            local p={x=fwd.x*reach-fwd.y*wide,y=fwd.y*reach+fwd.x*wide,z=5+4*wave}
            local sign=side=='l' and 1 or -1
            local nx=(phase<.5 and -.82 or broad)*sign
            local n={x=fwd.x*nx,y=fwd.y*nx,z=math.sqrt(1-nx*nx)*sign}
            local force=Core.swim_stroke(hands[side],p,1/hz,true,false,n,fwd,side)
            net=net+force.x*fwd.x+force.y*fwd.y
        end
        if frame>=hz then
            total=total+net/hz
            reverse=reverse+math.max(-net,0)/hz
        end
    end
    return total/5,reverse
end
for _,yaw in ipairs({0,1.57,2.4}) do
    for _,broad in ipairs({.45,.95}) do
        local a,ra=alternating(45,yaw,broad)
        local b,rb=alternating(90,yaw,broad)
        assert(a>150 and b>150 and ra<.01 and rb<.01,
            ('net %.2f %.2f, reverse %.2f %.2f'):format(a,b,ra,rb))
        assert(math.abs(a-b)<12)
        if yaw==0 then print(('forward %.2f/%.2f cm/s² at 45/90 Hz, reverse %.2f/%.2f'):format(a,b,ra,rb)) end
    end
end
''')
