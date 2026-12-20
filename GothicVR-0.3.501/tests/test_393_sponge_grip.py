"""Drive the real easel session, tool acceptance, grip dispatch and one-frame reset."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = (root / "scripts/gothic_vr.lua").read_text("utf8")
vm = LuaRuntime()
vm.globals().Core = vm.execute(src)
vm.globals().Art = vm.execute((root / "scripts/gothic_easel_paint.lua").read_text("utf8"))
vm.execute("package.loaded.gothic_easel_paint=Art")
vm.globals().Session = vm.execute((root / "scripts/gothic_easel_session.lua").read_text("utf8"))
entry = src.index("local function curl_fingers(")
pose = src[entry:src.index("    local km=driver.finger_math",entry)]
read = src[src.index("    state.paint_hand_pose=pickup.easel"):src.index("    if pickup.pending_document then pickup.document_tick()")]
right = src[src.index("local function update_right_hand("):src.index("local function weapon_profile(")]
vm.execute("""
local state,cfg,rig,pickup={ticks=1},{right_hand=true},{},{}
local function live(o)return type(o)=='table' and not o.dead end
local lookups,pinches,support,poses=0,0,0,0
local right,left={},{}
local bridge={}
function bridge:ApplyVRSponge(o)assert(o==right);pinches=pinches+1;o.last='sponge';return true end
function bridge:ApplyVRSupportPalm(o)assert(o==left);support=support+1;return true end
uevr={api={find_uobject=function(_,name)
    assert(name:find('GothicVRSupportPalm',1,true));lookups=lookups+1
    return {get_class_default_object=function()return bridge end}
end}}
function bone_named(_,name)return name end
rig.right_driver={obj=right,due=0,tilt=0,report={frames=0},wrist='hand_r'}
local ld={support_palm_bridge=bridge}
local pawn={K2_GetActorLocation=function()return {X=0,Y=0,Z=0}end}
local actor={}
local anchor={K2_GetComponentLocation=pawn.K2_GetActorLocation}
local store={GetPaintingGeneration=function()return 1 end,HasCanvas=function()return false end}
local native={AddSwatch=function()return true end,SetPigments=function()end,
    ParkArt=function()end,CloseArt=function()end,ArtContact=function()return {X=0,Y=0,Z=10}end}
function native:SelectArtTool(n)self.selected=n;return not self.reject end
local runtime={GetVRPaintingStore=function()return store end,GetVRCanvasKey=function()return 'key' end,
    GetVRCanvasAnchor=function()return anchor end,OpenVRPainting=function()return native end}
local s=Session.new(live)
pickup.easel=s
""" + pose + """
    obj.last=state.paint_hand_pose and 'brush' or 'neutral'
end
local function copy_hand_pose(o,d,source)poses=poses+1;curl_fingers(o,d,source,'r')end
""" + right + """
local function tick()
    s:tick(.01,pawn,true)
""" + read + """
    update_right_hand(pawn,{})
    if state.paint_hand_pose then curl_fingers(left,ld,{},'l') end
end
local function press()
    s:input({bRightTrigger=0});s:input({bRightTrigger=200});s:input({bRightTrigger=200});tick()
end
for n=1,400 do tick()end
assert(poses==0 and lookups==0)
assert(s:paint(pawn,runtime,actor,left,right))
tick();assert(right.last=='brush' and support==1)
press();press();assert(native.selected==2 and lookups==0)
press();assert(native.selected==3 and right.last=='sponge' and lookups==1 and pinches==1)
for n=1,6 do tick()end
assert(pinches==7 and lookups==1 and support==10)
press();assert(native.selected==0 and right.last=='brush' and pinches==7)
press();press();press();assert(right.last=='sponge' and lookups==1)
s:input({wButtons=4096});tick()
assert(not state.paint_hand_pose and right.last=='neutral' and not s.parked.key.art.sponge_grip)
local total=poses
for n=1,400 do tick() end
assert(poses==total and lookups==1)
s:input({wButtons=0})
assert(s:paint(pawn,runtime,actor,left,right))
tick();assert(right.last=='brush')
press();press();native.reject=true;press()
assert(not s.active and not state.paint_hand_pose and right.last=='neutral' and pinches==8)
native.reject=false
assert(s:paint(pawn,runtime,actor,left,right))
press();press();press();assert(right.last=='sponge')
s:clear(true);tick();assert(not s.active and right.last=='neutral')
""")
print("PASS: painter grips, held trigger, rejection, park, reopen, context reset and idle")

