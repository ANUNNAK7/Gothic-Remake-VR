from pathlib import Path
import json
import sys

from lupa.lua54 import LuaRuntime

build = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().Air = vm.execute((build/'scripts/gothic_air_catch.lua').read_bytes())
vm.globals().Core = vm.execute((build/'scripts/gothic_vr.lua').read_bytes())

vm.execute('''
function series(hz)
    local dt=1/hz
    local hand={x=0,y=0,z=0}
    local world={}
    local function vec(x,z) return {x=x,y=0,z=z} end
    local blocked=false
    local touches=0
    local scene=Air.new({
        world=function(a) return a.world end,position=function(a) return a.p end,
        eligible=function(a) return not a.held end,
        surface=function(a,p)
            local dx,dz=p.x-a.p.x,p.z-a.p.z
            local n=math.sqrt(dx*dx+dz*dz)
            return math.max(0,n-3), n<=3 and p or vec(a.p.x+3*dx/n,a.p.z+3*dz/n)
        end,
        clear=function() touches=touches+1;return not blocked end,
    })
    local caught,old=0,0
    local ball={world=world}
    -- Reuse the same actor for twelve ballistic tosses. The receiving hand
    -- closes about 65 ms ahead of the crossing and stays at the palm position.
    for toss=1,12 do
        local sign=toss%2==1 and 1 or -1
        local side=sign==1 and 'r' or 'l'
        local start_x=-sign*24;local T=.55
        hand=vec(-start_x,0)
        ball.p=vec(start_x,0);scene.release(ball)
        local found=false
        local grip_frame=math.floor((T-.065)*hz+.5)
        for i=1,math.ceil((T+.1)*hz) do
            local t=i*dt
            ball.p=vec(start_x+sign*48*t/T,490*t*(T-t))
            scene.tick(world,dt)
            local pressed=i==grip_frame
            local a,point=scene.hand(side,hand,pressed,i>=grip_frame,dt,i)
            if pressed and Core.distance(ball.p,hand)<=8 then old=old+1 end
            if a then
                assert(a==ball and Core.distance(hand,point)<=24)
                scene.remove(a);scene.cancel(side)
                assert(not scene.active())
                found=true;break
            end
        end
        if found then caught=caught+1 end
    end
    assert(caught==12 and old==0 and touches==12)
    -- Collision between two samples, opposing motion, independent of frame rate.
    local a={world=world,p=vec(-10,0)};scene.release(a);scene.tick(world,dt)
    scene.hand('l',vec(10,0),false,false,dt,1)
    a.p=vec(10,0);scene.tick(world,dt)
    blocked=true;assert(scene.hand('l',vec(-10,0),true,true,dt,2)==nil)
    blocked=false
    a.p=vec(-10,0);scene.tick(world,dt)
    assert(scene.hand('l',vec(10,0),false,true,dt,3)==a)
    scene.cancel('l')
    assert(not scene.hand('l',a.p,false,true,dt,4))
    scene.tick({},dt);assert(not scene.active())
    scene.release(a);scene.tick(world,.25);assert(not scene.active())
    -- An early press cannot later collect a resting item indefinitely.
    scene.release(a);scene.hand('r',vec(100,0),true,true,dt,1)
    for i=2,hz do scene.tick(world,dt);assert(not scene.hand('r',vec(100,0),false,true,dt,i)) end
    assert(not scene.hand('r',a.p,false,true,dt,hz+1))
    assert(not scene.active())
    -- Nearby airborne props compete by contact distance; occupied hands and
    -- objects behind an obstruction cannot steal an already selected item.
    scene.reset()
    local b={world=world,p=vec(1,0)}
    a.p=vec(6,0);scene.release(a);scene.release(b);scene.tick(world,dt)
    assert(scene.hand('r',vec(0,0),true,true,dt,1)==b)
    b.held=true;assert(scene.hand('r',vec(0,0),true,true,dt,2)==a)
    return caught
end
function cascade(hz)
    local dt=1/hz
    local beat,flight=.24,.62
    local world={}
    local function vec(x,z) return {x=x,y=0,z=z} end
    local palms={l=vec(-22,0),r=vec(22,0)}
    local scene=Air.new({
        world=function() return world end, position=function(a) return a.p end,
        eligible=function(a) return not a.held end, clear=function() return true end,
        surface=function(a,p) return math.max(0,Core.distance(a.p,p)-3),p end,
    })
    local balls={{},{},{}}
    local was_down,held={},{}
    local next_toss,catches,max_air=0,0,0
    for frame=0,math.ceil((23*beat+flight+.2)*hz) do
        local now=frame*dt
        if next_toss<24 and now>=next_toss*beat then
            local side=next_toss%2==0 and 'l' or 'r'
            local a=balls[1+next_toss%3]
            if next_toss>=3 then assert(held[side]==a,'missed rethrow') end
            a.start,a.from,a.to=now,side,side=='l' and 'r' or 'l'
            a.p,a.held=palms[side],false
            held[side]=nil
            scene.release(a)
            next_toss=next_toss+1
        end
        local near={}
        local airborne=0
        for _,a in ipairs(balls) do
            if a.start and not a.held then
                airborne=airborne+1
                local t=now-a.start
                local start=palms[a.from].x
                a.p=vec(start*(1-2*t/flight),490*t*(flight-t))
                if t>=flight-.065 then near[a.to]=a end
            end
        end
        max_air=math.max(max_air,airborne)
        scene.tick(world,dt)
        for _,side in ipairs({'l','r'}) do
            local down=near[side]~=nil or held[side]~=nil
            local a=scene.hand(side,palms[side],down and not was_down[side],down,dt,frame)
            was_down[side]=down
            if a then
                assert(a==near[side] and not held[side] and not a.held)
                a.held=true;held[side]=a;catches=catches+1
                scene.remove(a);scene.cancel(side)
            end
            -- The final three receptions go into a basket to end the pattern.
            if next_toss==24 and held[side] then held[side]=nil end
        end
    end
    assert(catches==24 and max_air==3 and not scene.active())
    return catches
end
function flick(core,hz)
    local dt=1/hz
    local h={steps={}}
    local t=0
    local function point(t) return {x=0,y=0,z=2000*math.max(0,t)^2} end
    for i=-hz,0 do core.throw_sample(h,point(i*dt),nil,dt) end
    local n=math.floor(.1*hz+.5)
    local v
    for i=1,n do t=i*dt;v=core.throw_sample(h,point(t),nil,dt) end
    return v.z
end
''')
for hz in (30, 45, 60, 90, 120):
    assert vm.globals().series(hz)==12
    assert vm.globals().cascade(hz)==24
print('PASS: 60 single-prop catches and 120 three-prop cascade catches at 30-120 Hz, swept contact, obstruction and target selection')
if len(sys.argv)==3:
    previous=vm.execute(Path(sys.argv[1]).read_bytes())
    samples=[dict(hz=h, build330_cm_s=vm.globals().flick(previous,h),
                  build332_cm_s=vm.globals().flick(vm.globals().Core,h), caught=12,
                  total=12, cascade_catches=vm.globals().cascade(h), cascade_throws=24) for h in (30,45,60,90,120)]
    Path(sys.argv[2]).write_text(json.dumps(samples,indent=2)+'\n',encoding='utf-8')
