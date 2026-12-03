local M={}

-- Centimetres in SM_ItMi_Lute, measured at the NPC prop's playing pivot.
-- The wrist sits behind the neck, with the MCP joints approaching the curved
-- edge. Local +Y is the string face; +Z runs along the neck to the pegbox.
M.grip={x=-6.5,y=-3.0,z=48.45}
M.wrist_in_mesh={x=0,y=0,z=.316227766,w=.948683298}
-- Left-hand joint orientations in the anatomical wrist frame, sampled from
-- A_Man_PlayLute_Idle_01. Each row runs proximal to distal. The thumb
-- follows the back of the VR neck toward +Z; other digits keep the NPC pose.
M.chords={
    {
        thumb={{-0.73510,-0.22696,-0.26899,0.57945},{-0.75924,-0.23496,-0.36226,0.48694},{-0.57759,-0.42827,-0.49953,0.48317}},
        index={{0.01416,-0.09445,-0.11546,0.98871},{-0.04225,-0.08565,0.46922,0.87790},{-0.07879,-0.05398,0.83908,0.53555}},
        middle={{-0.01417,0.02910,-0.05795,0.99779},{0.00577,0.03185,0.54306,0.83907},{0.01901,0.02619,0.85327,0.52046}},
        ring={{-0.03380,0.10262,-0.11520,0.98745},{0.03847,0.10096,0.53316,0.83909},{0.08556,0.06597,0.89309,0.43671}},
        pinky={{0.03696,0.19608,-0.03397,0.97930},{0.13152,0.15005,0.46868,0.86054},{0.14464,0.13745,0.54511,0.81427}},
    },
    {
        thumb={{-0.76072,-0.21448,-0.27904,0.54538},{-0.78390,-0.21551,-0.37416,0.44617},{-0.59770,-0.40654,-0.51736,0.45806}},
        index={{-0.05649,0.01184,0.28690,0.95622},{-0.05563,0.01538,0.34671,0.93620},{-0.05532,0.01646,0.36484,0.92928}},
        middle={{-0.02478,-0.03081,0.32310,0.94554},{-0.02853,-0.02737,0.44190,0.89619},{-0.02897,-0.02691,0.45634,0.88893}},
        ring={{-0.04978,-0.06021,-0.14477,0.98638},{-0.07661,-0.01535,0.50954,0.85689},{-0.07333,0.02695,0.88226,0.46423}},
        pinky={{0.02423,-0.06389,-0.11540,0.99097},{-0.01163,-0.06734,0.40449,0.91199},{-0.04318,-0.05296,0.80001,0.59608}},
    },
    {
        thumb={{-0.74591,-0.22184,-0.27322,0.56547},{-0.76494,-0.23067,-0.36501,0.47794},{-0.58203,-0.42363,-0.50346,0.47781}},
        index={{-0.05467,-0.01171,-0.11215,0.99212},{-0.04947,0.02606,0.54995,0.83332},{-0.02354,0.05072,0.94259,0.32923}},
        middle={{-0.01677,-0.03509,0.07228,0.99663},{-0.03329,-0.02011,0.60799,0.79299},{-0.03878,-0.00293,0.90037,0.43339}},
        ring={{-0.06533,-0.03922,0.17653,0.98134},{-0.07439,-0.01653,0.47797,0.87507},{-0.07206,0.02478,0.86485,0.49622}},
        pinky={{0.03515,0.03171,-0.11176,0.99261},{0.04639,0.00944,0.40846,0.91155},{0.04514,-0.01428,0.79974,0.59848}},
    },
    {
        thumb={{-0.73642,-0.22634,-0.26950,0.57777},{-0.75416,-0.23870,-0.35981,0.49478},{-0.57202,-0.43396,-0.49459,0.48975}},
        index={{-0.03075,-0.04181,0.03141,0.99816},{-0.04417,-0.02726,0.40286,0.91379},{-0.05177,-0.00378,0.77931,0.62448}},
        middle={{-0.00800,-0.03791,-0.16708,0.98518},{-0.03480,-0.01704,0.67332,0.73833},{-0.03874,0.00049,0.93399,0.35518}},
        ring={{-0.04844,-0.05857,-0.16573,0.98324},{-0.07593,0.00351,0.68625,0.72338},{-0.07082,0.02760,0.88147,0.46609}},
        pinky={{0.04190,0.02272,0.13107,0.99023},{0.04763,-0.00174,0.61636,0.78602},{0.04082,-0.02461,0.92009,0.38880}},
    },
}

-- Each new phrase follows the picked rhythm. Hold the last chord at rest.
function M.advance_chord(s,stroke,dt)
    s.chord=s.chord or 1
    if stroke then
        s.beats=(s.beats or 0)+1
        if s.beats%3==0 then
            s.previous=s.chord
            s.chord=s.chord%#M.chords+1
            s.blend=0
        end
    end
    if s.previous then
        s.blend=math.min(1,s.blend+math.min(dt or 0,.1)/.20)
        if s.blend==1 then s.previous=nil end
    end
