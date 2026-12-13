"""Replay right-hand page grips against a moving and rotated left-hand book."""
from pathlib import Path
from lupa import LuaRuntime
base=Path(__file__).resolve().parents[1]
src=(base/"scripts/gothic_paper_map.lua").read_text("utf8")
vm=LuaRuntime(unpack_returned_tuples=True)
vm.execute("local Paper={}\n"+src[src.index("function Paper.page_drag"):src.index("local charts=")]+"""
local function check(dir,steps,angle)
    local co,si=math.cos(angle),math.sin(angle)
    local pose={x=30,y=-50,z=90}
    local args
    local function world(x,y,z)
        return {X=pose.x+x*co-y*si,Y=pose.y+x*si+y*co,Z=pose.z+z}
    end
    local function inverse(_,_,p)
        return {X=(p.X-pose.x)*co+(p.Y-pose.y)*si,Y=-(p.X-pose.x)*si+(p.Y-pose.y)*co,Z=p.Z-pose.z}
    end
    local map={paper={K2_GetComponentToWorld=function() return pose end},
               ink={math={InverseTransformLocation=inverse}},document={CanVRPageTurn=function()return true end,PaperUVAt=function() return {Z=1.2} end}}
    local function tick(pressed,down,x,y,z)
        return Paper.page_drag(map,pressed,down,world(x,y or 2,z or 1.4))
    end
    local start=dir*11
    assert(not tick(false,false,start))
    assert(not tick(false,false,-start)) -- swipe without gripping
    assert(not tick(true,true,0) and not map.page_claim)
    assert(not tick(true,true,start,2,9) and not map.page_claim)
    assert(not tick(true,true,start) and map.page_claim)
    for j=1,steps do
        local x=start-dir*9*j/steps
        local turned,progress=tick(false,true,x)
        if j>=math.ceil(8*steps/9) and not args then assert(turned==dir);args=true
        elseif not args then assert(not turned and dir*progress>0) else assert(not turned) end
    end
    assert(args and map.page_claim);tick(false,false,start);assert(not map.page_claim)
    tick(true,true,start);pose.x=pose.x+10*co;pose.y=pose.y+10*si
    assert(not tick(false,true,start)) -- hands move together
    tick(false,false,start);local frozen=world(start,2,1.4)
    tick(true,true,start);pose.x=pose.x+dir*10*co;pose.y=pose.y+dir*10*si
    local t,p=Paper.page_drag(map,false,true,frozen);assert(not t and p<1e-6)
    tick(false,false,start);tick(true,true,start);tick(false,true,start,8.5);assert(not map.page_drag)
    assert(not tick(false,true,start-dir*10))
end
for _,d in ipairs({-1,1}) do for _,steps in ipairs({1,4,30}) do for _,a in ipairs({0,1.4,3}) do
    check(d,steps,a)
end end end
""")
print("PASS: 18 direction/speed/orientation cases and negative controls")

# Execute the actual update_colony_map input branch, including ownership guards.
main=(base/"scripts/gothic_vr.lua").read_text("utf8")
branch=main[main.index("        local r,right=pickup.r,rig.right_driver"):main.index("        if map.turn and map.ink then")]
vm.execute("local Paper={}\n"+src[src.index("function Paper.page_drag"):src.index("local charts=")]+"""
local pickup,rig,state,menu_pointer,wheel={r={},paper_ink=Paper},{},{},{},{}
local function live(o) return o~=nil end
local p
local function bone_named(o,n) assert(n=='index_02_r');return n end
rig.right_driver={obj={GetSocketLocation=function()return p end}}
local doc={Pages=4,CanVRPageTurn=function(self,dir)return dir~=self.blocked end,PaperUVAt=function()return {Z=1} end,SetVRPageDrag=function(self,v)self.feedback=v end}
local map={printed=true,document=doc,paper={K2_GetComponentToWorld=function()return {} end},
    ink={math={InverseTransformLocation=function(_,_,v)return v end}}}
local function sample(x,down,mark)
    state.grip_r=down;p={X=x,Y=1,Z=1}
"""+branch+"""
end
for _,dir in ipairs({-1,1}) do
    doc.blocked=dir
    sample(dir*11,true,true);assert(not map.page_claim and not map.page_drag and not doc.feedback)
    sample(0,true,false);assert(not map.turn);sample(0,false,false)
end
doc.blocked=nil
for _,pair in ipairs({{map,'pen_on'},{map,'pen_toggle'},{state,'melee_drawn'},{state,'fists_drawn'},
    {state,'magic_ready'},{state,'bow_active'},{pickup.r,'actor'},{pickup.r,'npc'},{pickup.r,'loose_part'},
    {menu_pointer,'overlay'},{menu_pointer,'blocking'},{rig,'support_hold'},{wheel,'open'}}) do
    pair[1][pair[2]]=true;sample(11,true,true);sample(0,true,false);assert(not map.turn and not map.page_claim)
    pair[1][pair[2]]=nil;sample(0,false,false)
end
sample(11,true,true);sample(7,true,false);assert(doc.feedback==.5)
menu_pointer.overlay=true;sample(5,true,false);assert(doc.feedback==0 and map.page_claim)
menu_pointer.overlay=nil;sample(0,true,false);assert(not map.turn);sample(0,false,false)
sample(11,true,true);sample(7,true,false);sample(2,true,false)
assert(map.turn==1 and doc.feedback==0 and map.page_claim)
""")
print("PASS: real document grip branch, hand ownership, feedback and cancellation")

assert main.index("if pickup.l.colony_map then pickup.update_colony_map() end")<main.index("pcall(pickup.step,pawn,side,driver,mesh)")

vm.execute("local Paper={}\n"+src[src.index("function Paper.page_drag"):src.index("local charts=")]+"""
local doc={Closed=true,ClosedTop=3.4,ClosedHalfWidth=7.1,
    CanVRPageTurn=function(_,dir)return dir==1 end,PaperUVAt=function()return {Z=1} end}
local map={document=doc,ink={math={InverseTransformLocation=function(_,_,p)return p end}},
    paper={K2_GetComponentToWorld=function()return {} end}}
local function sample(x,z,press,down)return Paper.page_drag(map,press,down,{X=x,Y=0,Z=z})end
sample(11,3.4,true,true);assert(not map.page_claim)
sample(-7,3.4,true,true);assert(not map.page_claim)
sample(7,0,true,true);assert(not map.page_claim)
sample(7,3.4,true,true);assert(map.page_claim)
local turn,progress=sample(4,3.4,false,true);assert(not turn and progress>.5)
assert(sample(1,3.4,false,true)==1);assert(not sample(-2,3.4,false,true))
sample(0,3.4,false,false);assert(not map.page_claim)
""")
print("PASS: the positive outer edge of the closed model opens once, above the actual cover")
