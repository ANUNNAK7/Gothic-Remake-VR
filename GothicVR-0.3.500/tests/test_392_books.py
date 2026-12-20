"""Drive the real palm and five-pad book handlers without Unreal collision bodies."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / 'scripts/gothic_vr.lua').read_text('utf8')
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.execute("""
local function v(x,y,z) return {X=x,Y=y,Z=z} end
engine_vec=v
function diagnostic_vec(p) return {x=p.X,y=p.Y,z=p.Z} end
function live(obj) return type(obj)=='table' end
cfg={enabled=true};state={crossbow_input={},ticks=1};wheel={};dialogue_input={}
pickup={l={},r={}}
function pickup.near_bodies() return {} end
function pickup.body_hit() end
function pickup.recall_body_surface() end
function pickup.push_near() end
function pickup.body_input() error('book must not become an NPC') end
local km={InverseTransformLocation=function(_,_,p)return p end}
uevr={api={find_uobject=function()return {get_class_default_object=function()return km end} end}}
StructObject={new=function()return {}end}
function pickup.world_sweep(_,_,a,b,r,_,h) return false,h end
hand={RelativeLocation=v(0,0,0)}
function hand:GetSocketLocation(b)
    local off=b:match('2$') and curl*.5 or b:match('3$') and curl or 0
    return v(x+(b=='pinky' and 2 or b=='index' and -2 or 0),0,z+self.RelativeLocation.Z-off)
