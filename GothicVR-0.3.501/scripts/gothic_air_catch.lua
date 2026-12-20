-- Track only actors released by these hands. Positions are in UE centimetres.
local Air = {}
function Air.new(io)
    local list, hands, world = {}, {}, nil
    local api = {}
    function api.reset()
        list, hands, world = {}, {}, nil
    end
    function api.remove(actor)
        for i=#list,1,-1 do
            if list[i].actor==actor then table.remove(list,i) end
        end
    end
    function api.release(actor)
        local owner=io.world(actor)
        if not owner then return end
        if world~=owner then api.reset(); world=owner end
        api.remove(actor)
        if #list>=8 then table.remove(list,1) end
        local point=io.position(actor)
        if point then list[#list+1]={actor=actor,now=point,age=0} end
    end
    function api.tick(owner,dt)
        if #list==0 then return end
        if owner~=world or dt<=0 or dt>.12 then api.reset();return end
        for i=#list,1,-1 do
            local f=list[i]
            f.age=f.age+dt
            local point=f.age<2.4 and io.world(f.actor)==world and io.position(f.actor)
            if point then
                local x,y,z=point.x-f.now.x,point.y-f.now.y,point.z-f.now.z
                f.still=x*x+y*y+z*z<(2*dt)^2 and (f.still or 0)+dt or 0
                if f.still<.12 then f.before,f.now=f.now,point
                else table.remove(list,i) end
            else table.remove(list,i) end
        end
        if #list==0 then api.reset() end
    end
    function api.active() return #list>0 end
    function api.receiving(actor,side,down,first)
        if not down or #list==0 then return false end
        local hand=hands[side]
        if not first and not (hand and hand.time>0) then return false end
        for _,f in ipairs(list) do if f.actor==actor then return true end end
        return false
    end
    function api.cancel(side) hands[side]=nil end
    function api.hand(side,hand,pressed,down,dt,tick)
        local h=hands[side] or {}
        local continuous=h.tick and tick==h.tick+1
        local prior=continuous and h.point or hand
        h.tick,h.point=tick,hand
        h.time=pressed and .105 or (continuous and math.max(0,(h.time or 0)-dt) or 0)
        hands[side]=h
        if not down then h.time=0 end
        if h.time==0 then return end
        local best,where,score
        for _,f in ipairs(list) do
            -- Intersect the two trajectories at the same time within one physics
            -- frame. Revalidate against the real collision shape at that offset.
            local p=f.before or f.now
            local ax,ay,az=prior.x-p.x,prior.y-p.y,prior.z-p.z
            local dx,dy,dz=hand.x-f.now.x-ax,hand.y-f.now.y-ay,hand.z-f.now.z-az
            local d2=dx*dx+dy*dy+dz*dz
            local u=d2>.0001 and math.max(0,math.min(1,-(ax*dx+ay*dy+az*dz)/d2)) or 1
            local x,y,z=ax+u*dx,ay+u*dy,az+u*dz
            if x*x+y*y+z*z<55*55 and io.eligible(f.actor) then
                local probe={x=f.now.x+x,y=f.now.y+y,z=f.now.z+z}
                local gap,contact=io.surface(f.actor,probe)
                if gap and gap<=5 and contact then
                    local a,b,c=contact.x-hand.x,contact.y-hand.y,contact.z-hand.z
                    local now_gap=a*a+b*b+c*c
                    -- Limit the retrospective catch to an arm-local area and
                    -- never reach through level geometry on a late frame.
                    if now_gap<=24*24 and (not score or gap+.01*math.sqrt(now_gap)<score)
                        and io.clear(f.actor,hand,contact) then
                        best,where,score=f.actor,contact,gap+.01*math.sqrt(now_gap)
                    end
                end
            end
        end
        return best,where,score
    end
    return api
end
return Air
