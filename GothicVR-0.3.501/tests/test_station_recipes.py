from pathlib import Path
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.execute("uevr={params={vr={}},api={}};json={dump_file=function()end}")
vm.globals().M = vm.execute((root/'scripts/gothic_menu_pointer.lua').read_text(encoding='utf-8'))
vm.execute("""
local pc,pawn,clip,anim={},{},{},{}
local phase='Idle'
anim.Montage_GetCurrentSection=function()return {to_string=function()return phase end} end
local pot={kind='pot'};local lab={kind='alchemy'}
local widgets={}
uevr.api.find_uobject=function()return {get_objects_matching=function()return widgets end}end
local function recipe(id)
    return {get_full_name=function()return 'UIData '..id end,GetName=function()return id end}
end
local soup,elixir=recipe('soup'),recipe('elixir')
local current,tag=soup,'Action.Crafting.Cook.Cauldron'
local menu={m_RecipeUIData={soup},GetCurrentRecipeUIData=function()return current end,
    OnRecipesUpdated=function(s)s.refresh=(s.refresh or 0)+1 end,
    SetCurrentRecipeIndex=function(s,i)current=s.m_RecipeUIData[i+1] end}
local widget={get_full_name=function()return 'W_Crafting_Main_C Hero.Menu' end,GetOwningPlayer=function()return pc end,
    IsVisible=function()return true end,IsInViewport=function()return true end,W_CraftingMenu=menu,
    m_TagStationType={TagName={to_string=function()return tag end}}}
M.runtime=true;M.hmd=true
local requests=0
local runtime={QueueVRStationScreen=function(self,p,m,k)
    assert(p==pawn and m==clip);requests=requests+1;self.kind=k;self.StationScreenResult=1;return true end}
local function advance(s,n)
    for i=1,n do
        if i%3==0 then M.scan(pc) end
        M.recover_station(s,.1,pawn,clip,anim,runtime)
    end
end
M.bind_station(pot,pc);M.scan(pc);M.scan(pc)
phase='enterStation';advance(pot,25);assert(requests==0)
phase='Idle';advance(pot,30);assert(requests==1 and runtime.kind==1)
widgets={widget};M.candidates=nil;assert(M.scan(pc) and pot.observed=='ready')
advance(pot,30);assert(requests==1)
-- The next station initially sees the old cooking screen. A cannot craft soup.
M.bind_station(nil,pc);M.bind_station(lab,pc);assert(not M.scan(pc) and M.station_wrong)
local g={wButtons=0};M.input(g,true,false,true)
g.wButtons=4096;M.input(g,true,false,true);assert(g.wButtons==0)
M.scan(pc);advance(lab,20);assert(requests==2 and runtime.kind==2)
-- Native refresh changed both the station and its model; selected DTO still old.
tag='Action.Crafting.Alchemy';menu.m_RecipeUIData={elixir}
assert(M.scan(pc) and not M.station_wrong and current==elixir and menu.refresh==1)
M.scan(pc);advance(lab,20);assert(menu.refresh==1 and requests==2)
g.wButtons=0;M.input(g,true,false,true);g.wButtons=4096;M.input(g,true,false,true);assert(g.wButtons==4096)
-- User exits before a delayed repair; a subsequent station cannot run its request.
widgets={};M.bind_station(nil,pc);local nextPot={kind='pot'};M.bind_station(nextPot,pc)
M.scan(pc);M.scan(pc);g.wButtons=8192;M.input(g,true,false,true)
advance(nextPot,50);assert(requests==2 and nextPot.screen_exiting)
M.bind_station(nil,pc);advance(nextPot,20);assert(requests==2)
-- A genuine empty recipe list at a mounted station remains empty.
local empty={kind='pot'};M.bind_station(empty,pc);widgets={widget};tag='Space.Cauldron'
current=nil;menu.m_RecipeUIData={};assert(M.scan(pc) and empty.observed=='ready')
advance(empty,20);assert(requests==2 and menu.refresh==1)
""")
print('PASS: cauldron screen recovery, recipe ownership and selection, alchemy handoff, safe exit')