end
function hand:K2_SetRelativeLocation(p)self.RelativeLocation=p end
local anchor={K2_GetComponentToWorld=function()return {}end}
rig={anchors={[hand]=anchor},actors={}}
pawn={K2_GetActorLocation=function()return v(0,0,0)end}
driver={wrist='wrist',palm_index='index',palm_pinky='pinky',fingers={}}
for _,name in ipairs({'index','middle','ring','pinky','thumb'}) do
    driver.fingers[#driver.fingers+1]={finger=name,segment=3,bone=name..3,parent=name..2,surface_root=name}
end
calls=0
pose={Translation=v(0,0,0),Rotation={X=0,Y=0,Z=0,W=1}}
map={book_closed=true,book_base=-.68,book_width=7,book_top=2,printed=true,
    paper={K2_GetComponentToWorld=function() calls=calls+1;return pose end}}
""")
for start, stop in [('contact_hand','end_pouch'), ('finger_contacts','grip_surface')]:
    vm.execute(src[src.index('function pickup.' + start + '('):src.index('function pickup.' + stop + '(')])
vm.execute("""
local function step()
    state.ticks=state.ticks+1
    pickup.contact_hand(pawn,'r',driver,hand,1/90)
    pickup.finger_contacts(pawn,driver,hand,1/90,'r')
end
x,z,curl=0,20,0
step();step();assert(calls==0)
pickup.l.colony_map=map
step();z=-12;step()
assert(calls==2 and hand:GetSocketLocation('wrist').Z>=6.19 and not pickup.r.npc_touch)
z=11;curl=6;step()
for _,d in ipairs(driver.fingers)do assert(math.abs(driver.surface_bend[d.finger])>0) end
assert(calls==3 and not pickup.r.npc_touch)
map.page_claim=true;step();map.page_claim=false;map.pen_on=true;step()
assert(calls==3)
map.pen_on=false;map.book_closed=false
local frame=Core.book_frame(map,pose)
local function point(x,y,z)return {x=x,y=y,z=z} end
for i=0,20 do
    local x=-27+i*2.67
    local hit,t=Core.book_hit(frame,point(x,0,10),point(x,0,-12),1,1)
    local expected=2*(.8+.52*math.sin(math.abs(i-10)*math.pi/10))
    assert(hit and math.abs(hit.point.z-expected)<1e-6 and hit.normal.z==1)
    assert(not Core.book_hit(frame,point(x,0,10),point(x,0,-12),1,t-.01))
end
local back=Core.book_hit(frame,point(0,0,-20),point(0,0,20),1,1)
assert(back.normal.z==-1 and math.abs(back.point.z+1.36)<1e-6)
local edge=Core.book_hit(frame,point(-40,0,0),point(10,0,0),1,1)
assert(edge.normal.x==-1)
assert(not Core.book_hit(frame,point(40,0,10),point(40,0,-10),1,1))
local before={x=0,y=0,z=0,yaw=0};local after={x=500,y=-200,z=90,yaw=90}
local rebased=Core.book_frame(map,pose,before,after)
local side=Core.book_hit(rebased,point(500,-240,90),point(500,-200,90),1,1)
assert(side.normal.y<-.999)
local p=point(12,5,0)
local q=Core.book_motion(frame,rebased,p)
assert(math.abs(q.x-495)+math.abs(q.y+188)+math.abs(q.z-90)<1e-6)
local moving=Core.book_frame(map,{Rotation=pose.Rotation,Translation=engine_vec(0,0,20)})
local still=point(0,0,10)
local carried=Core.book_hit(moving,Core.book_motion(frame,moving,still),still,2,1)
assert(carried and carried.normal.z==1)
pickup.l.colony_map=nil;step();assert(calls==3)
""")
vm.execute(src[src.index('function pickup.fit_colony_map('):src.index('function pickup.open_colony_map(')])
vm.execute("""
Core.colony_map_fingers={};stable_body={}
function curl_fingers()end
function bone_named(_,name)return name end
local v=engine_vec
local joints={w=v(0,0,0),i=v(8,3,0),p=v(8,-3,0)}
local bridge={}
function bridge:FitVRPinch(_,n)
    assert(n.Z>.98 and n.X>.17)
    for _,which in ipairs({'index','thumb'})do
        local k=which=='thumb' and .88 or -.88
        joints[which..'_03_l']=v(10+k*n.X,3,1+k*n.Z)
        joints[which..'_02_l']=v(9+k*n.X,3,1+k*n.Z)
    end
    return true
end
joints.thumb_03_l=v(8,1,1);joints.index_03_l=v(10,1,0)
local obj={GetSocketLocation=function(_,b)return b:match('_0[23]_') and v(999,999,999) or joints[b] end,
    GetBoneIndex=function()return 1 end,
    GetBoneTransformByName=function(_,b,space)assert(space==0);return {Translation=joints[b]} end}
local driver={wrist='w',palm_index='i',palm_pinky='p',support_palm_bridge=bridge}
local km={}
function km:MakeRotFromXY(i,j)return {i,j,v(i.Y*j.Z-i.Z*j.Y,i.Z*j.X-i.X*j.Z,i.X*j.Y-i.Y*j.X)} end
function km:MakeTransform(pos,r,s)return {pos=pos,r=r,s=s} end
function km:TransformLocation(t,q)
    local p={}
    for _,k in ipairs({'X','Y','Z'}) do
        p[k]=t.pos[k]+t.r[1][k]*q.X*t.s.X+t.r[2][k]*q.Y*t.s.Y+t.r[3][k]*q.Z*t.s.Z
    end
    return p
end
uevr.api.find_uobject=function()return {get_class_default_object=function()return km end}end
pawn.K2_GetActorRotation=function()return {Yaw=0} end
for _,shape in ipairs({false,v(23.4/26.7,32.76/18,2),v(1.25,1.25,2),v(2,2,2)})do
    local paper={}
    function paper:K2_AttachToComponent(parent,bone) assert(parent==obj and bone=='w');self.held=true;return true end
    function paper:K2_SetWorldTransform(pose) self.pose=pose end
    pickup.fit_colony_map(paper,obj,driver,pawn,shape and {HeldSheetScale=function()return shape end})
    local point=km:TransformLocation(paper.pose,v(-12.5,7.59,shape and .8 or .720613))
    assert(paper.held and driver.paper_pinched and math.abs(point.X-10.85)+math.abs(point.Y-3)+math.abs(point.Z-1)<1e-6)
end
""")
print('PASS: wrist pinch on chart, portrait and legacy sheets, cover, 20 strips, palm, five pads and pen/turn priority')

