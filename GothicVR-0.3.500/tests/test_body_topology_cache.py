from pathlib import Path
from lupa import LuaRuntime


source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf8")
start = source.index("function pickup.world_actors(")
end = source.index("function pickup.body_socket(body,name)", start)
lua = LuaRuntime()
lua.execute("""
    local zero={x=0,y=0,z=0}
    state={ticks=0}
    live=function(x) return x~=nil end
    diagnostic_vec=function(v) return v end
    Core={distance=function(a,b) return math.abs(a.x-b.x) end}
    world={}
    local level={get_outer=function() return world end}
    pawn={get_outer=function() return level end,K2_GetActorLocation=function() return zero end}
    pickup={segments={{'pelvis','arm',3},{'arm','hand',3}}}
    local count=0
    function actor(asset,x)
        local mesh={SkeletalMesh=asset,x=x}
        mesh.GetNumBones=function()return asset.count or 3 end
        mesh.GetBoneIndex=function(_,name) count=count+1;return asset.has[name] and 1 or -1 end
        mesh.GetSocketLocation=function() return {x=mesh.x,y=0,z=0} end
        return {get_outer=function()return level end,Mesh=mesh,RootComponent={},K2_GetActorLocation=function()return zero end}
    end
    bone_queries=function()return count end
    human={has={pelvis=true,arm=true,hand=true,hand_l=true,hand_r=true}}
    other={has={pelvis=true,arm=true}}
    a=actor(human,40);b=actor(human,70);actors={a,b}
    local statics={GetAllActorsOfClass=function(_,owner,cls,out) assert(owner==pawn); out.result=actors end}
    uevr={api={find_uobject=function(_,s) return {get_class_default_object=function()return statics end} end}}
""")
lua.execute(source[start:end])
lua.execute(source[source.index("function pickup.animal_sweep_bounds("):source.index("function pickup.body_hit(")])
lua.execute("""
    local first=pickup.near_bodies(pawn)
    assert(#first==2 and first[1].parts==first[2].parts and #first[1].parts==2)
    state.ticks=1;b.RootComponent=nil;assert(#pickup.near_bodies(pawn)==1);b.RootComponent={}
    local built=bone_queries()
    state.ticks=12;a.Mesh.x=320
    local moved=pickup.near_bodies(pawn)
    assert(#moved==1 and moved[1].actor==b and bone_queries()==built)
    state.ticks=24;a.Mesh=actor(other,40).Mesh
    local changed=pickup.near_bodies(pawn)
    assert(#changed==2 and #changed[1].parts==1 and bone_queries()>built)
    state.ticks=36;actors={a};pickup.near_bodies(pawn)
    assert(pickup.body_cache.topology[human]==nil)
    local old=bone_queries()
    state.ticks=48;world={};pickup.near_bodies(pawn)
    assert(bone_queries()>old) -- a level reload cannot reuse the outgoing world's cache
    state.ticks=60;other.has.hand=true;other.count=4
    assert(#pickup.near_bodies(pawn)[1].parts==2)
    state.ticks=72;other.count=0;assert(#pickup.near_bodies(pawn)==0)
    state.ticks=84;other.count=3;other.has.hand=false;assert(#pickup.near_bodies(pawn)[1].parts==1)
    state.ticks=204;other.has.hand=true;assert(#pickup.near_bodies(pawn)[1].parts==2)
    a.Mesh=actor(human,500).Mesh
    local body_x=30
    function a:GetActorBounds(_,center,extent)
        center.result={x=body_x,y=0,z=0};extent.result={x=40,y=30,z=40}
    end
    pickup.runtime={UsesCreatureBladeCollision=function()return false end,UsesLooseBodyCollision=function()return true end,
        IsInteractionContact=function()return false end,IsCorpse=function()return false end}
    state.ticks=216
    assert(pickup.near_bodies(pawn)[1].loose)
    body_x=600;state.ticks=228
    assert(#pickup.near_bodies(pawn)==0)
""")
print("PASS: nearby actors share skeleton topology, positions refresh, mesh replacements, eviction and travel")
