-- Input is the bristle tip in surface coordinates. U,V are normalized; depth is cm.
local Art={}
local stride=18
local replay_bytes=stride*256
Art.colors={0x201918,0xfff8e8,0xffce18,0xfa741a,0xe72636,
    0xad349f,0x294dd8,0x00adab,0x35872d,0x824429,
    0xd9a352,0x713346,0xf6b99e,0xef91ae,0x9180c7,0x75b9e8,0x123e56,0x8caa45}
-- Keep stable pigment IDs for mixtures and storage. Arrange the physical wells
-- into warm pigments, cool pigments, then lights, earths and darks.
local pigment_at={3,11,4,5,12,6, 15,7,16,8,9,18, 2,13,14,10,17,1}
local pigment_position={}
for position,id in ipairs(pigment_at) do pigment_position[id]=position-1 end
function Art.swatch(i)
    local position=pigment_position[i]
    return .075+(position%6)*.17,.06+(position//6)*.20
end
function Art.region(u,v)
    for i=1,#Art.colors do
        local x,y=Art.swatch(i)
        if ((u-x)*20/1.4)^2+((v-y)*19/1.275)^2<=1 then return i end
    end
    if ((u-.5)*20/4.25)^2+((v-(.5+5.3/19))*19/2.1)^2<=1 then return 0 end
    if ((u-.85)*20)^2+((v-(.5+5.3/19))*19)^2<=1.45^2 then return -1 end
    if ((u-.15)*20)^2+((v-(.5+5.3/19))*19)^2<=1.45^2 then return -2 end
    for slot=1,5 do
        if ((u-(.12+(slot-1)*.19))*20)^2+((v-1)*19)^2<=1.2^2 then return 18+slot end
    end
end
-- Single-constant Kubelka–Munk for three broad reflectance bands.
-- The palette stores sRGB, so convert at its boundary, not between additions.
local absorption,reflectance={},{}
for value=0,255 do
    local s=value/255
    local r=math.max(.0004,s<=.04045 and s/12.92 or ((s+.055)/1.055)^2.4)
    reflectance[value]=r
    absorption[value]=(1-r)^2/(2*r)
end
local function reflect(ks)
    local r=1/(1+ks+math.sqrt(ks*(ks+2)))
    local srgb=r<=.0031308 and 12.92*r or 1.055*r^(1/2.4)-.055
    return math.max(0,math.min(255,math.floor(srgb*255+.5)))
end
local shifts={16,8,0}
-- Relative scattering is estimated from the display swatch. Light opaque
-- pigments (especially the cream white) lift a tint more strongly than a glaze.
local function scatter(rgb)
    local light=.2126*reflectance[(rgb>>16)&255]+.7152*reflectance[(rgb>>8)&255]+.0722*reflectance[rgb&255]
    return 1+18*light^3
end
local function blend(a,b,t)
    if a==b then return a end
    local sa,sb=(1-t)*scatter(a),t*scatter(b)
    t=sb/(sa+sb)
    local value=0
    for _,shift in ipairs(shifts) do
        local x=absorption[(a>>shift)&255]
        local y=absorption[(b>>shift)&255]
        value=value|(reflect(x+(y-x)*t)<<shift)
    end
    return value
end
function Art.mix(a,b) return blend(a,b,.5) end
local function add_pigment(pool,rgb)
    pool=pool or {0,0,0,count=0,scattering=0}
    pool.count=pool.count+1
    local amount=scatter(rgb)
    pool.scattering=pool.scattering+amount
    local result=0
    for i,shift in ipairs(shifts) do
        pool[i]=pool[i]+amount*absorption[(rgb>>shift)&255]
        result=result|(reflect(pool[i]/pool.scattering)<<shift)
    end
    return pool,pool.count==1 and rgb or result
end
-- All three brush formats occupy 18 ASCII characters. The loaded-oil record
-- stores two 20-bit positions in base 32 and uses the saved space for opacity.
local digits='0123456789ABCDEFGHIJKLMNOPQRSTUV'
-- Match HandDocument.PaintPrefix and EaselArt.PaintBatch. One drag step
-- changes render targets twice, samples once and composites 13 strips.
-- An erase prints both endpoints and never changes render targets.
local function replay_prefix(chunk)
    local lifts,draws=0,0
    for i=1,#chunk,stride do
        local mark=chunk:byte(i)
        if mark==121 or mark==122 then
            local a=tonumber(chunk:sub(i+8,i+11),32)
            local b=tonumber(chunk:sub(i+12,i+15),32)
            if not a or not b then return nil end
            local dx=(b>>10)-(a>>10)
            local dy=(b&1023)*767/1023-(a&1023)*767/1023
            local steps=math.min(32,1+math.floor(math.sqrt(dx*dx+dy*dy)/12))
            if mark==121 then
                lifts=lifts+steps
                draws=draws+14*steps
            else
                draws=draws+13*(steps+1)
            end
        else
            -- A bristled oil record adds one highlight over its base stamp.
            draws=draws+(((mark>=33 and mark<=47) or mark==58 or mark==119 or mark==120) and 2 or 1)
        end
        -- A single long drag must make progress without changing its sample positions.
        if lifts>12 or draws>768 then return chunk:sub(1,math.max(stride,i-1)) end
    end
    return chunk
end
local function valid(data)
    if type(data)~='string' or #data%stride~=0 then return false end
    for i=1,#data,stride do
        local mark=data:sub(i,i+17)
        local c=mark:byte()
        if (c>=103 and c<=122) or (c>=33 and c<=47) or c==58 then
            if mark:sub(2,8):find('[^%x]') or mark:sub(9,16):find('[^0-9A-V]') or
                mark:sub(17):find('[^%x]') then return false end
        elseif c>=71 and c<=86 then
            if mark:sub(2):find('[^%x]') then return false end
        elseif mark:find('[^%x]') then return false end
    end
    return true
end
local function position32(p)
    local bits=(math.floor(p.x*1023+.5)<<10) | math.floor(p.y*1023+.5)
    local function digit(shift)
        local i=((bits>>shift)&31)+1
        return digits:sub(i,i)
    end
    return digit(15)..digit(10)..digit(5)..digit(0)
end

local function near(p,continuing)
    return p and p.z<=(continuing and .65 or .4) and p.z>=-(continuing and .75 or .45)
end
local function point(v) return v and {x=v.X,y=v.Y,z=v.Z} end
local function within(p) return p and p.x>=0 and p.x<=1 and p.y>=0 and p.y<=1 end

-- The active sheet keeps only fresh pigment. Record the resulting RGB in the
-- save so re-opening a dry painting reproduces the mark exactly.
local function wet_mark(wet,a,b,width,color,stroke,now,tool)
    local dx,dy=(b.x-a.x)*48,(b.y-a.y)*36
    local travel=math.sqrt(dx*dx+dy*dy)
    local steps=math.max(1,math.ceil(travel/.35))
    local radius=(tool==1 and 29+2.6*width or tool==2 and 1.5+.22*width or 2.4+1.56*width)*48/2048
    local tint
    for i=0,steps do
        local u,v=(a.x+(b.x-a.x)*i/steps)*48,(a.y+(b.y-a.y)*i/steps)*36
        local key=math.floor(u*2)+100*math.floor(v*2)
        local old=wet.cells[key]
        if old and old.stroke~=stroke and now-old.when<45 and old.rgb~=color and
            (old.u-u)^2+(old.v-v)^2<=(old.radius+radius)^2 then
            tint=old.rgb;break
        end
    end
    if tint then wet.carry=tint;wet.load=.18+.1*width/15 end
    local paint=wet.carry and blend(color,wet.carry,wet.load) or color
    wet.load=wet.load*math.exp(-travel/1.8)
    if wet.load<.01 then wet.carry=nil end
    for i=0,steps do
        local u,v=(a.x+(b.x-a.x)*i/steps)*48,(a.y+(b.y-a.y)*i/steps)*36
        wet.cells[math.floor(u*2)+100*math.floor(v*2)]={u=u,v=v,radius=radius,rgb=paint,when=now,stroke=stroke}
    end
    return paint
end

-- Discard only the touched part of the brush pickup cache. The GPU drags
-- actual sheet pixels, including older work which is absent from this cache.
local function wipe_wet(wet,a,b,distance)
    local steps=math.max(1,math.ceil(distance/.45))
    local r=(17+b.width)*48/1024
    for i=0,steps do
        local u,v=(a.x+(b.x-a.x)*i/steps)*48,(a.y+(b.y-a.y)*i/steps)*36
        for y=math.max(0,math.floor((v-r)*2)),math.min(72,math.floor((v+r)*2)) do
            for x=math.max(0,math.floor((u-r)*2)),math.min(96,math.floor((u+r)*2)) do
                local k=y*100+x
                local cell=wet.cells[k]
                if cell and (cell.u-u)^2+(cell.v-v)^2<=r*r then wet.cells[k]=nil end
            end
        end
    end
end

function Art.new(runtime,live)
    local self={}
    local native,replay,index,view,brush,mixed,region,last,prev,pending
    local pool,from_mix
    local wet,elapsed,stroke,tool,erase,marked
    -- Centimetres of medium-pressure travel available from one dip.
    local capacity,remaining=300,0
    function self:load_paint()
        remaining=capacity
        if wet then wet.carry=nil;wet.load=0 end
    end
    function self:close()
        self.sponge_grip=nil
        if live(native) then native:CloseArt() end
        native=nil;pending={};last=nil;prev=nil;region=nil;wet=nil
    end
    function self:open(pawn,anchor,left,right,data,view_only)
        self:close()
        data=data or ''
        if type(data)~='string' or #data%stride~=0 or not valid(data:sub(1,replay_bytes)) then return false end
        if not live(pawn) or (view_only~='inventory' and not live(anchor)) or (not view_only and (not live(left) or not live(right))) then return false end
        native=runtime:OpenVRPainting(pawn,anchor,left,right,view_only==true,view_only=='stationary',view_only=='inventory')
        if not live(native) then return false end
        replay,index,view,brush,mixed=data,1,view_only,Art.colors[1],nil
        pool,from_mix=nil,false
        if not view then
            wet,elapsed,stroke={cells={},load=0},0,0
            tool,erase,marked=0,false,#data>0
            self:load_paint()
            for i,color in ipairs(Art.colors) do
                local u,v=Art.swatch(i)
                if not native:AddSwatch(u,v,color) then self:close();return false end
            end
            native:SetPigments(brush,0xdfc79e)
        end
        return true
    end
    function self:delta() return table.concat(pending or {}) end
    function self:texture() return live(native) and native.Sheet or nil end
    function self:ready() return live(native) and index>#replay end
    function self:park()
        if not live(native) or view or self:delta()~='' then return false end
        native:ParkArt();view='stationary';last=nil;prev=nil;region=nil;self.sponge_grip=nil
        return true
    end
    function self:ack(data)
        if type(data)~='string' or #data%stride~=0 or #data==0 then return false end
        local count=#data//stride
        if not pending or count>#pending then return false end
        for i=1,count do if pending[i]~=data:sub((i-1)*stride+1,i*stride) then return false end end
        local rest={}
        for i=count+1,#pending do rest[#rest+1]=pending[i] end
        pending=rest;return true
    end
    function self:tick(dt,clicks)
        if not live(native) then return false end
        if not view and clicks then
            tool=(tool+clicks)%4
            if not native:SelectArtTool(tool) then return false end
            self.sponge_grip=tool==3
            last,prev,region=nil,nil,nil
        end
        if index<=#replay then
            local chunk=replay_prefix(replay:sub(index,index+replay_bytes-1))
            if not chunk or (index>1 and not valid(chunk)) then return false end
            if not native:PaintBatch(chunk) then return false end
            index=index+#chunk
            if index<=#replay then return true end
            replay='';index=1
        end
        if view then return true end
        elapsed=elapsed+math.max(0,dt or 0)
        local pal=point(native:ArtContact(true))
        local area=tool~=3 and near(pal,region~=nil) and Art.region(pal.x,pal.y) or nil
        if area~=nil then
            if region~=area then
                if area>18 then
                    local saved=native:ReadSample(area-18)
                    if saved>=0 then brush,from_mix=saved,false;self:load_paint() end
                elseif area>0 then
                    brush,from_mix=Art.colors[area],false
                    self:load_paint()
                elseif area==0 then
                    if not from_mix or not mixed then pool,mixed=add_pigment(pool,brush) end
                    brush,from_mix=mixed,true
                    self:load_paint()
                elseif area==-2 then
                    if mixed and native:SaveSample(mixed) then pool,mixed=nil,nil;from_mix=false end
                else
                    pool,mixed=nil,nil
                    from_mix=false
                end
                native:SetPigments(brush,mixed or 0xdfc79e)
            end
            region=area;prev=nil;last=nil;return true
        end
        region=nil
        local p=point(native:ArtContact(false))
        if tool==3 and erase~=native.Erasing then
            erase=native.Erasing
            last,prev=nil,nil
        end
        local old=prev;prev=p
        local consecutive=dt and dt>0 and dt<=.12
        if not consecutive then old=nil;last=nil end
        if not p or p.z>(last and .30 or .20) or p.z< (last and -3.0 or -2.4) then
            -- A bristle can cross the sheet between two controller samples.
            if old and p and old.z>.20 and p.z< -2.4 and old.z-p.z<=12 then
                local t=old.z/(old.z-p.z)
                p={x=old.x+(p.x-old.x)*t,y=old.y+(p.y-old.y)*t,z=0}
                last=nil
            else last=nil;return true end
        end
        if not within(p) or (tool~=3 and remaining<=0) or (tool==3 and not marked) then last=nil;return true end
        p.width=math.floor(math.max(0,math.min(1,(.2-p.z)/1.7))*15+.5)
        local start=last or p
        local dx,dy=(p.x-start.x)*48,(p.y-start.y)*36
        local distance=math.sqrt(dx*dx+dy*dy)
        if last and distance<.055 and p.width<=last.width then return true end
        if distance>14 then start=p;last=nil;distance=0 end -- tracking jump starts a new mark
        if tool==3 then
            if not erase and distance<.14 then
                if not last then last=p end
                return true
            end
            local segment=(erase and 'z' or 'y')..string.format('%x000000',p.width)..
                position32(start)..position32(p)..'00'
            if not native:PaintBatch(segment) then last=nil;return false end
            wipe_wet(wet,start,p,distance)
            pending[#pending+1]=segment;last=p
            return true
        end
        if not last then stroke=stroke+1;wet.carry=nil;wet.load=0 end
        local pressure=(start.width+p.width)/30
        local dab=not last and 1.1 or math.max(0,p.width-start.width)*.055
        local travel_cost=distance*(.65+.85*pressure)
        local spent=math.min(remaining,dab+travel_cost)
        if travel_cost>0 and spent<dab+travel_cost then
            local t=math.max(0,(spent-dab)/travel_cost)
            p={x=start.x+(p.x-start.x)*t,y=start.y+(p.y-start.y)*t,
                width=math.floor(start.width+(p.width-start.width)*t+.5)}
        end
        local density=math.floor(255*(remaining-spent*.5)/capacity+.5)
        local paint=wet_mark(wet,start,p,p.width,brush,stroke,elapsed,tool)
        local marker=string.char(start.width==15 and 58 or 33+start.width)
        if tool~=0 then
            marker=tool==1 and 'w' or 'x'
            density=(start.width<<4)|math.floor(density/17+.5)
        end
        local segment=marker..string.format('%x%06x',p.width,paint)..
            position32(start)..position32(p)..string.format('%02x',density)
        if not native:PaintBatch(segment) then last=nil;return false end
        remaining=remaining-spent;marked=true
        pending[#pending+1]=segment;last=p
        return true
    end
    return self
end
return Art
