"""Drive palette contacts through the same Art.tick used at the easel."""
from pathlib import Path
from lupa import LuaRuntime

vm = LuaRuntime()
vm.globals().Art = vm.execute((Path(__file__).resolve().parents[1] /
    "scripts/gothic_easel_paint.lua").read_text(encoding="utf8"))
vm.execute("""
local model={};local tip={X=0,Y=0,Z=4};local count,refills=0,0
function model:ArtContact(is_palette) return is_palette and tip or {X=.5,Y=.5,Z=4} end
function model:AddSwatch(x,y,c) count=count+1;assert(Art.region(x,y)==count);return true end
function model:SetPigments(b,m) self.brush,self.mix=b,m end
local samples,saves={},0
function model:ReadSample(i)return samples[i] or -1 end
function model:SaveSample(c) saves=saves+1;samples[#samples<5 and #samples+1 or 1]=c;return true end
function model:CloseArt() end
local a=Art.new({OpenVRPainting=function()return model end},function(o)return o~=nil end)
assert(a:open({}, {}, {}, {}, '', false));assert(count==18)
local load=a.load_paint
function a:load_paint() refills=refills+1;if load then return load(self) end end
local function touch(i)
    if i>0 then tip.X,tip.Y=Art.swatch(i)
    else tip.X,tip.Y=(i==0 and .5 or .85),.5+5.3/19 end
    tip.Z=0;a:tick(.016);return model.brush
end
local function lift() tip.Z=2;a:tick(.016) end
for _,k in ipairs({5,7,2,5})do touch(k);touch(0) end
local c=0x88627f;assert(model.mix==c and model.brush==c and refills==8)
for i=1,60 do touch(0) end;assert(refills==8)
for i=1,3 do lift();touch(0) end;assert(refills==11 and model.brush==c and model.mix==c)
tip.X,tip.Y,tip.Z=.745,.5+5.3/19,0
a:tick(.016);assert(model.brush==c and model.mix==c and refills==11)
touch(-1);assert(model.mix==0xdfc79e and model.brush==c and refills==11)
lift();touch(-1);assert(refills==11)
touch(18);touch(0);assert(model.mix==Art.colors[18] and refills==13)
local function action(x,y)tip.X=x;tip.Y=y;tip.Z=0;a:tick(.016)end
local savev=.5+5.3/19
for k=1,6 do
    touch(-1);touch(k);touch(0)
    action(.15,savev);action(.15,savev);assert(model.mix==0xdfc79e and saves==k)
end
assert(#samples==5 and samples[1]==Art.colors[6])
for k=1,5 do action(.12+(k-1)*.19,1);assert(model.brush==samples[k])end
local yb=Art.mix(Art.colors[3],Art.colors[7])
assert(Art.mix(Art.colors[5],Art.colors[2])==0xf97b94)
assert(((yb>>8)&255)>((yb>>16)&255) and ((yb>>8)&255)>(yb&255))
assert(Art.region(.85+1.44/20,.5+5.3/19)==-1)
assert(Art.region(.85+1.46/20,.5+5.3/19)==nil)
""")
print("PASS: 18 wells, accumulated equal portions, independent refills and clear")
