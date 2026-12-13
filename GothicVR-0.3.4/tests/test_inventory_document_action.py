"""Exercise the production queue closure after the personal grid accepted the row."""
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf8")
start = source.index("menu_pointer.player_inventory=require('gothic_inventory_actions')")
end = source.index("package.loaded['gothic_target_label']", start)
lua = LuaRuntime()
lua.execute("""
local queue
package.loaded.gothic_inventory_actions={new=function(_,_,q) queue=q end}
local uevr={api={}};local function live(o)return o~=nil end
local menu_pointer,Core={},{}
local pawn,page,row={},{},{m_InventoryType=1}
local state={session_pawn=pawn}
local cls={get_full_name=function()return 'ASClass /Script/Angelscript.ItWr_Book_Arcanum' end}
local id=934;local sent=0;local viewed=0
local bridge={GetVRExtraRow=function()return nil end}
local rt={GetVRDocumentDefinition=function(_,e,i) assert(e==row and i==934);return cls end,GetVRDocumentRowId=function(_,p,r,i) assert(p==page and r==row and i==5);return id end,
 QueueVRInventoryAction=function(_,p,r,i,drop)assert(p==page and r==row and i==5);sent=sent+1;return true end}
local pickup={runtime=rt,inventory_bridge=function()return bridge end}
function Core.take_inventory_document(h,d,e,i,p,r)
 assert(h==pawn and d==cls and e==row and i==934 and p==page and r==rt)
 viewed=viewed+1;return true
end
""" + source[start:end] + """
local accepted,receipt,route=queue(page,row,5,false)
assert(accepted and not receipt and route=='document_taken' and viewed==1 and sent==0)
accepted,receipt=queue(page,row,5,true);assert(accepted and receipt==rt and viewed==1 and sent==1)
id=-1;accepted,receipt=queue(page,row,5,false);assert(accepted and receipt==rt and viewed==1 and sent==2)
id=934;Core.take_inventory_document=function()return false end
accepted,receipt=queue(page,row,5,false);assert(accepted and receipt==rt and sent==3)
""")
print("PASS: confirmed document receives the real row and bag ID; ordinary use and drop dispatch once")
