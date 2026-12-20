"""Replay both wrist wheels with the actual XInput callback, walk, and sprint paths."""
from pathlib import Path
from test_398_walk_resume import replay

scripts = Path(__file__).resolve().parents[1] / 'scripts'
vm = replay(scripts)
source = (scripts / 'gothic_vr.lua').read_text('utf-8')
start = source.index('function pickup.motion_tick(')
vm.execute(source[start:source.index('function pickup.vertical_tick(', start)])
vm.execute("""
local B,Y,X,L,R=16384,32768,8192,256,512
local edges={}
pickup.runtime_pawn=hero
pickup.runtime={
    VRCanRoll=function() error('a grab in a wheel cannot roll') end,
    QueueVRSprint=function(_,on) edges[#edges+1]=on end
}
local function frame(x,y,b)
    local g=packet(x,y,0,0,b)
    if state.motion then pickup.motion_tick(hero,0) end
    return g
end
-- The actual ring opening and icon selection have a separate tracker replay.
local function ring(x,y,b)
    local g=frame(x,y,b)
    local left=b==Y
    assert(state.wheel_toggle==(left and 'menu' or true))
    assert(g.wButtons==0 and not state.weapon_toggle)
    wheel.open=not wheel.open or wheel.left~=left
    wheel.left=wheel.open and left or false
    state.wheel_toggle=false
    return g
end
local function equal(g,ref)
    assert(g.sThumbLX==ref.sThumbLX and g.sThumbLY==ref.sThumbLY)
    assert(not menu_pointer.hold_left and not state.weapon_toggle)
end
for _,b in ipairs({B,Y}) do
    local other=b==B and Y or B
    edges={}
    for _,axis in ipairs({{0,13000},{0,23000},{-25000,18000},{12000,-10000},{-32000,0}}) do
        local x,y=axis[1],axis[2]
        reset(2)
        local ref=frame(x,y)
        assert(ref.sThumbLX~=0 or ref.sThumbLY~=0)
        equal(ring(x,y,b),ref)
        for n=1,90 do equal(frame(x,y,n<5 and b or 0),ref) end
        equal(ring(x,y,other),ref)
        equal(frame(x,y),ref)
        equal(ring(x,y,other),ref)
        assert(not wheel.open)
        equal(frame(x,y),ref)
        assert(#edges==0)
    end
    -- Crossing the wheel boundary inside the run/walk hysteresis band.
    reset(2)
    frame(0,24000)
    local running=frame(0,18500)
    assert(running.sThumbLY>28000)
    equal(ring(0,18500,b),running)
    local sideways=frame(-18500,0)
    assert(sideways.sThumbLX< -28000 and sideways.sThumbLY==0)
    assert(frame(0,14500).sThumbLY<22000)
    assert(frame(0,0).sThumbLY==0)
    for _,inside in ipairs({false,true}) do
        reset(2);edges={}
        if inside then ring(0,0,b);frame(0,0) end
        frame(0,32767);frame(0,0)
        for n=1,12 do frame(0,32767) end
        assert(#edges==1 and edges[1])
        if not inside then ring(0,32767,b) end
        for n=1,40 do
            local buttons=(n==4 or n==9) and L+R+X or 0
            local g=frame(0,32767,buttons)
            assert(g.sThumbLY==32767 and g.wButtons==0 and not state.weapon_toggle)
            assert(state.motion.sprint and state.motion.sent and not state.motion.tap)
        end
        ring(0,32767,other);frame(0,32767)
        assert(#edges==1 and state.motion.sprint)
        if not inside then ring(0,32767,other);frame(0,32767) end
        assert(#edges==1 and state.motion.sprint)
        frame(0,0)
        assert(#edges==2 and edges[2]==false and not state.motion.sprint)
        if inside then ring(0,0,other);frame(0,0) end
        edges={}
    end
    -- No stale sprint after losing a controller, or when a real UI owns the stick.
    for _,kind in ipairs({'disconnected','pause','inventory','dialogue'}) do
        reset(2);edges={}
        frame(0,32767);frame(0,0)
        for n=1,12 do frame(0,32767) end
        ring(0,32767,b);frame(0,32767)
        assert(#edges==1 and edges[1])
        if kind=='disconnected' then
            now=now+.2;pickup.motion_tick(hero,0)
        else
            local dialog=kind=='dialogue'
            dialogue_input.active=dialog
            if not dialog then
                state.menu_active=true;menu_pointer.blocking=true
                menu_pointer.menu_kind=kind;menu_pointer.widget_menu=true
            end
            local g=frame(0,32767)
            assert(g.sThumbLY==0 and not moved,kind)
        end
        assert(#edges==2 and edges[2]==false,kind)
    end
end
-- Classic uses AddMovementInput once, with the original gamepad axes consumed.
reset(1)
frame(0,24000);assert(moved)
ring(0,24000,B);assert(moved)
for n=1,20 do
    local g=frame(0,24000)
    assert(moved and g.sThumbLY==0 and not state.motion)
end
ring(0,24000,B);assert(moved and not wheel.open)
frame(0,0);assert(not moved)
""")
print("PASS: B/Y walk, run, hysteresis, sprint start/stop, grip isolation, menus, lost input, Classic")