end
local face=6.54
local sections={
    {-14.48,2,3},{-12,9.6,-1.5},{-7.5,15.1,-5.3},{-2.5,16.4,-6.3},
    {3,16.66,-6.46},{8,16.1,-6.2},{13,14,-5},{18,10.5,-2.6},
    {23,7,-.4},{27,4.4,3.68},{59,3,2.34},{63,5.6,1.3,5.35},
    {68,5.6,-4.55,-1.03},{71.44,2.2,-4.55,-2.85}
}
local cells={}
local function plane(x,y,z,d,internal)
    local length=math.sqrt(x*x+y*y+z*z)
    return {x=x/length,y=y/length,z=z/length,d=d/length,internal=internal}
end
for i=2,#sections do
    local a,b=sections[i-1],sections[i]
    local cell={plane(0,0,-1,-a[1],i>2),plane(0,0,1,b[1],i<#sections)}
    local function side(x,y,da,db)
        local slope=(db-da)/(b[1]-a[1])
        cell[#cell+1]=plane(x,y,-slope,da-slope*a[1])
    end
    side(0,1,a[4] or face,b[4] or face)
    side(0,-1,-a[3],-b[3])
    for _,sign in ipairs({-1,1}) do
        side(sign,0,a[2],b[2])
        side(sign,-1,.60*a[2]-a[3],.60*b[2]-b[3])
    end
    cells[#cells+1]=cell
end

-- Proximity to the mesh hull for picking a loose lute by its neck or bowl.
function M.grasp_gap(p)
    local best=math.huge
    for _,cell in ipairs(cells) do
        local gap=0
        for _,plane in ipairs(cell) do
            gap=math.max(gap,p.x*plane.x+p.y*plane.y+p.z*plane.z-plane.d)
        end
        best=math.min(best,gap)
    end
    return best
end

-- Clip a swept palm against the sections. Their shared ends are never contact
-- surfaces. Return a point on the wood for the ordinary hand sliding solver.
function M.contact(a,b)
    if math.min(a.x,b.x)>20 or math.max(a.x,b.x)<-20 then return end
    if math.min(a.y,b.y)>10 or math.max(a.y,b.y)<-10 or math.min(a.z,b.z)>75 or math.max(a.z,b.z)<-18 then return end
    local best,point,normal
    for _,cell in ipairs(cells) do
        local enter,leave,n=0,1,nil
        local nearest,near_n=-math.huge,nil
        for _,p in ipairs(cell) do
            local start=a.x*p.x+a.y*p.y+a.z*p.z-p.d
            local finish=b.x*p.x+b.y*p.y+b.z*p.z-p.d
            local pad=p.internal and 0 or 2
            if start>pad and finish>pad then leave=-1;break end
            if start>pad then
                local t=(start-pad)/(start-finish)
                if t>enter then enter=t;n=p end
            elseif finish>pad then leave=math.min(leave,(pad-start)/(finish-start)) end
            if not p.internal and finish>nearest then nearest=finish;near_n=p end
        end
        if enter<=leave and (not best or enter<best) then
            -- If already touching, permit withdrawal and tangential motion.
            if not n and leave==1 then n=near_n end
            if n and not n.internal then
                local x,y,z=a.x+(b.x-a.x)*enter,a.y+(b.y-a.y)*enter,a.z+(b.z-a.z)*enter
                local gap=x*n.x+y*n.y+z*n.z-n.d
                point={x=x-gap*n.x,y=y-gap*n.y,z=z-gap*n.z}
                normal=n;best=enter
            end
        end
    end
    return point,normal,best
end

-- A pick can cross the strings between frames. Test the intersection at the
-- string bed, not either sampled endpoint. Hysteresis rejects fingertip jitter.
function M.strum(s,p,travel,dt)
    s.cool=math.max(0,(s.cool or 0)-(dt or 0))
    local prev=s.tip
    s.tip=p
    if not prev or not p or not dt or dt<=0 or dt>.12 then s.armed=nil;return false end
    local dx=p.x-prev.x
    if math.abs(dx)>30 then s.armed=nil;return false end
    if prev.x<=-2 then s.armed=1 elseif prev.x>=2 then s.armed=-1 end
    if not s.armed or dx*s.armed<=0 or prev.x*p.x>0 or dx==0 then return false end
    local t=-prev.x/dx
    local y,z=prev.y+t*(p.y-prev.y),prev.z+t*(p.z-prev.z)
    if s.cool>0 or math.abs(y-7)>5.5 or z< -3 or z>20 or math.abs(dx)/dt<12 or travel/dt<10 then return false end
    s.armed=nil;s.cool=.12
    return true
end

return M
