from pathlib import Path
from os.path import relpath

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime(unpack_returned_tuples=True)
vm.globals().test_scripts = relpath(Path(__file__).resolve().parents[1] / "scripts" / "?.lua")
vm.execute("package.path=test_scripts..';'..package.path")
vm.globals().Cards = vm.execute((root / 'scripts/gothic_recipe_cards.lua').read_text(encoding='utf-8'))
vm.execute("uevr={params={vr={}}}")
vm.globals().Pointer = vm.execute((root / 'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
vm.execute("""
local target_language='en'
require('gothic_i18n').language=function()return target_language end
local w,h=1800,1000
local wx,wy,scale,height=Cards.layout(w,h,.5,.6,3,4)
assert(wx>0 and wx+480*scale<w*.5 and wy>=0 and wy+height*scale<h)
-- Compare the top-left of the final canvas slot with the shipped 326 anchor.
local function old(w,h,u,v,k,p)
    return math.max(.37,math.min(.46,u-.085))*w-480*k,
        math.max(.04*h,math.min(h*.90-k*p,(v-.07)*h-k*p*.5))
end
local ox,oy=old(w,h,.5,.6,scale,height)
assert(ox-wx>=w*.04 and oy-wy>=h*.12)
for _,size in ipairs({{1280,720},{1920,1080},{1600,900},{1280,1024},{2048,1024},{2160,2160}}) do
    for _,corner in ipairs({{0,0},{1,1},{.5,.5},{.5,.6}}) do
        for _,ingredients in ipairs({0,1,4,8}) do
            local w,h=size[1],size[2]
            local x,y,k,p=Cards.layout(w,h,corner[1],corner[2],3,ingredients)
            assert(x>=.04*w-.001 and y>=.045*h-.001)
            assert(x+480*k<=.401*w and y+p*k<=.851*h)
            assert(y+(p-80)*k>=y and y+(p-6)*k<=h)
        end
    end
end
for _,n in ipairs({1,4,12}) do for i=1,n do
    local a,b=Cards.page(i,n)
    assert(i>=a and i<=b and a>=1 and b<=n and b-a<3)
end end
local function widget(kind)
    local m={kind=kind,opacity=1,children={},Brush={}}
    function m:is_a(c)return self.kind==c.name end
    function m:GetChildrenCount()return #self.children end
    function m:GetChildAt(i)return self.children[i+1] end
    function m:SetRenderOpacity(a)self.opacity=a end
    function m:GetRenderOpacity()return self.opacity end
    function m:SetVisibility(a)self.vis=a end
    function m:SetStretch(v)assert(self.kind=='ScaleBox' and v==2);self.stretch=v end
    function m:SetStretchDirection(v)assert(v==1);self.direction=v end
    function m:SetContent(c)
        assert(self.vis==3 and self.stretch==2 and self.direction==1);c.parent=self
        return {SetHorizontalAlignment=function(_,n)assert(n==1)end,SetVerticalAlignment=function(_,n)assert(n==2)end}
    end
    function m:SetBrushFromTexture(t)self.Brush.ResourceObject=t end
    function m:SetColorAndOpacity(c)self.color=c end
    function m:SetRenderTransformPivot()end
    function m:SetRenderScale(v)self.scale=v end
    function m:GetCachedGeometry()return self end
    function m:RemoveFromParent()
        for i,node in ipairs(self.parent.children) do
            if node==self then table.remove(self.parent.children,i);break end
        end
    end
    function m:AddChildToCanvas(c)
        table.insert(self.children,c);c.parent=self
        return {SetZOrder=function()end,SetSize=function(s,v)s.size=v end,SetPosition=function(s,v)s.pos=v end}
    end
    return m
end
local function valid(x) return type(x)=='table' end
local tex={}
local icons,recipes,ingredients={}, {}, {}
local bridge={}
function bridge:MenuArt(key)return {skin=key} end
function bridge:StyleCaption(label,size,tone)label.size=size;label.tone=tone end
function bridge:SetSectionCaption(label,caption) label.caption=caption end
function bridge:PaintRecipe(label,icon,recipe,chosen,q)
    table.insert(recipes,recipe);table.insert(icons,icon);return true
end
function bridge:PaintIngredient(label,icon,menu,data,index)
    table.insert(ingredients,index);table.insert(icons,icon);return true
end
local classes,api={},{}
function api:find_uobject(path)
    if not classes[path] then
        local n=path:match('%.([^%.]+)$')
        local def=n=='GameplayStatics' and {SpawnObject=function(_,c)return widget(c.name)end} or
            n=='SlateBlueprintLibrary' and {GetLocalSize=function()return {X=w,Y=h}end} or bridge
        classes[path]={name=n,get_class_default_object=function()return def end}
    end
    return classes[path]
end
StructObject={new=function()return {} end}
local host=widget('CanvasPanel')
local native=widget('Overlay');native.opacity=.7;host:AddChildToCanvas(native)
local list={}
local item={GetAvailableAmount=function()return 4 end}
local herb={GetAvailableAmount=function()return 8 end}
for i=1,5 do
    local required=i==1 and {item,herb} or {herb}
    list[i]={GetIngredients=function()return required end,IsCraftable=function()return true end,
        GetCraftableAmount=function()return 4 end}
end
local idx,quantity=1,2
local menu={m_RecipeUIData=list,GetCurrentRecipeUIData=function()return list[idx]end,
    GetCurrentRecipeIndex=function()return idx-1 end,GetCraftingQuantity=function()return quantity end}
function menu:SetCurrentRecipeUIData(chosen)
    for i,recipe in ipairs(list)do if recipe==chosen then idx=i;return end end
    error('unknown recipe')
end
function menu:SetCurrentRecipeIndex(zero)idx=zero+1 end
function menu:CanCraftMultipleItems()return true end
function menu:SetCraftingQuantity(n)quantity=n end
function menu:UpdateProductInventory(d)assert(d==list[idx]);self.product=d end
function menu:UpdateIngredientInventory(d)assert(d==list[idx]);self.requirements=d end
local root={W_CraftingMenu=menu,WidgetTree={RootWidget=host}}
local session={observed='ready',kind='pan'}
local mod=Cards.new(api,valid,function()return tex end)
Pointer.recipe_cards=mod
local function tick()mod.tick(root,{},session,.11)end
tick();assert(native.opacity==.7 and mod.status==nil and mod.layer.opacity==0)
for _,image in ipairs(icons)do image.Brush.ResourceObject=tex end
tick();assert(native.opacity==0 and mod.layer.opacity==1 and #recipes==3 and #ingredients==2)
local mx,my,mk,mp=Cards.layout(w,h,.5,.50,3,2)
assert(mod.card_slot.pos.X==mx and mod.card_slot.pos.Y==my and mod.cards.scale.X==mk)
assert(mod.footer_slot.pos.Y==mp-80 and my+(mod.footer_slot.pos.Y+mod.footer_slot.size.Y)*mk<=.851*h)
assert(mod.title.caption=='Ingredients' and mod.title.vis==3 and mod.rows.i2.data==herb)
for i=1,5 do tick() end
assert(#recipes==3 and #ingredients==2)
local replacement=widget('Overlay')
host.children[1]=replacement;tick();assert(replacement.opacity==0)
host.children[1]=native
for _,tag in ipairs({'de','pl','es','ru','en'}) do
    local old=#ingredients;target_language=tag;tick()
    assert(mod.title.caption==require('gothic_i18n').text('ingredients',tag))
    assert(mod.back.caption==require('gothic_i18n').text('recipe_back',tag))
    assert(mod.action.caption==require('gothic_i18n').text('cook',tag))
    assert(#ingredients==old+2 and mod.rows.i2.data==herb)
    for _,text in ipairs({mod.title,mod.stick,mod.back,mod.action,mod.rows.r0.text,mod.rows.i2.text}) do
        assert(text.parent.kind=='ScaleBox')
    end
end
assert(mod.rows.r0.selection.vis==3 and mod.rows.r1.selection.vis==1)
assert(mod.rows.r0.selection.Brush.ResourceObject.skin=='focus' and mod.heading.caption=='Frying pan' and mod.page.caption=='1 / 5')
-- The native widget receives no synthetic D-pad. Only the actual UI tick
-- can move the native selection. A quick stick pulse may end before a tick.
Pointer.widget=root;Pointer.menu_kind='crafting'
local cooks,backs=0,0
function bridge:ApplyRecipeInput(owner,pc,back)
    assert(owner==root and pc~=nil)
    if back then backs=backs+1 else cooks=cooks+1 end
    return true
end
local function packet(x,y,buttons)
    local g={sThumbRX=x,sThumbRY=y,sThumbLX=0,sThumbLY=0,wButtons=buttons,bLeftTrigger=0,bRightTrigger=0}
    Pointer.recipe_buttons(g,true);Pointer.input(g,true,false,true);Pointer.route_sticks(g,'crafting')
    assert(g.sThumbRX==0 and g.sThumbRY==0)
    return g.wButtons
end
assert(packet(0,0,0)==0 and native.opacity==0)
assert(packet(0,-25000,0)==0 and packet(0,0,0)==0 and idx==1)
mod.tick(root,{},session,.001,Pointer.nav_direction)
assert(idx==2 and mod.rows.r0.selection.vis==1 and mod.rows.r1.selection.vis==3)
assert(mod.rows.i2.box.vis==1 and mod.rows.i1.data==herb and menu.requirements==list[2])
assert(packet(0,0,0)==0)
assert(packet(25000,0,0)==0 and quantity==1)
mod.tick(root,{},session,.001,Pointer.nav_direction)
assert(mod.rows.r1.qty==2 and mod.rows.i1.qty==2)
mod.tick(root,{},session,.41,Pointer.nav_direction)
assert(mod.rows.r1.qty==3)
assert(packet(0,0,4096)==0 and packet(0,0,0)==0)
for i=1,16 do assert(packet(0,0,4096)==0) end
assert(packet(0,0,0)==0 and native.opacity==0)
assert(mod.action.caption=='Hold A to cook' and mod.fill.vis==1)
packet(0,0,4096);tick();assert(mod.action.caption=='A  Holding to cook…')
packet(0,0,0);tick();assert(mod.action.caption=='Hold A to cook')
assert(cooks==0)
packet(0,0,4096)
for i=1,16 do tick() end
assert(cooks==1 and backs==0)
packet(0,0,0)
packet(0,0,8192);packet(0,0,0);tick()
assert(cooks==1 and backs==1)
packet(0,0,8192);tick();tick();assert(backs==2)
Pointer.menu_kind=nil;assert(packet(0,0,8192)==0)
packet(0,0,0);Pointer.menu_kind='crafting'
packet(0,0,0)
root.Button_Craft={GetIsEnabled=function()return false end}
packet(0,0,4096);tick();tick();tick();tick();tick();packet(0,0,0)
assert(cooks==1)
root.Button_Craft=nil
local previous=quantity;quantity=5
packet(0,0,4096);tick();tick();tick();tick();tick();packet(0,0,0)
assert(cooks==1);quantity=previous
packet(0,0,4096);tick();idx=3;tick();tick();tick();tick();packet(0,0,0)
assert(cooks==1);idx=2
local active=true
root.W_CraftingProgressBar={
    Anim_Fill={GetStartTime=function()return .2 end,GetEndTime=function()return 1.2 end},
    IsAnimationPlaying=function()return active end,GetAnimationCurrentTime=function()return .7 end}
tick();assert(mod.action.caption=='A  Cooking…' and mod.fill.vis==3)
active=false;tick();assert(mod.action.caption=='Hold A to cook' and mod.fill.vis==1)
idx=5;tick();assert(recipes[#recipes]==list[5] and ingredients[#ingredients]==0)
session.observed='missing';tick();assert(native.opacity==.7 and #host.children==1)
session.observed='ready';session.kind='alchemy';tick();for _,image in ipairs(icons)do image.Brush.ResourceObject=tex end;tick();assert(mod.action.caption=='Hold A to brew')
local tr=require('gothic_i18n').text
for _,lang in ipairs({'en','ru','de','pl','es'}) do
    target_language=lang;active=false;tick()
    assert(mod.stick.caption==tr('recipe_stick',lang) and mod.action.caption==tr('brew',lang))
    packet(0,0,4096);tick();assert(mod.action.caption==tr('brew_hold',lang))
    active=true;tick();assert(mod.action.caption==tr('brewing',lang))
    packet(0,0,0)
end
mod.close(false)
assert(native.opacity==.7 and #host.children==1)
local pc={}
root.GetOwningPlayer=function()return pc end
root.m_TagStationType={TagName={to_string=function()return 'Action.Crafting.Cook.Pan' end}}
mod.tick(root,pc,nil,.5)
assert(mod.root==root and mod.session.kind=='pan')
for _,image in ipairs(icons)do image.Brush.ResourceObject=tex end
mod.tick(root,pc,nil,.11);assert(native.opacity==0)
mod.tick(nil,pc,nil,.11);assert(native.opacity==.7 and mod.widget_station==nil)
""")
print('PASS: selected recipes, ingredient rows, stock controls, asynchronous icon fallback, placement and restoration')
