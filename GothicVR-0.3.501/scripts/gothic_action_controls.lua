-- Quest scheme 2. Polling owns only numbers and button edges. The game tick
-- consumes one request, verifies the pawn and submits it to the native bridge.
local M={}
local grip_window,flick_window=.30,.36

local function stop(m)
    m.tap=nil;m.roll=nil;m.flick=nil;m.sprint=false;m.center=false
end

-- The game applies its own deadzone before LocomotionConfig_Player. In Build106
-- raw 0.78 still walks, 0.90 runs. Use radial hysteresis before that remap.
function M.gait(walk,r)
    if r<=.15 then walk.running=false;return 0 end
    walk.running=r>=(walk.running and .54 or .64)
    if walk.running then return math.min(1,.90+math.max(0,r-.64)*(.10/.36)) end
    return .40+(r-.15)*(.26/.49)
end

-- Let Gothic choose gait, acceleration and restrictions from its own gamepad
-- action. Rotate the packet into controller space using the last tracked yaw.
function M.steer(g,walk)
    local x,y=g.sThumbLX,g.sThumbLY
    local length=math.sqrt(x*x+y*y)
    local amount=M.gait(walk,length/32767)
    if amount==0 then g.sThumbLX=0;g.sThumbLY=0;return end
    local scale=amount*32767/length
    local c,s=walk.cos or 1,walk.sin or 0
    g.sThumbLX=math.floor((x*c+y*s)*scale+.5)
    g.sThumbLY=math.floor((y*c-x*s)*scale+.5)
end

-- The first squeeze goes to the normal hand interaction immediately. A grip
-- that picked up an object cannot become the first half of a roll on release.
local function occupied(h,support)
    return h.actor or h.menu_def or h.menu_visual or h.colony_map or h.npc or h.purse
        or h.loose_part or h.self_grab or h.climb or h.crossbow_hold or h.lute
        or (support and support.side=='l')
end

local function gesture(m,g,walk,grip_edge,now)
    local x,y=g.sThumbLX or 0,g.sThumbLY or 0
    local length=math.sqrt(x*x+y*y)
    local r=length/32767
    if m.flick and now-m.flick>flick_window then m.flick=nil end
    if grip_edge and not m.roll and not m.watch then
        if m.tap and r>=.30 then
            m.tap=nil;m.roll=true
            m.x=x;m.y=y;m.yaw=walk.yaw
        else m.tap=now end
    end
    if r<.78 then m.sprint=false end
    if r<=.30 then m.center=true
    elseif r>=.92 and m.center then
        m.center=false
        local dx,dy=x/length,y/length
        if m.flick and dx*m.dx+dy*m.dy>=.70 then
            m.sprint=true;m.began=now;m.flick=nil
        else m.flick=now;m.dx=dx;m.dy=dy end
    end
end

-- A wheel selection must survive multiple XInput polls of the same frame.
-- Reuse the normal X -> View routing so management owns its original Back key.
local function command(g,s,m,menu,world,now)
    local key=s.wheel_command
    s.wheel_command=nil
    if key and world then
        m.key=key;m.frame=s.ticks;m.at=now
        menu.input_serial=(menu.input_serial or 0)+1
    end
    if not m.key then return end
    local inventory=m.key=='inventory'
    if s.ticks~=m.frame or now-m.at>.08 or s.loading or
        (not world and not (inventory and menu.inventory_press=='open')) then
        m.key=nil;menu.input_serial=(menu.input_serial or 0)+1
        return
    end
    local mask=inventory and 8192 or 16
    if math.floor(g.wButtons/mask)%2==0 then g.wButtons=g.wButtons+mask end
end

function M.poll(g,s,walk,menu,context,enabled,now,left,support)
    local m=s.motion
    if not m then m={center=true,sprint=false,sent=false,ydown=s.control_y};s.motion=m end
    local bits=g.wButtons
    local x=math.floor(bits/8192)%2==1
    local y=math.floor(bits/32768)%2==1
    local xe,ye=x and not s.control_x,y and not m.ydown
    s.control_x,m.ydown=x,y
    local world=enabled and context=='world' and not menu.active
    local wheel=enabled and context=='wheel' and not s.furniture_pawn
    -- Ignored movement during an action does not give X to the inventory.
    local transient=enabled and context=='blocked' and (s.ui_blocked or s.interacting or s.native_hands)
        and not (s.loading or s.menu_active or s.furniture_pawn or s.downed_pawn or
            menu.blocking or menu.active or menu.overlay or menu.menu_kind or (menu.close_grace or 0)>0)
    local own=world or wheel or transient
    m.take_x=x and (own or m.take_x)
    m.take_y=y and (own or m.take_y)
    if m.take_x then bits=bits-8192 end
    if m.take_y then bits=bits-32768 end
    g.wButtons=bits
    if ye and (world or wheel) and math.floor(bits/16384)%2==0 then
        s.wheel_toggle='menu';s.wheel_pressed_at=now
    end
    local toggle
    if (world or wheel) and not (s.wheel_command or s.climbing or s.swim_pose or s.vr_rolling or menu.hold_left) then
        -- A wrist wheel owns the hands, not the walking stick. B is routed later in the packet.
        local edge=false
        if wheel or s.wheel_toggle or math.floor(bits/16384)%2==1 then
            m.tap=nil;m.roll=nil
        else
            -- Sample physical X before a wheel action can synthesize the inventory key.
            toggle=xe and not (left.colony_map or menu.requested or m.key or y or s.station_session)
            edge=not s.control_grip_l and math.floor(bits/256)%2==1
            if m.tap and now-m.tap>grip_window then m.tap=nil end
            if (edge or m.tap or m.roll) and (s.crossbow_active or s.station_candidate or
                s.mute_grip_l or occupied(left,support)) then
                m.tap=nil;m.roll=nil;edge=false
            end
        end
        m.sample=now
        gesture(m,g,walk,edge,now)
    else stop(m) end
    if s.wheel_command or m.key then command(g,s,m,menu,world,now) end
    return toggle
end

function M.tick(m,active,now,yaw,axes,runtime,vec)
    if not active or not m.sample or now-m.sample>.15 then stop(m) end
    local roll=m.roll and runtime:VRCanRoll()
    m.roll=nil
    if roll then stop(m) end
    -- Native SprintAction rejects a stationary pawn after the return to center.
    if m.sprint and not m.sent and now-m.began<.10 then return end
    if m.sent~=m.sprint then
        if runtime then runtime:QueueVRSprint(m.sprint) end
        m.sent=m.sprint
    end
    if roll then
        local axis=axes(m.x,m.y,m.yaw or yaw)
        runtime:QueueVRRoll(vec(axis.x,axis.y,0))
        m.watch=8
        return true
    end
end

return M
