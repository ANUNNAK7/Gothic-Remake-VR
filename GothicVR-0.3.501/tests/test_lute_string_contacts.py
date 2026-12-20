"""Player-lute geometry and the normal stroke/release clock at multiple VR rates."""
from pathlib import Path
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
lua=LuaRuntime()
lua.globals().shape=lua.execute((root/"scripts/gothic_lute.lua").read_text(encoding="utf8"))
lua.globals().Core=lua.execute((root/"scripts/gothic_vr.lua").read_text(encoding="utf8"))
lua.execute("""
local digits={
    index={9.883,-.030,3.063,2.758,2.735},middle={10.160,-.205,.367,3.495,3.148},
    ring={9.597,-.318,-2.123,3.314,2.787},pinky={8.241,.039,-3.930,2.829,1.707}}
assert(#shape.chords==46)
for digit,j in pairs(digits) do
    local lo,hi=100,-100
    for frame,pose in ipairs(shape.chords) do
        local next_pose=shape.chords[frame%#shape.chords+1]
        for sub=0,4 do
            local t=sub/5
            local p=Core.rotate_by_quat(shape.wrist_in_mesh,{x=j[1],y=j[2],z=j[3]})
            for seg=1,3 do
                local a,b=pose[digit][seg],next_pose[digit][seg]
                local sign=(a[1]*b[1]+a[2]*b[2]+a[3]*b[3]+a[4]*b[4])<0 and -1 or 1
                local q={}
                for i=1,4 do q[i]=a[i]*(1-t)+sign*b[i]*t end
                local n=math.sqrt(q[1]^2+q[2]^2+q[3]^2+q[4]^2)
                local rot=Core.quat_mul(shape.wrist_in_mesh,{x=q[1]/n,y=q[2]/n,z=q[3]/n,w=q[4]/n})
                local v=Core.rotate_by_quat(rot,{x=j[seg+3] or 2.25,y=0,z=0})
                for sample=0,12 do
                    local u=sample/12
                    local x,y,z=p.x+shape.grip.x+u*v.x,p.y+shape.grip.y+u*v.y,p.z+shape.grip.z+u*v.z
                    local half_width=4.4+(3.02-4.4)*(z-25.88)/(60.84-25.88)
                    local gap=math.max(math.abs(x)-half_width,y-6.539,3.68+.54*math.abs(x)/half_width-y)
                    assert(gap>-.16,digit..' passes through neck at '..z..', gap '..gap)
                end
                p.x,p.y,p.z=p.x+v.x,p.y+v.y,p.z+v.z
            end
            local gap=p.y+shape.grip.y-6.539
            lo,hi=math.min(lo,gap),math.max(hi,gap)
            assert(gap>.20 and gap<1.85,digit..' gap '..gap)
            assert(math.abs(p.x+shape.grip.x)<2.6 and p.z+shape.grip.z>41 and p.z+shape.grip.z<54)
        end
    end
    assert(lo<.45 and hi>1.45,digit..' must press and release')
end
for _,hz in ipairs({30,60,72,90,120}) do
    local h={};shape.advance_chord(h,false,1/hz);assert(h.chord==1 and not h.previous)
    for f=1,hz*2 do shape.advance_chord(h,f==1,1/hz) end
    assert(math.abs(h.fretting_frame-45.6)<.00001 and h.fretting_time==0)
    local frozen=h.fretting_frame
    shape.advance_chord(h,false,1/hz);assert(h.fretting_frame==frozen)
    shape.advance_chord(h,true,1/hz);assert(h.fretting_frame>frozen)
end
assert(shape.palm_seat({x=0,y=0,z=0},{x=0,y=0,z=0})==nil)
""")
print("PASS: all four fretting fingertips press and clear the measured neck through 230 interpolated phases; five update rates")
