"""Use the production session and paint codec with synthetic controller packets."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
vm = LuaRuntime()
vm.globals().art = vm.execute((scripts / "gothic_easel_paint.lua").read_text(encoding="utf-8-sig"))
vm.execute("package.loaded.gothic_easel_paint=art")
vm.globals().session = vm.execute((scripts / "gothic_easel_session.lua").read_text(encoding="utf-8-sig"))
vm.execute("""
local function live(x) return type(x)=='table' end
local marker={X=.42,Y=.5,Z=4}
local palette={X=.5,Y=.5,Z=9}
local n={tool=0,Erasing=false,batches={},Sheet={}}
local selects=0
function n:AddSwatch() return true end
function n:SetPigments(color,mix) self.color=color;self.mix=mix end
function n:SelectArtTool(id) selects=selects+1;self.tool=id;return true end
function n:ArtContact(onPalette) return onPalette and palette or marker end
function n:PaintBatch(batch) self.batches[#self.batches+1]=batch;return true end
function n:CloseArt() end
function n:ParkArt() end
local point={X=1,Y=2,Z=3}
local pawn={K2_GetActorLocation=function()return point end}
local anchor={K2_GetComponentLocation=function()return point end}
local data=''
local store={
    HasCanvas=function()return #data>0 end,
    GetPaintingGeneration=function()return 4 end,
    ReadCanvas=function()return data end,
    ReadParchment=function()return data end,
    ShowParchment=function()return {RemoveFromParent=function()end} end,
}
function store:AppendPaint(epoch,key,offset,batch)
    assert(epoch==4 and key=='canvas' and offset==#data and #batch==18)
    data=data..batch;return true
end
local runtime={
    GetVRPaintingStore=function()return store end,
    GetVRCanvasKey=function()return 'canvas' end,
    GetVRCanvasAnchor=function()return anchor end,
    OpenVRPainting=function()n.tool=0;return n end,
}
local s=session.new(live)
local function tick()
    s:tick(.016,pawn,true)
    assert(s.active)
end
local function input(rt,buttons)
    local g={bRightTrigger=rt,bLeftTrigger=255,wButtons=buttons or 0,sThumbLX=100,sThumbRY=-120}
    assert(s:input(g) and g.bRightTrigger==0 and g.bLeftTrigger==0 and g.wButtons==0)
    assert(g.sThumbLX==0 and g.sThumbRY==0)
end
local function press(id)
    local before=selects
    for _,v in ipairs({0,43,75,90,117,210,255,86,60,130,255}) do input(v) end
    assert(selects==before)
    tick();assert(n.tool==id and selects==before+1)
    for i=1,20 do input(255);tick() end
    assert(selects==before+1)
end
local function paint() assert(s:paint(pawn,runtime,{},{},{}));tick() end
local function tail()return data:sub(-18) end
local outside={bRightTrigger=240,bLeftTrigger=100,wButtons=4096}
assert(not s:input(outside) and outside.bRightTrigger==240 and outside.bLeftTrigger==100 and outside.wButtons==4096)
paint()
input(255);tick();input(106);tick();assert(selects==0 and n.tool==0)
input(0);tick();assert(selects==0) -- left trigger alone never cycles
palette.X,palette.Y=art.swatch(5);palette.Z=0;tick()
palette.Z=9;marker.Z=-1.5;tick()
local first=data
assert(#first==18 and first:sub(1,2)==':f')
marker.Z=5;tick();press(1)
marker.Z=-1.5;tick();assert(tail():sub(1,2)=='wf' and tail():sub(3,8)==first:sub(3,8))
marker.X=.56;press(2)
assert(tail():sub(1,2)=='xf' and tail():sub(9,12)==tail():sub(13,16))
local before=data
palette.X,palette.Y=art.swatch(7);palette.Z=0
press(3);assert(data==before and n.color==art.colors[5])
marker.X=.54;tick();assert(tail():sub(1,2)=='yf')
local drag=tail()
marker.X=.52;n.Erasing=true;tick()
assert(tail():sub(1,2)=='zf' and tail():sub(9,12)==tail():sub(13,16))
marker.X=.42;tick();assert(tail():sub(1,1)=='z')
marker.Z=5;palette.Z=9;tick();press(0)
palette.Z=0;tick();palette.Z=9;marker.Z=-1.5;tick()
assert(tail():sub(1,2)==':f' and tonumber(tail():sub(3,8),16)==art.colors[7]) -- no erased colour
local saved=data
input(255,4096);s:tick(.016,pawn,true);assert(not s.active and s.parked.canvas)
outside.wButtons=4096
assert(not s:input(outside) and outside.bRightTrigger==0 and outside.wButtons==0 and outside.bLeftTrigger==100)
assert(not s:input({bRightTrigger=0,wButtons=0}))
outside.bRightTrigger=240;outside.wButtons=4096
assert(not s:input(outside) and outside.bRightTrigger==240 and outside.wButtons==4096)
n.batches={};marker.Z=5;paint();assert(table.concat(n.batches)==saved and data==saved and not s.parked.canvas)
input(0);input(255);s:tick(.016,pawn,false);assert(not s.active and data==saved)
local old=selects
local page={IsVisible=function()return true end}
assert(s:view(pawn,page,nil,7,anchor,runtime))
input(0);input(255);tick();assert(selects==old and data==saved)
s:clear(false)
local reader=art.new(runtime,live)
data=saved..drag:rep(300)..first
for _,mode in ipairs({'inventory','stationary'}) do
    n.batches={}
    assert(reader:open(pawn,anchor,nil,nil,data,mode))
    while not reader:ready() do assert(reader:tick(.02)) end
    assert(table.concat(n.batches)==data and reader:delta()=='')
    for _,chunk in ipairs(n.batches) do
        local _,count=chunk:gsub('y','')
        assert(count<=12 and #chunk<=18*256)
    end
end
assert(not reader:open(pawn,anchor,nil,nil,'zf000000Z000000000','inventory'))
""")
print("PASS: common RT edge, left trigger isolation, four tools, sponge sides, wet pickup, finish and mixed replay")
