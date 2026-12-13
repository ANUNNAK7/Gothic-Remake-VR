from pathlib import Path
from os.path import relpath

from lupa import LuaRuntime

build = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
lua.execute("package.path=test_scripts..';'..package.path")
lua.globals().Pause = lua.execute((build / 'scripts/gothic_pause_vr.lua').read_text(encoding='utf-8-sig'))
lua.globals().Settings = lua.execute((build / 'scripts/gothic_vr_settings.lua').read_text(encoding='utf-8-sig'))
lua.execute("""
local lang='ru-RU'
local localization=require('gothic_i18n');local now=100
local function widget(name)
    local w={name=name,children={}}
    function w:is_a(c)return c.name==self.name end
    function w:GetChildrenCount()return #self.children end
    function w:GetChildAt(i)return self.children[i+1] end
    function w:GetCachedGeometry()return {X=1280,Y=720}end
    function w:SetVisibility(v)self.vis=v end
    function w:SetStretch(v)assert(self.name=='ScaleBox' and v==2);self.stretch=v end
    function w:SetStretchDirection(v)assert(v==1);self.direction=v end
    function w:SetContent(child)
        assert(self.vis==3 and self.stretch==2 and self.direction==1)
        child.parent=self
        return {SetHorizontalAlignment=function(_,n)assert(n>=1 and n<=3)end,SetVerticalAlignment=function(_,n)assert(n==2)end}
    end
    function w:SetBrushColor(v)end
    function w:SetBackgroundColor(v)end
    function w:IsPressed()return self.pressed end
    function w:SetBrushFromTexture(t)self.texture=t end
    function w:SetColorAndOpacity(c)self.tint=c end
    function w:SetRenderScale(v)end
    function w:SetRenderTransformPivot(v)end
    function w:SetIsChecked(v)self.checked=v end
    function w:AddChildToCanvas(v)
        self.children[#self.children+1]=v;v.parent=self
        return {SetSize=function(s,p)s.size=p end,SetPosition=function(s,p)s.pos=p end,SetZOrder=function()end}
    end
    function w:RemoveFromParent()
        for i,c in ipairs(self.parent.children)do if c==self then table.remove(self.parent.children,i);return end end
    end
    return w
end
local bridge={SetSectionCaption=function(_,lbl,v)lbl.text=v end}
function bridge:MenuArt(k)return k end
function bridge:StyleCaption(label,size,tone)label.size=size;label.tone=tone end
local defs={GameplayStatics={SpawnObject=function(_,c)return widget(c.name)end},
    SlateBlueprintLibrary={GetLocalSize=function(_,g)return g end},
    KismetInternationalizationLibrary={GetCurrentLanguage=function()return lang end},
    GothicVRRecipeCards=bridge}
local api={}
function api:find_uobject(path)
    local name=path:match('%.([^%.]+)$')
    return {name=name,get_class_default_object=function()return defs[name]end}
end
StructObject={new=function()return {}end}
local cfg={enabled=true,height=5,hx=-73,body_turn_limit=65,distant_fires=true}
local fps={enabled=false}
local index=0
local apiProfile={get=function()return index~=0 and index or nil end,select=function(i)index=i end}
local writes,centers,refreshes=0,0,0
local base=164
local controls=Settings.new(cfg,fps,function()return apiProfile end,function()writes=writes+1 end,
    function()centers=centers+1 end,function()refreshes=refreshes+1 end,function()return base end)
local m=Pause.new(api,function(v)return v~=nil end,function()return controls end)
local host=widget('CanvasPanel')
local page={WidgetTree={RootWidget=host}}
local function packet(bits,target,axis)
    local g={wButtons=bits,sThumbRY=axis or 0}
    local owns=m.input(g,target)
    return g.wButtons,owns,g.sThumbRY
end
localization.refresh(api,now)
m.tick(page,.016)
assert(m.ready and m.panel.vis==1 and m.hint.vis==4)
assert(packet(4096,page)==4096);packet(0,page);assert(packet(128,page)==0);m.tick(page,.02)
assert(m.open and m.values[1].text:find('Индивидуальный',1,true) and writes==0 and index==0)
packet(0,page);packet(4096,page);packet(4096,page);m.tick(page,.02);assert(index==1)
local function row(d)packet(0,page,0);packet(0,page,d);m.tick(page,.016)end
row(-28000);assert(m.selected==2 and controls.value(2,true):find('169.0',1,true))
packet(0,page);packet(4096,page);m.tick(page,.016);assert(cfg.height==6)
cfg.hx=-33;cfg.distant_fires=false;fps.enabled=true
for i=1,5 do row(-28000)end
assert(m.selected==7);packet(0,page);packet(4096,page);m.tick(page,.016)
assert(cfg.height==5 and cfg.hx==-73 and not cfg.distant_fires and fps.enabled and index==1 and centers==1 and refreshes==1)
packet(8192,page,27000);m.tick(page,.016);assert(not m.open)
local b,o,y=packet(8192,page,27000);assert(b==0 and not o and y==0)
packet(0,page);assert(packet(8192,page)==8192)
m.tick(nil,.1);assert(not m.root and #host.children==0)
lang='en-US';now=now+1;localization.refresh(api,now);base=nil;m.tick(page,.1);packet(0,page);packet(128,page);m.tick(page,.1)
assert(m.rows[2].text:find('Eye height offset') and m.captions.title.text=='VR Settings')
for _,tag in ipairs({'de','pl','es','ru','en'}) do
    lang=tag;now=now+1;localization.refresh(api,now);m.tick(page,.2)
    assert(m.open and m.selected==1 and m.rows[1].text:find(controls.name(1,tag),1,true))
    assert(m.captions.title.text==require('gothic_i18n').text('pause_title',tag))
    for _,text in pairs(m.captions) do assert(text.parent.name=='ScaleBox') end
    for _,text in ipairs(m.rows) do assert(text.parent.name=='ScaleBox') end
end
index=5;controls.change(1,1);assert(index==1);controls.change(1,-1);assert(index==5)
m.close()
local meter={start=function(self)self.started=true end,tick=function(self)assert(self.started);return self.status or 'tracking',59.5,60 end}
cfg.seated=false;cfg.other_height=-8;cfg.seat_eye=66;cfg.arm_cm_l=0;cfg.arm_cm_r=0
controls=Settings.new(cfg,fps,function()return apiProfile end,function()writes=writes+1 end,
    function()end,function()end,function()end,nil,meter)
m.tick(page,.1,true)
m.entry.pressed=true;m.tick(page,.02,true);assert(m.open and #m.rows==12)
m.entry.pressed=false
packet(0,page);packet(4096,page);m.tick(page,.02,true)
assert(cfg.seated and cfg.height==-8 and cfg.other_height==5)
controls.change(2,1);controls.change(8,-1);assert(cfg.height==5 and cfg.other_height==-7)
controls.change(8,1);assert(cfg.height==-7)
for i=1,3 do row(-28000)end
packet(0,page);packet(4096,page);m.tick(page,.02,true);m.tick(page,.02,true)
assert(m.mode and cfg.arm_cm_l==0 and not m.done)
packet(0,page);packet(8192,page);m.tick(page,.02,true)
assert(not m.mode and m.open and cfg.arm_cm_l==0)
local before=writes
meter.status='ready'
packet(0,page);packet(4096,page);m.tick(page,.02,true);m.tick(page,.02,true)
assert(m.done and cfg.seat_eye==68 and cfg.height==-7 and writes==before+1)
for i=1,160 do m.tick(page,.02,true) end
assert(writes==before+1)
assert(not m.mode and m.open and cfg.arm_cm_l==59.5 and cfg.arm_cm_r==60)
controls.change(10,-1);assert(cfg.arm_cm_l==59 and cfg.arm_cm_r==60)
controls.change(7,1);assert(cfg.height==-8 and cfg.seat_eye==66 and cfg.other_height==5)
m.cancel.pressed=true;m.tick(page,.02,true);assert(not m.open)
m.tick(nil,.02,true);assert(not m.root and #host.children==0)
""")
print('PASS: open pause menu switches between five text languages, controls, profiles, absolute and offset eye heights, calibration-only reset and X release')
