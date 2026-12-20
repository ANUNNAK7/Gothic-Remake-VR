from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().Art = vm.execute((root / 'scripts/gothic_easel_paint.lua').read_text(encoding='utf-8-sig'))
vm.execute("""
local legacy='a24d36123234890888'
local original=legacy:rep(8192)
local archive=original
local frames, writes, batches = 0,0,{}
local z=10
local contact={X=.5,Y=.5,Z=z}
local n={Sheet={}}
function n:ArtContact(palette) return palette and {X=0,Y=0,Z=9} or contact end
function n:SetPigments() end
function n:AddSwatch()return true end
function n:CloseArt()end
function n:PaintBatch(s)
 assert(#s%18==0 and #s<=256*18)
 batches[#batches+1]=s
 return true
end
local session=Art.new({OpenVRPainting=function()return n end},function(x)return x~=nil end)
assert(session:open({}, {}, {}, {}, archive, false))
while not session:ready() do assert(session:tick(.016));frames=frames+1 end
assert(frames==32 and table.concat(batches)==original)
for i=1,8320 do
 if i%25==1 then session:load_paint() end
 contact.Z=-.1
 contact.X=.3+(i%20)/200
 assert(session:tick(.016))
 local delta=session:delta()
 assert(#delta==18)
 archive=archive..delta;assert(session:ack(delta))
 writes=writes+1
end
assert(#archive==18*(8192+writes) and archive:sub(1,#original)==original)
session:close()
for _,mode in ipairs({'stationary','inventory'}) do
 batches={}
 assert(session:open({}, {}, nil, nil, archive, mode))
 local count=0
 while not session:ready() do assert(session:tick(.016));count=count+1 end
 assert(count==65 and table.concat(batches)==archive and session:delta()=='')
end
""")
print('8192 old + 8320 new segments, 297216 bytes, 65 replay batches, station and parchment')

main = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8-sig")
start = main.index("function pickup.document_tick()")
stop = main.index("\nend\n", start) + 5
vm.execute("pickup={};state={session_pawn={}};menu_pointer={};function live(v)return v~=nil end")
vm.execute(main[start:stop])
vm.execute("""
local now=0
os.clock=function()return now end
local document={PaintOffset=0}
local pending={document=document,pawn=state.session_pawn,started=now}
pickup.pending_document=pending
for i=1,5 do
 now=now+8;document.PaintOffset=i*4608
 pickup.document_tick()
 assert(pickup.pending_document==pending and not document.Closing)
end
now=now+13
pickup.document_tick()
assert(not pickup.pending_document and document.Closing)
""")
print('A progressing scroll stays open past 12 seconds, a stalled renderer still times out')
