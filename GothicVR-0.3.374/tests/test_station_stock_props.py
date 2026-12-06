from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_station_tools.lua').read_text(encoding='utf-8-sig')
def between(first,last):
    return source[source.index(first):source.index(last,source.index(first))]
vm=LuaRuntime()
vm.execute(between('local function short_name','function M.classify')+
           between('local function remember','local function property')+
           between('local function hide','local function prepare')+"""
local function mesh(name)
    return {get_full_name=function()return 'StaticMesh /Game/Test/'..name..'.'..name end}
end
local function comp(asset,skel)
    local result={children={},bVisible=true,hidden=false}
    if skel then result.SkeletalMesh=mesh(asset) elseif asset then result.StaticMesh=mesh(asset) end
    function result:is_a(cls) return cls=='static' and self.StaticMesh~=nil or cls=='skel' and self.SkeletalMesh~=nil end
    function result:GetNumChildrenComponents()return #self.children end
    function result:GetChildComponent(i)return self.children[i+1] end
    function result:SetVisibility(v,p)assert(p==false);self.bVisible=v end
    function result:GetBoneIndex(b)return b=='pan' and 1 or -1 end
    function result:IsBoneHiddenByName(b)assert(b=='pan');return self.hidden end
    function result:HideBoneByName(b,p)assert(b=='pan' and p==0);self.hidden=true end
    return result
end
local visual=comp('SM_Cauldron_Coop')
local grip=comp()
local notify=comp('SM_ItMi_Coop')
local pawn={K2_GetComponentsByClass=function()return {notify,visual} end}
local ctx={mesh=grip,pawn=pawn}
local state={live=function(x)return type(x)=='table' end,tool=visual,kind='pot',known={},originals={},
    leases={},attached=false,static_class='static',skel_class='skel'}
scan(state,ctx,true)
assert(#state.originals==1 and state.originals[1].obj==notify)
hide(state,state.originals[1]);assert(notify.bVisible)
state.attached=true;visual.bVisible=false
hide(state,state.originals[1]);assert(notify.bVisible)
visual.bVisible=true
hide(state,state.originals[1]);assert(not notify.bVisible and visual.bVisible and #state.leases==1)
scan(state,ctx,true);assert(#state.originals==1)
local pan=comp('SK_ItMi_Stuff_Pan_01_ALL',true)
grip.children={pan,comp('SK_Unrelated_Stuff_Pan',true)}
state.kind='pan';state.tool=comp('SM_ItMi_Stuff_Pan_01')
scan(state,ctx,true);assert(#state.originals==2)
hide(state,state.originals[2]);assert(pan.hidden and pan.bVisible and not grip.children[2].hidden)
""")
print("PASS: cooked notify ladle + skeletal pan, late registration, own VR mesh excluded, shown grip required")
vm.execute(between('local function short_name','function M.classify')+
           between('local function remember','local function property')+"""
local function v(x,y,z) return {X=x,Y=y,Z=z} end
local function named(label) return {get_full_name=function() return label end} end
local skasset=named('SkeletalMesh /Game/Assets/Items/Misc/SK_ItMi_Stuff_Pan_01_ALL.SK_ItMi_Stuff_Pan_01_ALL')
local bp,ic,people,world={}, {}, {}, {}
local candidates,world_actors,characters={},{},{}
local snapshots=0
local class_skel={get_objects_matching=function() snapshots=snapshots+1; return candidates end}
local function actor(x,w)
    return {get_full_name=function()return 'Interactive_Pan /Game/Map.TestPan' end,
      K2_GetActorLocation=function()return v(x,0,60)end,world=w, is_a=function()return false end,
      GetComponentByClass=function(self)return {GetActorToInteract=function()return self.using end}end}
end
local hero=actor(0,world)
local km={TransformLocation=function(_,tr,p)return v(tr.X+p.X,tr.Y+p.Y,tr.Z+p.Z)end}
local function pan(o,x)
    local c={SkeletalMesh=skasset, GetOwner=function()return o end,GetBoneIndex=function()return 1 end,
      GetSocketLocation=function()return v(x,0,60)end,K2_GetComponentLocation=function()return v(0,-25,0)end,
      K2_GetComponentToWorld=function()return v(0,-25,0)end}
    o.K2_GetComponentsByClass=function()return {c}end
    return c
end
local left=v(1,0,60)
local ctx={pawn=hero,mesh={GetSocketLocation=function(_,n)return n=='hand_l' and left or v(80,0,60) end}}
local lib={GetGameState=function(_,o)return o.world end,
GetAllActorsOfClass=function(_,pawn,cls,out)out.result=cls==bp and world_actors or characters end}
uevr={api={find_uobject=function(_,name)
   if name:find('GameplayStatics') then return {get_class_default_object=function()return lib end}
   elseif name:find('InteractiveComponent') then return ic
   elseif name:find('GothicCharacter') then return people else return bp end
end}}
local function fresh()return {kind='pan',live=function(o)return type(o)=='table' end,known={},originals={},km=km,vec=v,skel_class=class_skel}end
local actual,other,stale=actor(0,world),actor(5,world),actor(0,{})
local ca,cb,cs=pan(actual,3),pan(other,4),pan(stale,1)
candidates={cs,ca}; local s=fresh()
recover_pan(s,ctx)
assert(s.pan_component==ca and s.pan_station==actual and s.originals[1].bone=='pan')
assert(s.anchor.x==0 and math.abs(s.anchor.y+26.75)<.01 and math.abs(s.anchor.z-18.77)<.01)
assert(s.station_source=='pan_bone_at_animated_hand' and snapshots==1)
recover_pan(s,ctx);assert(snapshots==1)
candidates={ca,cb};s=fresh();recover_pan(s,ctx);assert(not s.pan_component)
actual.using=other;candidates={ca};s=fresh();recover_pan(s,ctx);assert(not s.pan_component);actual.using=nil
local npc=actor(3,world)
npc.Mesh={GetAnimInstance=function()return {GetCurrentActiveMontage=function()return named('AnimMontage /Game/Man_CookPan.Man_CookPan')end}end,
GetSocketLocation=function()return v(4,0,60)end}
characters={npc};s=fresh();recover_pan(s,ctx);assert(not s.pan_component)
actual.using=hero;world_actors={actual};s=fresh();recover_pan(s,ctx);assert(s.pan_component==ca)
local function clip(label)
    return function()return {GetCurrentActiveMontage=function()return named('AnimMontage /Game/Test.'..label)end}end
end
ca.GetAnimInstance=clip('Object_Interact_Pan_Montage_AI')
s=fresh();recover_pan(s,ctx);assert(not s.pan_component)
actual.using=nil;characters={};ca.GetAnimInstance=clip('Object_Interact_Pan_Montage')
ca.GetSocketLocation=function()return v(-46,0,60)end
s=fresh();recover_pan(s,ctx);assert(s.pan_component==ca and s.station_source=='player_pan_montage')
world_actors={};characters={};candidates={};s=fresh();snapshots=0
for i=0,70 do s.now=i;recover_pan(s,ctx)end
assert(snapshots==3)
""")
print("PASS: remote level component and stable fire, original animated palms, same-world check, ambiguous/NPC-owned pans rejected, bounded fallback")
