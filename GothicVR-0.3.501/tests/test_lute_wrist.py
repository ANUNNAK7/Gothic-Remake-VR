"""Exercise aligned left wrist and the four NPC chord shapes against the real asset dimensions."""
from pathlib import Path

from lupa import LuaRuntime

base = Path(__file__).resolve().parents[1] / 'scripts'
text = (base / 'gothic_vr.lua').read_text(encoding='utf-8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(text)
vm.globals().shape = vm.execute((base / 'gothic_lute.lua').read_text(encoding='utf-8'))
a = text.index('function Core.lute_wrist_visual(')
b = text.index('local function update_right_hand(', a)
vm.execute(text[a:b] + '\napply=copy_hand_pose')
vm.execute("""
local digits={'thumb','index','middle','ring','pinky'}
-- NHero left-hand rest translations and bone lengths, in centimetres.
local anatomy={
    thumb={2.617,.940,2.711,3.426,3.224}, index={9.883,-.030,3.063,2.758,2.735},
    middle={10.160,-.205,.367,3.495,3.148}, ring={9.597,-.318,-2.123,3.314,2.787},
    pinky={8.241,.039,-3.930,2.829,1.707}
}
for _,chord in ipairs(shape.chords) do
    for _,digit in ipairs(digits) do
        local tip,axis
        local a=anatomy[digit]
        local p=Core.rotate_by_quat(shape.wrist_in_mesh,{x=a[1],y=a[2],z=a[3]})
        local x,y,z=p.x+shape.grip.x,p.y+shape.grip.y,p.z+shape.grip.z
        for segment=1,3 do
            local v=chord[digit][segment]
            local q=Core.quat_mul(shape.wrist_in_mesh,{x=v[1],y=v[2],z=v[3],w=v[4]})
            axis=Core.rotate_by_quat(q,{x=1,y=0,z=0})
            local length=a[3+segment] or 2.25
            x,y,z=x+length*axis.x,y+length*axis.y,z+length*axis.z
        end
        if digit=='thumb' then
            assert(axis.z>.96 and y<3.5 and z>57,'thumb should follow back of pegbox')
        else
            assert(y>5.95 and y<12.5 and x<4.3 and x>-3.5,'fingertip must stay on string side '..digit..' '..y)
        end
    end
end

assert(shape.grasp_gap({x=0,y=5,z=55})==0 and shape.grasp_gap({x=10,y=5,z=55})>5)
assert(shape.grasp_gap({x=0,y=0,z=0})==0 and shape.grasp_gap({x=0,y=4,z=100})>20)
local neutral={X=0,Y=0,Z=0,W=1}
local function mesh()
    local o={reads=0,writes=0,fingers={}}
    function o:GetBoneRotationByName(b,s) assert(s==1);self.reads=self.reads+1;return neutral end
    function o:SetBoneRotationByName(b,q,s)
        assert(s==1)
        if b=='w' then self.w=q else self.writes=self.writes+1;self.fingers[b]=q end
    end
    function o:SetBoneScaleByName() end
    return o
end
bone_named=function(_,name) return name end
local km={Quat_Rotator=function(_,q) return {X=q.X,Y=q.Y,Z=q.Z,W=q.W} end}
local function driver() return {wrist='w',scale=1,curl_error='mock',curl_retry=9999} end
local dl,dr=driver(),driver()
local l,r=mesh(),mesh()
rig={hand_driver=dl,right_driver=dr};state={ticks=1};cfg={lock_grip=false}
local h={wrist_q=shape.wrist_in_mesh,wrist_rotation={},shape=shape,km=km,carrier={},chord=1}
state.lute_held=h
for frame=1,300 do
    shape.advance_chord(h,false,1/60)
    apply(l,dl,{});apply(r,dr,{})
end
assert(l.reads==16 and l.writes==15 and r.reads==0 and r.writes==0 and l.w==h.wrist_rotation)
local initial={}
for k,q in pairs(l.fingers) do initial[k]=q end
for frame=1,40 do
    shape.advance_chord(h,frame==2 or frame==14 or frame==26,1/60)
    apply(l,dl,{})
end
assert(h.chord==7 and h.previous==6 and l.writes<=15*16)
local motion=0
for k,q in pairs(l.fingers) do motion=math.max(motion,math.abs(initial[k].Z-q.Z)) end
assert(motion>.02)
state.lute_held=nil;apply(l,dl,{})
assert(l.w==neutral and not dl.lute_wrist)
for _,q in pairs(l.fingers) do assert(q==neutral) end
""")
print('PASS NPC left-hand fretting, peg-facing thumb, offline FK, timed chord transitions and release')
