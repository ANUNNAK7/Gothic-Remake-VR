from pathlib import Path
from os.path import relpath
from lupa import LuaRuntime

root=Path(__file__).resolve().parents[1]
vm=LuaRuntime()
vm.globals().path=relpath(root/'scripts'/'?.lua')
vm.execute("""
package.path=path..';'..package.path
local A=require('gothic_inventory_actions').new({},function(o)return type(o)=='table'end,function()end)
local root1,root2={},{}
local function packet(bits,owner)
    local g={wButtons=bits};local b=A.buttons(g,owner);return g.wButtons,b
end
A.owner=root1;assert(packet(0,root1)==0)
assert(packet(4096,root1)==0 and A.pending and not A.pending.drop);A.pending=nil
assert(packet(4096,root1)==0 and not A.pending)
packet(0,root1);assert(packet(16384,root1)==0 and A.pending.drop);A.pending=nil
A.owner=nil;assert(packet(16384,nil)==0 and not A.pending)
assert(packet(0,nil)==0);assert(packet(4096,nil)==4096)
A.owner=root2;assert(packet(4096,root2)==0 and not A.pending)
packet(0,root2);assert(packet(4096,root2)==0 and A.pending.owner==root2)
-- The inventory selection that requested a stack picker cannot cancel it with the same held B.
uevr={params={vr={}}}
local pointer=require('gothic_menu_pointer')
pointer.widget=root1;pointer.widget_mounted=true;pointer.menu_kind='inventory';pointer.player_inventory=A
A.owner=root1;A.input_owner=root1;A.pending=nil
local function back(bits)
    local g={wButtons=bits}
    pointer.back(g);pointer.route_sticks(g,'inventory');return g.wButtons
end
back(0);assert(back(16384)==0 and A.pending.drop);A.pending=nil
A.owner=nil;A.quantity=root1
assert(back(16384)==0 and not A.pending)
assert(back(0)==0 and back(16384)==8192 and A.quantity_back)
A.quantity=nil;A.owner=root1
assert(back(16384)==0 and not A.pending)
assert(back(0)==0)
A.owner=nil;A.quantity=root1
assert(back(8192)==8192 and back(4096)==4096 and not A.pending)
-- A and B still work when RT has not been fully released after selecting a tile.
A.owner=root1;A.input_owner=root1;A.pending=nil
local hit={active=true,u=.42,v=.65};A.pointer=hit
packet(0,root1);A.buttons({wButtons=4096,bRightTrigger=255},root1)
assert(A.pending and not A.pending.drop and A.pending.pointer==hit);A.pending=nil
packet(0,root1);A.buttons({wButtons=16384,bRightTrigger=60},root1)
assert(A.pending and A.pending.drop);A.pending=nil
packet(0,root1);A.buttons({wButtons=4096,bLeftTrigger=255},root1)
assert(not A.pending)
packet(0,nil);assert(packet(16384,nil)==16384 and not A.pending)
-- Hand motion after the button edge must not change its item or substitute an empty tile.
local selected={m_IsEmpty=false,m_Amount=4}
local pointed={m_IsEmpty=false,m_Amount=2}
local grid={GetIsEnabled=function()return true end}
local view={TileView_Grid=grid,GetHoveredOrSelectedItem=function()return selected end,
    GetIndexForItem=function(_,row)return row==selected and 0 or 1 end,
    GetItemAt=function(_,i)return i==0 and selected or pointed end}
local page={TileView_Items=view,GetIsEnabled=function()return true end,
    GetInventoryOpenedState=function()return 0 end,IsWearableEquipmentMode=function()return false end}
local screen={W_Inventory_Main=page}
local accepted={}
local actions=require('gothic_inventory_actions').new({},function(w)return type(w)=='table'end,
    function(_,row,index,drop)accepted[#accepted+1]={row,index,drop};return true end)
local menu={widget=screen,widget_mounted=true,menu_kind='inventory',visible=function()return true end}
actions.screen=screen;actions.container=screen;actions.layout_due=10000
actions.owner=screen;actions.buttons({wButtons=0},screen)
actions.pointer=hit;actions.buttons({wButtons=4096,bRightTrigger=255},screen)
actions.pointer={active=true,u=0,v=0}
actions.hit_row=function(_,packet)assert(packet==hit);return pointed,true end
actions.tick(menu,{},os.clock())
assert(#accepted==1 and accepted[1][1]==pointed and accepted[1][2]==1 and not accepted[1][3])
actions.buttons({wButtons=0},screen);actions.buttons({wButtons=16384},screen)
actions.hit_row=function()return nil,true end
actions.tick(menu,{},os.clock());assert(#accepted==1)
actions.buttons({wButtons=0},screen);actions.pointer=nil;actions.buttons({wButtons=16384},screen)
actions.tick(menu,{},os.clock());assert(#accepted==2 and accepted[2][1]==selected and accepted[2][3])
local left={l=50,t=60,r=500,b=600};local right={l=720,t=50,r=1180,b=605}
local balance={l=530,t=510,r=680,b=620}
local x,y,k=A.layout('trade',1280,720,left,right,balance,{X=115,Y=48})
assert(x>left.r and x+115*k<right.l and y+48*k<balance.t)
-- Build106 collapses the inactive Buy/Sell tab; the offer remains on the right.
local empty={l=0,t=0,r=0,b=0}
x,y,k=A.layout('trade',1920,1200,left,empty,right,{X=196,Y=112})
assert(k==1 and x>left.r and x+196<right.l)
x,y,k=A.layout('trade',1920,1200,left,left,right,{X=196,Y=112})
assert(k==1 and x>left.r and x+196<right.l)
x,y,k=A.layout('inventory',1280,720,left,nil,nil,{X=180,Y=48})
assert(x>left.r and x+180*k<1280 and y+48*k<=left.b)
assert(not A.layout('trade',1280,720,left,{l=503,t=50,r=1000,b=600},nil,{X=115,Y=48}))
local L=require('gothic_i18n')
for _,lang in ipairs({'en','ru','de','pl','es'}) do
    assert(L.text('hint_inventory373',lang):match('A  .+\nB  .+'))
    local trade=L.text('hint_trade373',lang)
    assert(trade:match('RT  .+') and not trade:find('B  '))
end
""".replace("A  .+\nB  .+","A  .+\\nB  .+"))
print('PASS: inventory A/B ownership, neutral edge across modals, five-language hints and gap geometry')
