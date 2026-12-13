from pathlib import Path
from lupa import LuaRuntime
vm=LuaRuntime()
module=(Path(__file__).resolve().parents[1]/'scripts/gothic_station_alchemy.lua').read_text(encoding='utf-8-sig')
vm.globals().mod=vm.execute(module)
vm.execute("""
local deco='/Game/Assets/Environment/General/Decoration/'
local function asset(path)
    return {get_full_name=function() return 'StaticMesh '..path..'.'..path:match('([^/]+)$') end}
end
local function component(path,hidden)
    local c={StaticMesh=path and asset(path),children={},bHiddenInGame=hidden or false}
    function c:is_a(k) return k=='static' and self.StaticMesh~=nil end
    function c:GetAttachParent() return self.parent end
    function c:GetAttachSocketName() return {to_string=function()return self.socket or 'None' end} end
    function c:SetHiddenInGame(v,children) assert(children==false);self.bHiddenInGame=v end
    function c:GetNumChildrenComponents() return #self.children end
    function c:GetChildComponent(i)return self.children[i+1] end
    return c
end
local function attach(p,c,socket)
    c.parent=p;c.socket=socket;p.children[#p.children+1]=c
end
local mesh=component()
local scene=component()
local pc={list={},K2_GetComponentsByClass=function(self) return self.list end}
local native=component(deco..'SM_AlchemySpoon')
local vr_spoon=component(deco..'SM_AlchemySpoon')
local vessel=component(deco..'SM_OldMetalPot_02')
local flask=component('/Game/Assets/Items/Misc/SM_ItMi_Alchemy_Flask')
local tablepot=component(deco..'SM_OldMetalPot_02')
local tablemesh=component()
tablemesh.SkeletalMesh=asset('/Game/Assets/Environment/General/Industry/SK_Alchemy_Table')
function tablemesh:GetBoneIndex(b) assert(b=='spoon');return 1 end
function tablemesh:IsBoneHiddenByName(b) assert(b=='spoon');return self.hidden or false end
function tablemesh:HideBoneByName(b,p) assert(b=='spoon' and p==0);self.hidden=true end
function tablemesh:UnHideBoneByName(b) assert(b=='spoon');self.hidden=false end
local stand={SM_AlchemySpoon=component(deco..'SM_AlchemySpoon',true)}
local s={live=function(x)return type(x)=='table' and not x.gone end,table_mesh=tablemesh,static_class='static',tool=flask,spoon_tool=vr_spoon}
local props=mod.new(s,{station=stand,pawn=pc,mesh=mesh})
pc.list={flask,vr_spoon,tablepot}
props:update(0)
assert(not tablemesh.hidden)
s.spoon_shown=true;props:update(.21)
assert(tablemesh.hidden and not tablepot.bHiddenInGame and not flask.bHiddenInGame)
attach(mesh,scene,'weapon_r');attach(scene,native);attach(scene,vessel)
attach(scene,vr_spoon)
props:update(.22);assert(not native.bHiddenInGame)
props:update(.43)
assert(native.bHiddenInGame and vessel.bHiddenInGame and not flask.bHiddenInGame)
assert(not vr_spoon.bHiddenInGame and props.hidden[vr_spoon]==nil)
native.bHiddenInGame=false
vessel.StaticMesh=asset('/Game/Assets/Items/Weapons/SM_Sword')
props:update(.65)
assert(native.bHiddenInGame and not vessel.bHiddenInGame)
props:reset(true)
assert(not native.bHiddenInGame and not tablemesh.hidden and stand.SM_AlchemySpoon.bHiddenInGame)
assert(not vr_spoon.bHiddenInGame)
local replacement=mod.new(s,{station=stand,pawn=pc,mesh=mesh})
replacement:update(1);replacement:reset(false)
assert(native.bHiddenInGame and tablemesh.hidden)
""")
print("PASS: late notify spoon and handheld vessel, integrated table and glasses preserved, mesh reuse, reset and world abandonment")

