from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.globals().P = lua.execute((root / 'scripts/gothic_map_pencil.lua').read_text(encoding='utf-8'))
lua.execute("""
local archive={epoch=1,sheets={WorldHuman='00100a00a012'}}
function archive:GetInkGeneration()return self.epoch end
function archive:ReadInkColor()return self.selected or 0 end
function archive:ReadInkSheet(id)return (self.sheets[id] or '')..string.char(0) end
function archive:ChangeInkSheet(epoch,id,append,data)
    if epoch~=self.epoch or epoch<0 then return false end
    self.sheets[id]=(append and (self.sheets[id] or '') or '')..data
    return true
end
local rt={}
local m={paper_canvas=function()return rt,3840,2160 end,print_sheet=function(model)model.prints=(model.prints or 0)+1 end,
    bind_sheet=function(model)model.diffuse=rt end}
local function cls()return {} end
local draws, layers, mask_draws, stamps=0,0,0,0
local render={
    ClearRenderTarget2D=function(_,pawn,t,c)t.lines=0;t.rgb=c;t.black=c.R==0 and c.G==0 and c.B==0 end,
    CreateRenderTarget2D=function(_,pawn,w,h,format,c)
        if w==1536 and h==864 then return {mask=c.R==1,pigment=c.R==0} end
        assert(w==4 and h==4);return {brush=true}
    end,
    BeginDrawCanvasToRenderTarget=function(_,pawn,target,out)
        out.result={K2_DrawTexture=function(_,tex,pos,size,uv,span,color,blend)
            if target.mask then assert(tex.black);target.lines=target.lines+1;mask_draws=mask_draws+1
            elseif target.pigment then assert(tex.brush);target.lines=target.lines+1
            elseif tex.mask then assert(target==rt and blend==4);stamps=stamps+1
            elseif tex.pigment then assert(target==rt and blend==3)
            elseif pos.X<500 then assert(target==rt and tex.brush);draws=draws+1
            else assert(target==rt and tex.brush and blend==0) end
        end}
    end,
    EndDrawCanvasToRenderTarget=function()end}
local function lib(kind)
    if kind=='Engine.KismetRenderingLibrary' then return render end
    return {GetGameInstanceSubsystem=function()return archive end}
end
StructObject={new=function()return {}end}
P.install(m,{},function(v)return v~=nil end,nil,cls,lib,function(_,x,y)return {X=x,Y=y}end,function(_,r,g,b,a)return {R=r,G=g,B=b,A=a}end,
    function()layers=layers+1;return {SetTranslucentSortPriority=function()end}end)
local map={pawn={}}
local model={id='WorldHuman'}
assert(m.load_pencil(map,model) and model.lines[1][4]==18)
model.lines[2]={1,2,3,4};model.dirty=true;model.append_from=2
m.save_pencil(model)
assert(archive.sheets.WorldHuman=='00100a00a012001002003004' and not model.dirty)
local reopened={id='WorldHuman',asset=function()return {}end}
m.restore_pencil(map,reopened);m.restore_pencil(map,reopened)
assert(#reopened.lines==2 and reopened.lines[2][4]==4 and draws==2 and layers==0 and reopened.diffuse==rt and reopened.prints==1)
local redraw
for i=1,100 do local k,f=debug.getupvalue(m.pencil,i);if k=='redraw' then redraw=f;break end end
assert(redraw)
reopened.lines[3]={5,7,9,13}
redraw(map,reopened,3)
assert(draws==3 and reopened.prints==1)
reopened.lines={}
redraw(map,reopened)
assert(draws==3 and reopened.prints==2 and reopened.diffuse==rt)
reopened.resources={}
reopened.lines={{3,7,9,13},{14,15,16,17}}
redraw(map,reopened)
assert(reopened.resources.InkMask==reopened.ink_mask and reopened.ink_mask.lines==2 and mask_draws==2 and stamps==1)
reopened.lines[3]={18,19,20,21}
redraw(map,reopened,3)
assert(reopened.ink_mask.lines==3 and mask_draws==3 and draws==4)
reopened.lines={reopened.lines[2]}
redraw(map,reopened)
assert(reopened.ink_mask.lines==1 and stamps==2)
reopened.lines={};redraw(map,reopened)
assert(reopened.ink_mask.lines==0 and stamps==2)
model.lines={};model.dirty=true;m.save_pencil(model)
assert(archive.sheets.WorldHuman=='')
model.dirty=true;model.lines={{4,3,2,1}}
archive.epoch=-1
m.save_pencil(model);assert(archive.sheets.WorldHuman=='' and model.dirty)
assert(not m.load_pencil(map,model) and #model.lines==0 and not model.dirty)
archive.epoch=3;archive.sheets={WorldHuman='600360000000'}
assert(m.load_pencil(map,model) and model.lines[1][1]==1536 and model.lines[1][2]==864)
archive.epoch=4;archive.sheets={};archive.selected=4
assert(m.load_pencil(map,model) and #model.lines==0 and model.ink_color==4)
for color=0,5 do for pressure=0,7 do
    model.lines={{1536,864,1536,864,color,pressure}}
    model.dirty=true;m.save_pencil(model)
    assert(#archive.sheets.WorldHuman==12)
    archive.epoch=archive.epoch+1
    assert(m.load_pencil(map,model))
    local l=model.lines[1]
    assert(l[1]==1536 and l[2]==864 and l[3]==1536 and l[4]==864 and l[5]==color and l[6]==pressure)
end end
local retained=archive.sheets.WorldHuman
local calls=0
model.commit_ink=function(m,g,append,data)
    assert(m==model and g==archive.epoch and append and #data==12)
    calls=calls+1
    return false
end
model.append_from=1;model.dirty=true
m.save_pencil(model)
assert(calls==1 and model.dirty and archive.sheets.WorldHuman==retained)
model.commit_ink=nil;model.append_from=nil
model.lines={}
for i=1,15999 do model.lines[i]={1,2,3,4,i%6} end
local changed
model.lines,changed=P.contact(model.lines,400,40,false,{300,40},4)
assert(changed and #model.lines==16000 and model.lines[16000][5]==4)
model.lines,changed=P.contact(model.lines,600,100,false,nil,1);assert(not changed)
model.dirty=true;m.save_pencil(model);assert(#archive.sheets.WorldHuman==192000)
archive.epoch=archive.epoch+1
assert(m.load_pencil(map,model) and #model.lines==16000 and model.lines[16000][5]==4)
archive.epoch=5;archive.sheets={WorldHuman='fff000000000'}
assert(not m.load_pencil(map,model) and not model.dirty)
""")
print('PASS: snapshot transitions, append, full erasure, bounds and stale pencil guard')
