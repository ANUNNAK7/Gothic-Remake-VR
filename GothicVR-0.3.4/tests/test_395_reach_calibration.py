"""Replay room-space poses through the optional menu meter. No VR hardware needed."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1]/'scripts'
lua = LuaRuntime()
lua.globals().module = lua.execute((scripts/'gothic_reach_calibration.lua').read_text('utf8'))
lua.execute("""
local created=0
UEVR_Vector3f={new=function() created=created+1;return {} end}
UEVR_Quaternionf=UEVR_Vector3f
cfg=setmetatable({}, {__newindex=function() error('measurement wrote settings') end})
for _,mode in ipairs({'openxr','openvr'}) do
    local hi,li,ri=0,mode=='openxr' and 1 or 7,mode=='openxr' and 2 or 3
    local h,l,r,angle,failed,fail_id={}, {}, {}, 0
    local calls=0
    local function pose(yaw,y,span,bias)
        angle=math.rad(yaw)
        local c,s=math.cos(angle),math.sin(angle)
        local function locate(p,x,y,z)
            p.x,p.y,p.z=2.5+x*c+z*s,y,-4-x*s+z*c
        end
        local drop=math.max(.32,math.min(.42,.23*span))*.53
        locate(h,0,y,0)
        locate(l,-span*.5-bias,y-drop,drop*.32)
        locate(r,span*.5-bias,y-drop,drop*.32)
    end
    local active=true
    local vr={
        is_openxr=function()return mode=='openxr' end,
        is_openvr=function()return mode=='openvr' end,
        is_hmd_active=function()return active end,
        is_runtime_ready=function()return true end,
        is_using_controllers=function()return true end,
        get_hmd_index=function()return hi end,
        get_left_controller_index=function()return li end,
        get_right_controller_index=function()return ri end,
        get_pose=function(i,p,q)
            calls=calls+1
            local pt=i==hi and h or i==li and l or i==ri and r
            assert(pt)
            local bad=i==fail_id and failed
            if bad=='exception' then error('disconnected') end
            if bad=='untouched' then return end
            p.x,p.y,p.z=pt.x,pt.y,pt.z
            local yaw=i==hi and angle or 0
            q.x,q.y,q.z,q.w=0,math.sin(yaw/2),0,math.cos(yaw/2)
            if bad=='nan' then p.y=0/0
            elseif bad=='infinite' then p.z=math.huge
            elseif bad=='zeroquat' then q.y,q.w=0,0
            elseif bad=='false' then return false
            elseif bad=='origin' then p.x,p.y,p.z=0,0,0
            end
        end
    }
    local initial=created
    local meter=module.new(vr)
    assert(calls==0 and created==initial)
    local function expect(state,dt)
        local status,a,b=meter:tick(dt or 1/60)
        assert(status==state,mode..' expected '..state..' got '..tostring(status))
        if status~='ready' then assert(a==nil and b==nil) end
        return a,b
    end
    for _,test in ipairs({
        {0,1.72,1.60,0,57.6,57.6,90},
        {90,1.16,1.60,.02,59.6,55.6,72},
        {-148,0,1.80,-.03,62.3,68.3,30},
        {177,1.60,1.32,0,46,46,60},
        {-38,1.20,2.18,0,84,84,20}
    }) do
        local yaw,y,span,bias,a,b,fps=table.unpack(test)
        meter:start()
        for i=1,math.ceil(fps*1.1) do
            pose(yaw,y,span,bias)
            l.y=l.y+.003*math.sin(i)
            r.z=r.z+.002*math.cos(i)
            local state,left,right=meter:tick(1/fps)
            if i<fps*.85 then assert(state=='hold') end
            if state=='ready' then assert(left==a and right==b) end
        end
        local prior=calls
        active=false
        for i=1,120 do
            local left,right=expect('ready')
            assert(left==a and right==b)
        end
        assert(calls==prior)
        active=true
    end
    meter:start()
    pose(0,1.61,1.60,0)
    for _,id in ipairs({hi,li,ri}) do
        for _,failure in ipairs({'exception','false','nan','infinite','untouched','zeroquat','origin'}) do
            if id~=hi or failure~='origin' then
                fail_id,failed=id,failure
                expect('tracking')
            end
        end
    end
    failed=nil
    local backup=li
    for _,id in ipairs({-1,4294967295,hi,ri}) do li=id;expect('tracking') end
    li=nil;expect('tracking');li=backup
    active=false;expect('tracking');active=true
    l.y=l.y-.22;expect('wait')
    pose(0,1.67,1.60,.13);expect('wait')
    pose(0,1.67,1.60,0);l,r=r,l;expect('wait')
    pose(0,1.67,1.60,0);angle=math.pi/2;expect('wait')
    pose(0,1.67,1.60,0);l.z=l.z-.30;r.z=r.z-.30;expect('wait')
    pose(0,1.67,.75,0);expect('wait')
    pose(0,1.67,2.34,0);expect('wait')
    for i=1,180 do
        pose(0,1.61,1.60,i%2==0 and -.024 or .024)
        expect('hold')
    end
    pose(0,1.61,1.60,0)
    expect('wait',.4)
    for i=1,40 do expect('hold') end
    li=19 -- Reconnected before completion. Old samples must be discarded.
    for i=1,40 do expect('hold') end
    fail_id,failed=ri,'untouched';expect('tracking');failed=nil
    for i=1,40 do expect('hold') end
    for i=1,18 do meter:tick(1/60) end
    expect('ready')
    assert(created==initial+5)
end
""")
print("PASS: OpenXR/OpenVR reach meter, rotated standing/seated poses, asymmetric reach, instability, stale output, reconnect, frozen result")
