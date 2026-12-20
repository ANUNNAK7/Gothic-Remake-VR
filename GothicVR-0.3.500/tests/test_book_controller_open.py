"""Run the shipping input sampler and full book update on a scaled, moving hand carrier."""
from pathlib import Path
from lupa import LuaRuntime
import os, re
base=Path(os.environ.get("BOOK_TEST_BUILD",Path(__file__).resolve().parents[1]))
src=(base/"scripts/gothic_vr.lua").read_text("utf8")
paper=(base/"scripts/gothic_paper_map.lua").read_text("utf8")
def extract(src,name):
    start=src.index("function "+name+"(")
    return src[start:src.index("\nend\n",start)+5]

early=extract(src,"pickup.step").split("    if h.loose_part then")[0]
early+="    error('a claimed press leaked to world pickup')\nend\n"
vm=LuaRuntime()
vm.execute("""
local Core,pickup,Paper={},{l={},r={}},{};
local cfg,state,rig,menu_pointer,dialogue_input,wheel={enabled=true},{},{},{},{},{}
local live=function(o)return o~=nil end
Core.at_station=function()return false end
local clock=0
local os={clock=function()return clock end}
local json={dump_file=function()end}
pickup.paper_error=tostring
local right_tip
local function bone_named(hand,bone)assert(bone=='index_02_r');return bone end
rig.right_driver={obj={GetSocketLocation=function()return right_tip end}}
local carrier={x=130019,y=-87990,z=-4600,yaw=.7}
local function world(x,y,z)
    local c,s=math.cos(carrier.yaw),math.sin(carrier.yaw)
    return {X=carrier.x+2*(c*x-s*y),Y=carrier.y+2*(s*x+c*y),Z=carrier.z+2*z}
end
local function inverse(_,_,p)
    local c,s=math.cos(carrier.yaw),math.sin(carrier.yaw)
    local x,y=p.X-carrier.x,p.Y-carrier.y
    return {X=(c*x+s*y)/2,Y=(-s*x+c*y)/2,Z=(p.Z-carrier.z)/2}
end
local d={Ready=true,Book=true,Closed=true,ClosedHalfWidth=7.2,ClosedTop=2,Pages=4,spread=0,count=0}
function d:CanVRPageTurn(dir)return self.Closed and dir>0 or not self.Closed and (dir<0 or self.spread==0) end
function d:Turn(dir)
    assert(self:CanVRPageTurn(dir));self.count=self.count+1
    if self.Closed then self.Closed=false elseif self.spread==0 and dir<0 then self.Closed=true else self.spread=self.spread+2*dir end
    return true
end
function d:SetVRPageDrag(v)self.preview=v end
function d:PaperUVAt()return {Z=.8}end
local map={page_input=true,book_raw_grip=false,printed=true,document=d,started=0,paper={K2_GetComponentToWorld=function()return carrier end},
    ink={math={InverseTransformLocation=inverse}}}
pickup.l.colony_map=map
pickup.clear_menu=function(h) h.colony_map=nil end
"""+extract(paper,"Paper.page_drag")+extract(src,"Core.map_pencil_input")+extract(src,"pickup.update_colony_map")+early+"""
pickup.paper_ink={page_drag=Paper.page_drag,save_pencil=function()end,
    update=function()map.new_spread=nil;return {stage='printed'} end}
local function tick(bits,x,z,dt)
    clock=clock+dt
    local g={wButtons=bits,bRightTrigger=0}
    Core.map_pencil_input(g,state,map,true)
    -- A navigation consumer has already cleared RB in the processed game packet.
    -- The book must retain the once-sampled physical state.
    state.grip_r=false;state.grip_l=math.floor(bits/256)%2==1
    right_tip=world(x,0,z)
    pickup.update_colony_map()
    if pickup.l.colony_map and map.page_claim then pickup.step(nil,'r',rig.right_driver,rig.right_driver.obj) end
end
tick(0,9,2,.01)
tick(512,9,2,.02);assert(not map.page_claim)
tick(512,5,2,.06);assert(map.page_claim)
tick(512,.5,2,.06);assert(d.count==1 and not d.Closed)
tick(512,-5,2,.04);assert(d.count==1)
tick(0,11,.8,.03);assert(not map.page_claim)
tick(512,11,.8,.03);tick(512,1,.8,.08);assert(d.count==2 and d.spread==2)
tick(0,-11,.8,.04);carrier.yaw=2
tick(512,-11,.8,.04);tick(512,-1,.8,.08);assert(d.count==3 and d.spread==0)
tick(0,-11,.8,.04);tick(512,-11,.8,.03);tick(512,-1,.8,.06);assert(d.Closed and d.count==4)
tick(0,12,2,.02);tick(512,12,2,.02);tick(512,5,2,.4);assert(not map.page_claim and d.count==4)
tick(0,5,2,.02)
d.Book=false;d.Closed=false;d.Pages=2;d.spread=0;d.count=0
tick(0,11,.8,.01);tick(512,11,.8,.01);tick(512,1,.8,.04)
assert(d.count==1 and not d.Closed)
tick(0,5,2,.02);tick(256,5,2,.02);assert(not pickup.l.colony_map)
local painting={document={Book=false,Pages=1}}
Core.map_pencil_input({wButtons=512,bRightTrigger=0},state,painting,true)
assert(painting.book_raw_grip==nil)
""")
print("PASS: actual RB sampler -> book update -> single open/forward/back/close; LB stows, expiry and doubled world scale")

# Values below are independent Build106 depth-buffer samples at scale=1,
# using the centre of the cover (the metal hardware extends lower at its edges).
native=(base/"native/GothicVRBridge/Script/GothicVRBookLeaf.as").read_text("utf8")
fits={}
for names,depth in re.findall(r'if\((Binding==n"[^\n]+?)\)return ([.\d]+);',native):
    for name in re.findall(r'n"([^"]+)"',names):
        assert name not in fits
        fits[name]=float(depth)
assert len(fits)==44
assert fits["SM_ItWr_Book_Arcanum"]==.65625
assert fits["SM_ItWr_Book_Astronomy"]==.078125
assert 'Pose.Location=Centre-Pose.TransformVector(Box.GetCenter())' in native
print("PASS: centre aligned once and stock lower-cover relief selected for 44 fitted meshes")