"""Session, hand input, save isolation and unloaded actors through the Lua entry points."""
from pathlib import Path

from lupa.lua54 import LuaRuntime


root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.execute("""
package.loaded.gothic_easel_paint={new=function()
    return {
        open=function(s,p,a,l,r,data,mode) s.data=data;s.mode=mode;return true end,
        tick=function(s) return true end,ready=function() return true end,hint=function(s,yes)s.hint_visible=yes end,
        delta=function(s) return s.pending or '' end,
        ack=function(s,d) assert(d==s.pending);s.pending=nil;return true end,
        park=function(s) s.static=true;return true end,
        close=function(s) s.closed=true end
    }
end}
""")
vm.globals().module = vm.execute((root / "scripts/gothic_easel_session.lua").read_text(encoding="utf-8"))
vm.execute("""
local function live(o) return type(o)=='table' and not o.dead end
local p={K2_GetActorLocation=function()return {X=0,Y=0,Z=0}end}
local actor={}
local anchor={K2_GetComponentLocation=function()return {X=45,Y=0,Z=110}end,GetOwner=function()return actor end}
local st={epoch=1,data={}}
function st:GetPaintingGeneration()return self.epoch end
function st:HasCanvas(k)return self.data[k]~=nil end
function st:ReadCanvas(k)return (self.data[k] or '')..'\0' end
function st:HasPaintedCanvas()return next(self.data)~=nil end
function st:AppendPaint(gen,key,pos,batch)
    assert(gen==self.epoch and pos==#(self.data[key] or ''))
    self.data[key]=(self.data[key] or '')..batch;return true
end
local rt={GetVRPaintingStore=function()return st end,VRCanvasHasSketch=function(_,a)return a.sketch end,
    GetVRCanvasKey=function()return 'bridge/2\0' end,GetVRCanvasAnchor=function()return anchor end,
    GetVRNearbyCanvasAnchors=function()return {anchor}end,GetVRAnchorKey=function()return 'bridge/2\0' end}
local s=module.new(live)
actor.sketch=true
s:focus(p,rt,actor,'easel.original.3');assert(not s.parked['easel.original.3'])
st.data['easel.original.3']='dd4040000000ffffff'
s:focus(p,rt,actor,'easel.original.3');assert(s.parked['easel.original.3'].art.data==st.data['easel.original.3'])
s:clear();st.data['easel.original.3']=nil
s:focus(p,rt,actor,'easel.placed.1');assert(not s.parked['easel.placed.1'])
actor.sketch=false
s:focus(p,rt,actor,'bridge/2');assert(s.parked['bridge/2'])
assert(not s:paint(p,rt,actor,{},nil))
assert(s:paint(p,rt,actor,{},{}))
s.active.art.pending='dd4040000000ffffff'
s:tick(.01,p,true);assert(st.data['bridge/2']=='dd4040000000ffffff')
local held={wButtons=4096,bRightTrigger=250,bLeftTrigger=120,sThumbLX=100}
assert(s:input(held) and held.wButtons==0 and held.bRightTrigger==0 and held.sThumbLX==0)
assert(not s.leave) -- opening press cannot also close the easel
s:input({wButtons=0});s:input({wButtons=4096})
s:tick(.01,p,true);assert(not s.active and s.parked['bridge/2'].art.static)
held.wButtons=4096;assert(not s:input(held) and held.wButtons==0)
s:input({wButtons=0});held.wButtons=4096;s:input(held);assert(held.wButtons==4096)
anchor.bVisible=false;s:tick(.3,p,true);assert(not next(s.parked))
anchor.bVisible=true;s:nearby(p,rt,1);assert(s.parked['bridge/2'].art.data==st.data['bridge/2'])
local home=p.K2_GetActorLocation
p.K2_GetActorLocation=function()return {X=1200,Y=0,Z=0}end
s:tick(.3,p,true);assert(not next(s.parked))
p.K2_GetActorLocation=home;s:nearby(p,rt,1);assert(s.parked['bridge/2'].art.data==st.data['bridge/2'])
assert(s:paint(p,rt,actor,{},{}));s.active.art.pending='ff0000000000ffffff'
st.epoch=2;st.data={};s:tick(.01,p,true)
assert(not s.active and not next(st.data)) -- an outgoing gesture cannot enter a different save
s:clear(true);assert(not next(s.parked))
""".replace("\x00", "\\0"))
print("Canvas session, retry offsets, controller capture, parked art and save epochs passed")

main = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
vm.execute("Core={};pickup={};state={};function live(value) return type(value)=='table' end")
vm.execute(main[main.index("function Core.pipe_button("):main.index("-- Capture a physical press once.")])
vm.execute(main[main.index("function pickup.pipe_target("):main.index("function pickup.menu_step(")])
vm.execute("""
local station,pawn={},{}
local key='old-camp';local pan=false
local aimed=station
pickup.gaze={focus=function()return nil end} -- the easel is stock decor, outside the normal use sensor
local uses,packs,paints=0,0,0
local hint
pickup.runtime={
    GetVRExtraFocus=function()return aimed end,IsVRPan=function()return pan end,
    GetVREaselFocus=function()return station end,
    RequestVRCanvasPrompt=function(_,a,edit,busy)assert(a==station);hint=busy and 'busy' or (edit and 'editing' or 'paint')end,
    GetVRCanvasKey=function()return key end,
    QueueVRUsePan=function()uses=uses+1 end,QueueVRCollectExtra=function()packs=packs+1 end,
}
pickup.easel={focus=function()end,paint=function(_,hero,rt,actor,l,r)
    assert(hero==pawn and actor==station and l=='left' and r=='right');paints=paints+1 end}
pickup.free_for_paint=function()return true end
pickup.easel_anchors=function()return 'left','right' end
local function button(down,time)
    local g={wButtons=down and 4096 or 0}
    Core.pipe_button(g,state,true,time);assert(g.wButtons==0)
    pickup.pipe_target(pawn,true,.1)
end
pickup.pipe_target(pawn,true,.1);assert(hint=='paint');button(true,0);button(false,.1);assert(paints==1)
button(true,1);key='hermit';pickup.pipe_target(pawn,true,.1);button(true,1.9);button(false,2)
assert(packs==0 and paints==1)
pan=true;pickup.pipe_target(pawn,true,.1);button(true,3);button(false,3.12);assert(uses==1)
button(true,4);button(true,4.66);button(true,4.9);button(false,5)
assert(packs==1 and uses==1)
pan=false;pickup.pipe_target(pawn,true,.1)
Core.pipe_button({wButtons=4096},state,true,5.1);aimed=nil
pickup.pipe_target(pawn,true,.016)
Core.pipe_button({wButtons=0},state,true,5.17)
pickup.pipe_target(pawn,true,.016);assert(paints==2 and packs==1)
aimed=station
pan=false;pickup.free_for_paint=function()return false end
pickup.pipe_target(pawn,false,.1,true);assert(hint=='busy' and state.pipe_focus==station)
Core.pipe_button({wButtons=4096},state,true,6);Core.pipe_button({wButtons=4096},state,true,6.8)
pickup.pipe_target(pawn,false,.1,true);assert(packs==2 and paints==2)
Core.pipe_button({wButtons=0},state,true,7)
local armed,queued=true,0
Core.profile_clock=function()return 8 end
pickup.runtime.QueueVRWeaponCommand=function(_,op)assert(op==3);queued=queued+1 end
pickup.free_for_paint=function()return not armed,armed and "equipment" or nil end
key="easel.placed.3";pickup.pipe_target(pawn,true,.1)
button(true,8);button(false,8.12);assert(queued==1 and paints==2)
pickup.pipe_target(pawn,true,.1);assert(queued==1 and paints==2)
armed=false;pickup.pipe_target(pawn,true,.1);assert(paints==3)
pickup.pipe_target(pawn,true,.1);assert(paints==3 and not state.paint_after_shelve)
armed=true;button(true,9);button(false,9.1);assert(queued==2)
key="easel.placed.4";armed=false;pickup.pipe_target(pawn,true,.1)
assert(paints==3 and not state.paint_after_shelve)
""")
print("Stock pan use, single collect, unsensed decor and cancellation on canvas change passed")

vm.execute(main[main.index("function pickup.free_for_paint("):main.index("-- Save a small trail")])
vm.execute("""
pickup.l={};pickup.r={};state={melee_drawn=true}
local equipped=false
local hero={
 HasDrawnWeapon=function()return equipped end,HasDrawnFists=function()return false end,
 HasDrawnMagicSpell=function()return false end,HasDrawnTorch=function()return false end,
}
pickup.runtime={IsVRPaintEquipmentDrawn=function(_,pawn)assert(pawn==hero);return equipped end}
assert(pickup.free_for_paint(hero)==true)
equipped=true
local free,why=pickup.free_for_paint(hero);assert(not free and why=='equipment')
for _,hand in ipairs({'l','r'}) do
 pickup[hand].actor={}
 free,why=pickup.free_for_paint(hero)
 assert(not free and why==(hand=='l' and 'left_hand' or 'right_hand'))
 pickup[hand].actor=nil
end
state.climbing=true;free,why=pickup.free_for_paint(hero);assert(not free and why=='climbing')
""")
print("Native sheathed vs drawn state, held item in each hand and climbing passed")
resolver = main[main.index("        local function get_source(panel,view,grid,data)"):
                main.index("        local projected,mouse,slate")]
vm.globals().source = vm.execute(resolver + "\nreturn get_source")
vm.globals().address = vm.execute(
    main[main.index("function pickup.extra_row_address("):main.index("menu_pointer.placement=require", main.index("function pickup.extra_row_address("))]
    + "\nreturn pickup.extra_row_address"
)
vm.execute("""
local item={}
function item:get_full_name()return 'ASClass /Script/Angelscript.'..self.id end
local bridge={
  GetVRLuteSource=function()return {X=-1,Y=-1}end,GetVRBedrollSource=function()return {X=-1,Y=-1}end,
  GetVRExtraRow=function()return item end,GetVRExtraRowId=function(_,panel,row,kind)
    assert(kind==item and row.m_Pos==2);return 6 end
}
pickup={easel={},inventory_bridge=function()return bridge end,extra_row_address=address};state={session_pawn={}}
local row={m_Pos=2,m_InventoryType=1,m_CanBeClicked=false}
for _,id in ipairs({'ItMi_VRPan','ItMi_VREasel','ItMi_VRBridgeEasel'}) do
    item.id=id;local cls,pos,kind,quick=source({},nil,nil,row)
    assert(cls==item:get_full_name() and pos==6 and kind==1 and quick)
end
item.id='ItWr_VRPainting';assert(source({},nil,nil,row)==nil)
""")
print("Pan and easel open the quick-slot picker, a painted parchment stays on the use path")
