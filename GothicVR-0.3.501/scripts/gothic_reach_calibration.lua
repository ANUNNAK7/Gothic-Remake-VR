-- Menu-only T pose. UEVR gives tracking-space metres with Y up in both runtimes.
-- No world scale, avatar animation, controller bindings or saved settings here.
local M={}
local Meter={};Meter.__index=Meter
local sqrt,abs=math.sqrt,math.abs

local function reset(self)
    self.count,self.elapsed,self.sum_l,self.sum_r=0,0,0,0
end

function Meter:start()
    self.left,self.right=nil,nil
    reset(self)
end

function M.new(vr)
    local meter=setmetatable({vr=vr},Meter)
    meter:start()
    return meter
end

local function valid_index(i)
    return type(i)=='number' and i>=0 and i<4294967295 and i%1==0
end

local function read(get,index,p,q,controller)
    -- Some inactive actions leave output untouched or report the origin.
    p.x,p.y,p.z=0/0,0/0,0/0
    q.x,q.y,q.z,q.w=0,0,0,0
    if get(index,p,q)==false then return end
    local n=q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w
    local d=p.x*p.x+p.y*p.y+p.z*p.z
    if not (n>.98 and n<1.02 and d<1e8) then return end
    if controller and d==0 and q.x==0 and q.y==0 and q.z==0 then return end
    return n
end

local function sample(self)
    local vr=self.vr
    if (vr.is_runtime_ready and not vr.is_runtime_ready()) or
       (vr.is_hmd_active and not vr.is_hmd_active()) or
       (vr.is_using_controllers and not vr.is_using_controllers()) then return end
    local hi,li,ri=vr.get_hmd_index(),vr.get_left_controller_index(),vr.get_right_controller_index()
    if not (valid_index(hi) and valid_index(li) and valid_index(ri)) or hi==li or hi==ri or li==ri then return end
    if not self.head then
        self.head,self.l,self.r=UEVR_Vector3f.new(),UEVR_Vector3f.new(),UEVR_Vector3f.new()
        self.q,self.grip=UEVR_Quaternionf.new(),UEVR_Quaternionf.new()
    end
    local h,l,r,q=self.head,self.l,self.r,self.q
    local norm=read(vr.get_pose,hi,h,q,false)
    if not norm or not read(vr.get_pose,li,l,self.grip,true) or not read(vr.get_pose,ri,r,self.grip,true) then return end
    if hi~=self.hi or li~=self.li or ri~=self.ri then
        self.hi,self.li,self.ri=hi,li,ri
        reset(self)
    end
    return norm
end

-- A single span cannot identify shoulder width and arm lengths independently.
-- Estimate shoulder spacing from grip span. Use the same eye-to-shoulder offsets
-- as Core.swimmer_placement and the 4 cm palm centre of align_clone_wrist.
local function lengths(self,norm)
    local h,l,r,q=self.head,self.l,self.r,self.q
    local dx,dz=(r.x-l.x)*100,(r.z-l.z)*100
    local span=sqrt(dx*dx+dz*dz)
    if span<130 or span>220 or abs(r.y-l.y)>.16 then return end
    local ux,uz=dx/span,dz/span
    local rx,rz=1-2*(q.y*q.y+q.z*q.z)/norm,2*(q.x*q.z-q.y*q.w)/norm
    local mag=sqrt(rx*rx+rz*rz)
    if 1-2*(q.x*q.x+q.z*q.z)/norm<.88 or ux*rx+uz*rz<.94*mag then return end
    local width=math.max(32,math.min(42,.23*span))
    local down=width*.53
    local back=down*.32/mag
    -- The controller line determines torso yaw. The HMD locates its centre,
    -- so a small turn of the head does not shorten both arms.
    local lx,ly,lz=(l.x-h.x)*100+rz*back,(l.y-h.y)*100+down,(l.z-h.z)*100-rx*back
    local ry=(r.y-h.y)*100+down
    local depth=lz*ux-lx*uz
    if abs(depth)>18 or abs(ly)>14 or abs(ry)>14 then return end
    local offset=-(lx*ux+lz*uz)
    local a,b=offset-width*.5,span-offset-width*.5
    if abs(a-b)>11 then return end
    local left=sqrt(a*a+depth*depth+ly*ly)-4
    local right=sqrt(b*b+depth*depth+ry*ry)-4
    if left<45 or right<45 or left>85 or right>85 then return end
    return left,right
end

local function settled(p,h)
    local x,y,z=p.x-h.x,p.y-h.y,p.z-h.z
    return x*x+y*y+z*z<=.04*.04
end

local function remember(dst,p)
    dst.x,dst.y,dst.z=p.x,p.y,p.z
end

function Meter:tick(dt)
    if self.left then return 'ready',self.left,self.right end
    local ok,norm=pcall(sample,self)
    if not ok or not norm then reset(self);return 'tracking' end
    local left,right=lengths(self,norm)
    if not left or not (type(dt)=='number' and dt>0 and dt<=.2) then reset(self);return 'wait' end
    if self.count==0 or not settled(self.l,self.l0) or not settled(self.r,self.r0) or
        not settled(self.head,self.h0) or abs(left-self.start_l)>2 or abs(right-self.start_r)>2 then
        reset(self)
        if not self.l0 then self.l0,self.r0,self.h0={},{},{} end
        remember(self.l0,self.l);remember(self.r0,self.r);remember(self.h0,self.head)
        self.start_l,self.start_r=left,right
    else
        self.elapsed=self.elapsed+dt
    end
    self.count=self.count+1
    self.sum_l,self.sum_r=self.sum_l+left,self.sum_r+right
    if self.elapsed<.9 or self.count<12 then return 'hold' end
    self.left=math.floor(self.sum_l/self.count*10+.5)/10
    self.right=math.floor(self.sum_r/self.count*10+.5)/10
    return 'ready',self.left,self.right
end

return M
