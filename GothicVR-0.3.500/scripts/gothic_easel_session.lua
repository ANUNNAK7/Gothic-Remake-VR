local Painter=require('gothic_easel_paint')
local M={}

local function text(s)
    if type(s)~='string' then return end
    local end_at=#s
    while end_at>0 and s:byte(end_at)==0 do end_at=end_at-1 end
    return end_at==#s and s or s:sub(1,end_at)
end

local function within(pawn,anchor,cm)
    local a,b=pawn:K2_GetActorLocation(),anchor:K2_GetComponentLocation()
    return (a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2<cm^2
end

function M.new(live,report)
    local self={parked={}}
    local function store(pawn,runtime)
        if self.pawn==pawn and live(self.store) then return self.store end
        if live(runtime) then
            self.store=runtime:GetVRPaintingStore()
            self.pawn=pawn
            return self.store
        end
    end
    local function flush(s)
        if not s.key then return true end
        local data=s.art:delta()
        if #data==0 then return true end
        if not s.store:AppendPaint(s.epoch,s.key,s.offset,data) then return false end
        if not s.marked and report then report(s.key,'stroke_saved') end
        s.marked=true
        s.offset=s.offset+#data
        return s.art:ack(data)
    end
    function self:finish(park)
        local s=self.active
        if not s then return end
        self.active=nil;self.leave=nil
        if live(s.image) then s.image:RemoveFromParent() end
        if live(s.store) and s.store:GetPaintingGeneration()==s.epoch and flush(s) and
            park and live(s.actor) and s.art:park() then
            self.parked[s.key]=s
        else s.art:close() end
    end
    function self:clear(abandon)
        if not abandon then
            self:finish(false)
            for _,s in pairs(self.parked) do s.art:close() end
        end
        self.active=nil;self.parked={};self.leave=nil;self.released=nil;self.suppress=nil
        self.store=nil;self.pawn=nil;self.capture_rt=nil
    end
    local function draft(pawn,runtime,actor,key,left,right,stationary,anchor)
        if not live(actor) or not key or key=='' then return nil,'no_target' end
        local st=store(pawn,runtime)
        if not live(st) or st:GetPaintingGeneration()<0 then return nil,'save_unavailable' end
        local data=''
        if st:HasCanvas(key) then
            data=text(st:ReadCanvas(key))
            if not data then return nil,'unreadable_canvas' end
        elseif stationary and runtime:VRCanvasHasSketch(actor) then return end
        anchor=anchor or runtime:GetVRCanvasAnchor(actor)
        if not live(anchor) then return nil,'no_canvas_anchor' end
        local art=Painter.new(runtime,live)
        if art:open(pawn,anchor,left,right,data,stationary and 'stationary' or false) then
            return {art=art,pawn=pawn,actor=actor,anchor=anchor,store=st,epoch=st:GetPaintingGeneration(),key=key,offset=#data}
        end
        return nil,'art_unavailable'
    end
    function self:focus(pawn,runtime,actor,key)
        if self.active or not key or self.parked[key] then return end
        self.parked[key]=draft(pawn,runtime,actor,key,nil,nil,true)
    end
    function self:nearby(pawn,runtime,dt)
        self.near_in=(self.near_in or 0)-dt
        if self.near_in>0 or self.active then return end
        self.near_in=1
        local st=store(pawn,runtime)
        if not live(st) or not st:HasPaintedCanvas() then return end
        for _,anchor in ipairs(runtime:GetVRNearbyCanvasAnchors(pawn) or {}) do
            if live(anchor) then
                local key=text(runtime:GetVRAnchorKey(anchor))
                if key and key~='' and not self.parked[key] and st:HasCanvas(key) then
                    local s=draft(pawn,runtime,anchor:GetOwner(),key,nil,nil,true,anchor)
                    if s then self.parked[key]=s end
                end
            end
        end
    end
    function self:paint(pawn,runtime,actor,left,right)
        if self.active then return false end
        local key=text(runtime:GetVRCanvasKey(actor))
        if not live(left) or not live(right) then
            if report then report(key,not live(left) and 'no_left_anchor' or 'no_right_anchor') end
            return false
        end
        local s,reason=draft(pawn,runtime,actor,key,left,right,false)
        if not s then
            if report then report(key,reason) end
            return false
        end
        local old=self.parked[key]
        if old then old.art:close();self.parked[key]=nil end
        self.active=s;self.released=false
        if report then report(key,'tools_ready') end
        return true
    end
    -- Image is a child of the inventory's canvas and uses its normal stereo
    -- composition. Preserve the underlying selection while inspecting a sheet.
    function self:view(pawn,page,row,id,anchor,runtime)
        if self.active then return false end
        local st=store(pawn,runtime)
        if not live(st) or st:GetPaintingGeneration()<0 then return false end
        local data=text(st:ReadParchment(pawn,id))
        if not data or data=='' then return false end
        local art=Painter.new(runtime,live)
        if not art:open(pawn,anchor,nil,nil,data,'inventory') then return false end
        local image=st:ShowParchment(page,art:texture())
        if not live(image) then art:close();return false end
        self.active={art=art,pawn=pawn,page=page,image=image,store=st,epoch=st:GetPaintingGeneration()}
        self.released=false
        return true
    end
    function self:input(g)
        if not self.active and not self.suppress and not self.capture_rt then return false end
        local buttons=g.wButtons or 0
        local done=buttons & (4096|8192|16384)
        if self.suppress then
            if done==0 then self.suppress=nil else g.wButtons=buttons & ~(4096|8192|16384) end
        end
        local s=self.active
        if self.capture_rt then
            if (g.bRightTrigger or 0)<45 then self.capture_rt=nil
            elseif not s then g.bRightTrigger=0 end
        end
        if not s then return false end
        if done==0 then self.released=true
        elseif self.released then self.leave=true;self.suppress=true end
        -- Both controller backends supply XInput here. Wait for neutral after
        -- opening, and leave all UObject work to the game tick.
        if s.key then
            local rt=g.bRightTrigger or 0
            if rt<45 then s.armed=true
            elseif rt>90 then
                if s.armed then s.clicks=(s.clicks or 0)+1 end
                s.armed=false;self.capture_rt=true
            end
        end
        g.wButtons=0;g.bLeftTrigger=0;g.bRightTrigger=0
        g.sThumbLX=0;g.sThumbLY=0;g.sThumbRX=0;g.sThumbRY=0
        return true
    end
    function self:tick(dt,pawn,world_input)
        local s=self.active
        if s then
            local valid=s.pawn==pawn and live(s.store) and s.store:GetPaintingGeneration()==s.epoch
            local can=valid and (s.page and live(s.page) and s.page:IsVisible() or not s.page and
                world_input and live(s.actor) and live(s.anchor) and not s.actor.bHidden and
                s.anchor.bVisible~=false and
                within(pawn,s.anchor,320))
            if not can or self.leave then
                if report and s.key then report(s.key,self.leave and 'finished' or 'context_lost') end
                self:finish(valid and s.key~=nil)
            elseif not s.art:tick(dt,s.clicks) or not flush(s) then
                if report and s.key then report(s.key,'stroke_failed') end
                self:finish(false)
            else s.clicks=nil
            end
        end
        if not next(self.parked) then return end
        self.check_in=(self.check_in or 0)-dt
        if self.check_in>0 then return end
        self.check_in=.2
        for key,v in pairs(self.parked) do
            if not live(v.actor) or not live(v.anchor) or v.anchor.bVisible==false or v.actor.bHidden or v.pawn~=pawn or
                not within(pawn,v.anchor,1000) or
                not live(v.store) or v.epoch~=v.store:GetPaintingGeneration() or not v.art:ready() and not v.art:tick(dt) then
                v.art:close();self.parked[key]=nil
            elseif not v.art:ready() then self.check_in=0 end
        end
    end
    return self
end
return M
