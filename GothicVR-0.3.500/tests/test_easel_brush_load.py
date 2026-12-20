"""Replay the same pressure and path at two sampling rates, then dip again."""
from pathlib import Path
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
lua=LuaRuntime()
lua.globals().Art=lua.execute((root/"scripts/gothic_easel_paint.lua").read_text(encoding="utf8"))
lua.execute("""
local function exercise(samples,pressure)
    local sheet={X=.2,Y=.2,Z=4}
    local palette={X=0,Y=0,Z=4}
    local saved,loads={},{}
    local n={Sheet={}}
    function n:PaintBatch(s)
        saved[#saved+1]=s
        return true
    end
    function n:AddSwatch() return true end
    function n:CloseArt() end
    function n:ArtContact(p) return p and palette or sheet end
    function n:SetPigments() end
    local art=Art.new({OpenVRPainting=function()return n end},function(o)return o~=nil end)
    assert(art:open({},{},{},{},'',false))
    local function dip()
        palette.X,palette.Y=Art.swatch(5);palette.Z=0;art:tick(.016)
        palette.Z=4;art:tick(.016)
    end
    local function stroke()
        sheet.Z=pressure;sheet.X=.2
        local before=#saved
        for i=0,samples do
            sheet.X=.2+i/samples*20/48
            art:tick(1/samples)
        end
        sheet.Z=4;art:tick(.016)
        return #saved-before
    end
    dip()
    for i=1,26 do
        local produced=stroke()
        if produced==0 then break end
        local value=tonumber(saved[#saved]:sub(17,18),16)
        assert(i==1 or value<loads[#loads])
        loads[#loads+1]=value
    end
    assert(#loads>7 and #loads<26 and stroke()==0)
    local before=#saved;dip();assert(#saved==before and stroke()>0)
    assert(tonumber(saved[before+1]:sub(17,18),16)>=253)
    assert(saved[before+1]:sub(3,8)==string.format('%06x',Art.colors[5]))
    -- The new record coexists with 377 flat strokes and 378 oil without
    -- changing a byte of either record. Bad base-32 or hex fields are rejected.
    local old='a24d36123234890888'..'G01212122d100d2100'..'vfa44938101A48A0ff'
    local fresh=saved[before+1]
    assert(#fresh==18 and fresh:sub(9,12)==fresh:sub(13,16))
    assert(art:open({},nil,nil,nil,old..fresh,'inventory'))
    assert(art:tick(.016) and saved[#saved]==old..fresh)
    for _,mask in ipairs({fresh:sub(1,8)..'Z'..fresh:sub(10),fresh:sub(1,16)..'xx'}) do
        assert(not art:open({},nil,nil,nil,mask,'inventory'))
    end
    return loads
end
local low=exercise(45,.2)
local medium=exercise(45,-.65)
local high=exercise(45,-1.5)
local faster=exercise(90,-.65)
assert(#low>#medium and #medium>#high and #faster==#medium)
for i=1,#medium do assert(math.abs(faster[i]-medium[i])<=1) end
print('20 cm strokes per dip: light='..#low..' medium='..#medium..' heavy='..#high..'; medium loads: '..table.concat(medium,','))
""")
