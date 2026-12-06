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
