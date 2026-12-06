from pathlib import Path
from lupa import LuaRuntime

lua = LuaRuntime()
path = Path(__file__).resolve().parents[1] / "scripts/gothic_station_cauldron.lua"
lua.globals().cauldron = lua.execute(path.read_text(encoding="utf-8-sig"))
lua.execute("""
local scene,people,calls={},{},0
local function v(x) return {X=x,Y=0,Z=0} end
local pawn={K2_GetActorLocation=function()return v(0)end}
local npc={K2_GetActorLocation=function()return v(70)end,is_a=function()return true end}
local clip={get_full_name=function()return 'NPC_Cauldron_Montage' end}
npc.Mesh={GetAnimInstance=function()return {GetCurrentActiveMontage=function()return clip end} end}
local lib={GetAllActorsOfClass=function(_,world,cls,out)
    assert(world==pawn);calls=calls+1;out.result=cls=='people' and people or scene
end}
uevr={api={find_uobject=function(_,path)
    if path:find('GameplayStatics') then return {get_class_default_object=function()return lib end} end
    return path:find('GothicCharacter') and 'people' or path
end}}
local function actor(pos,owner)
    return {SoupPlane={K2_GetComponentLocation=function()return v(pos) end},
        GetComponentByClass=function()return {GetActorToInteract=function()return owner end} end}
end
local s={now=0}
local ctx={live=function(x)return type(x)=='table' end,pawn=pawn,kind='pot'}
local mine,other=actor(100,nil),actor(50,npc)
scene={mine,other};people={pawn}
assert(cauldron.find(s,ctx)==mine);local count=calls
assert(cauldron.find(s,ctx)==mine and calls==count)
s.now=2;people={pawn,npc};assert(cauldron.find(s,ctx)==nil)
local mesh={GetOwner=function()return pawn end}
pawn.is_a=function()return true end
mine.SpoonMesh={GetAttachParent=function()return mesh end,GetOwner=function()return pawn end}
mine.GetComponentByClass=function()error('streamed interaction owner unavailable')end
s.now=4;assert(cauldron.find(s,ctx)==mine)
mine.SpoonMesh.GetAttachParent=function()return {GetOwner=function()return npc end} end
s.now=6;assert(cauldron.find(s,ctx)==nil)
mine.SpoonMesh=nil;people={pawn};scene={mine,actor(112,nil)}
s.now=8;assert(cauldron.find(s,ctx)==nil)
ctx.pawn={K2_GetActorLocation=pawn.K2_GetActorLocation};pawn=ctx.pawn;scene={}
assert(cauldron.find(s,ctx)==nil and s.cauldron_pawn==pawn)
""")
print("PASS cauldron world lookup, no collision, spoon attachment ownership, NPC, ambiguity, cooldown and reload")
