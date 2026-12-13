"""Exercise replay chunk boundaries with the shipping Lua and independent stamp counts."""
from pathlib import Path
import math
import random
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
vm=LuaRuntime(unpack_returned_tuples=True)
art=vm.execute((root/'scripts/gothic_easel_paint.lua').read_text(encoding='utf-8-sig'))
run=vm.eval("""
function(art,data,view)
    local batches,n={},{}
    local runtime={OpenVRPainting=function()return n end}
    function n:PaintBatch(x) batches[#batches+1]=x;return true end
    function n:AddSwatch() return true end
    function n:SetPigments() end
    function n:ArtContact() return {X=0,Y=0,Z=9} end
    local reader=art.new(runtime,function(x)return x~=nil end)
    if not reader:open({}, {}, {}, {},data,view) then return false,batches end
    while not reader:ready() do
        if not reader:tick(.016) then return false,batches end
        assert(#batches<=#data//18 and #batches[#batches]>0)
    end
    assert(table.concat(batches)==data and reader:delta()=='')
    return true,batches
end
""")

def pair(x,y):
    letters='0123456789ABCDEFGHIJKLMNOPQRSTUV'
    return ''.join(letters[(axis>>bits)&31] for axis in (x,y) for bits in (5,0))

def mark(kind,x,y=0):
    return kind+'f000000'+pair(0,0)+pair(x,y)+'00'

def work(row):
    if row[0] not in 'yz':
        return 0,1+int(row[0] in 'wx:' or 33<=ord(row[0])<=47)
    a,b=int(row[8:12],32),int(row[12:16],32)
    length=math.hypot((b>>10)-(a>>10),((b&1023)-(a&1023))*767/1023)
    steps=min(32,1+int(length/12))
    return (steps,steps*14) if row[0]=='y' else (0,(steps+1)*13)

def verify(data):
    expected=[]
    used=draws=n=0
    for i in range(0,len(data),18):
        x,y=work(data[i:i+18])
        if n>0 and (n==256 or used+x>12 or draws+y>768):
            expected.append(n)
            used=draws=n=0
        used+=x
        draws+=y
        n+=1
    if n:expected.append(n)
    for view in (False,'stationary','inventory'):
        complete,chunks=run(art,data,view)
        assert complete
        seq=[chunks[i] for i in range(1,len(chunks)+1)]
        assert ''.join(seq)==data
        assert [len(x)//18 for x in seq]==expected
    return expected

assert verify(mark('y',6)*25)==[12,12,1]
assert verify(mark('y',12)*13)==[6,6,1]
assert verify(mark('y',298)*12)==[1]*12
assert verify(mark('z',6)*60)==[29,29,2]
assert verify(mark('z',298)*5)==[2,2,1]
assert verify(mark('z',1023,1023)*3)==[1]*3
assert verify(mark('x',500)*513)==[256,256,1]
assert verify(mark('z',6)*29+mark('w',5)*8)==[36,1]
rng=random.Random(393)
mixed=''.join(mark(rng.choice('yz:wxg'),rng.randrange(1024),rng.randrange(1024)) for i in range(1000))
verify(mixed)
valid=mark('x',10)*256
ok,calls=run(art,valid+'zf000000Z000000000','inventory')
assert not ok and len(calls)==1 and calls[1]==valid
print('PASS: replay budgets, 3 modes, oil fast path, long drags, eraser, mixed and malformed archives')
