from pathlib import Path
from lupa import LuaRuntime

vm=LuaRuntime()
vm.globals().Art=vm.execute((Path(__file__).resolve().parents[1]/"scripts/gothic_easel_paint.lua").read_text(encoding="utf-8-sig"))
vm.execute("""
local n={swatches={},writes={}}
local board,pal={X=.2,Y=.3,Z=20},{X=0,Y=0,Z=5}
function n:AddSwatch(u,v,color) self.swatches[#self.swatches+1]={u,v,color};return true end
function n:SetPigments(a,b) self.color,self.mixed=a,b end
function n:PaintBatch(s) self.writes[#self.writes+1]=s;return true end
function n:ArtContact(p) return p and pal or board end
function n:CloseArt() self.closed=true end
function n:ParkArt() self.parked=true end
local mode
local runtime={OpenVRPainting=function(_,pawn,anchor,left,right,view,station,inventory) mode={view,station,inventory};return n end}
local a=Art.new(runtime,function(x)return x~=nil end)
assert(a:open({}, {}, {}, {}, '', false))
for i=1,#Art.colors do local x,y=Art.swatch(i);assert(Art.region(x,y)==i and n.swatches[i][3]==Art.colors[i]) end
local function dab(i)
 pal.X,pal.Y=Art.swatch(i);pal.Z=0;a:tick(.016);assert(n.color==Art.colors[i]);pal.Z=4;a:tick(.016)
end
local function mix()
 pal.X,pal.Y,pal.Z=.5,.78,0;a:tick(.016);local c=n.color;a:tick(.016);assert(c==n.color);pal.Z=4;a:tick(.016);return c
end
dab(5);assert(mix()==Art.colors[5]);dab(7);local mixed=mix();assert(mixed==Art.mix(Art.colors[5],Art.colors[7]))
board.Z=0;a:tick(.016);local first=a:delta();assert(#first==18 and tonumber(first:sub(3,8),16)==mixed)
board.X=.3;a:tick(.016);local both=a:delta();assert(#both==36 and both:sub(27,30)==first:sub(13,16))
assert(not a:ack('000000000000000000') and a:ack(first) and a:delta()==both:sub(19));assert(a:ack(a:delta()))
board.Z=1;a:tick(.016);board.X=.6;board.Z=-1;a:tick(.016);local crossed=a:delta();assert(#crossed==18 and crossed:sub(9,12)==crossed:sub(13,16))
assert(not a:park() and a:ack(crossed) and a:park() and n.parked)
board.Z=0;a:tick(.016);assert(a:delta()=='')
a:close();assert(n.closed);assert(not a:open({}, {}, nil,nil,'not encoded',true))
n.writes={};assert(a:open({}, {}, nil,nil,both:rep(130),true) and not a:ready());a:tick(.016);assert(not a:ready());a:tick(.016);assert(a:ready())
assert(table.concat(n.writes)==both:rep(130) and a:delta()=='');a:close()
n.Sheet={};n.writes={};assert(a:open({},nil,nil,nil,both,'inventory') and mode[3] and not mode[1])
assert(a:texture()==n.Sheet and a:tick(.016) and n.writes[1]==both and a:delta()=='')
a:close();assert(a:texture()==nil)
local legacy='a24d36123234890888'
assert(a:open({}, {}, nil,nil,legacy..both,true) and a:tick(.016))
assert(n.writes[#n.writes]==legacy..both)
assert(not a:open({}, {}, nil,nil,'G000000X0000000000',true))
board.X=.4;board.Z=.20;assert(a:open({}, {}, {}, {}, '',false));a:tick(.016)
assert(a:delta():sub(1,2)=='!0')
board.Z=-1.5;a:tick(.016);assert(a:delta():sub(19,20)=='!f')
board.X=.5;board.Z=.20;a:tick(.016);assert(a:delta():sub(37,38)==':0')
board.Z=2;a:tick(.016);board.X=.55;a:tick(.016);assert(#a:delta()==54)
-- Fresh contrasting paint is picked up under the bristles. Its actual mixed RGB
-- is persisted and replays without touching the palette or simulating wet paint.
dab(5);board.X=.35;board.Z=-1;a:tick(.016);board.X=.45;a:tick(.016)
board.Z=3;a:tick(.016);dab(7);board.X=.40;board.Z=-1;a:tick(.016)
local touched=tonumber(a:delta():sub(-16,-11),16)
assert(touched~=Art.colors[5] and touched~=Art.colors[7])
local archive=a:delta();assert(a:open({}, {}, nil,nil,archive,true));a:tick(.016)
assert(n.writes[#n.writes]==archive)
""")
print("PASS: eighteen physical paint wells, edge-triggered mixing, continuous strokes, crossing contact, save acknowledgement and read-only replay")
