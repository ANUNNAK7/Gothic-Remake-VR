"""Cache rebuild boundaries and equivalence with a streamed level and distant meshes."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / "GothicVR-0.3.387"


def replay(build):
    source = (build / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core = lua.execute(source)
    lua.execute("""
        state={ticks=0}
        pickup={segments={{'pelvis','hand_l',3}}, is_pouch=function(a) return a.bag end}
        local world={}
        local level={get_outer=function() return world end}
        local function vec(x) return {X=x,Y=0,Z=0} end
        local zero=vec(0)
        pawn={get_outer=function() return level end,K2_GetActorLocation=function() return zero end}
        function live(o) return o~=nil and not o.invalid end
        function diagnostic_vec(v) copies=copies+1;return {x=v.X,y=v.Y,z=v.Z} end
        local function position(self) return self.pos end
        local function bones() return 16 end
        local function index() return 2 end
        local asset={}
        local function actor(i,x)
            local pos=vec(x)
            return {id=i,RootComponent={},pos=pos,K2_GetActorLocation=position,
                Mesh={SkeletalMesh=asset,GetNumBones=bones,GetBoneIndex=index,
                    GetSocketLocation=position,pos=pos,extent=zero}}
        end
        local items,npcs={},{}
        for i=1,512 do items[i]=actor(i,2000+i) end
        for i=1,128 do npcs[i]=actor(i,2000+i) end
        items[1].pos=vec(249.999);items[2].pos=vec(250)
        items[3].pos=zero;items[3].bag=true
        items[4].pos=zero;items[4].bHidden=true
        npcs[1]=actor(1,299.999);npcs[2]=actor(2,300)
        npcs[3]=actor(3,450);npcs[3].Mesh.pos=vec(299)
        npcs[4].Mesh.pos=vec(280);npcs[4].Mesh.extent=vec(1800)
        npcs[5]=actor(5,120);npcs[5].RootComponent=nil
        npcs[6]=actor(6,100);npcs[6].bHidden=true
        local statics={}
        function statics:GetAllActorsOfClass(_,cls,out)
            scans=scans+1
            out.result=cls==items and items or npcs
        end
        local lib={}
        function lib:GetComponentBounds(mesh,o,e)
            bounds=bounds+1
            o.result=mesh.pos;e.result=mesh.extent
        end
        pickup.actor_statics=statics; pickup.body_bounds_lib=lib
        uevr={api={find_uobject=function(_,name)
            return name:find('ItemVisualWorld',1,true) and items or npcs
        end}}
        function GothicVR_perf_event(key,n)
            assert(key=='items' and n==1 or key=='bodies' and n==3)
            events=events+1
        end
    """)
    lua.execute(source[source.index('function pickup.world_actors('):source.index('function pickup.body_socket(')])
    lua.execute(source[source.index('function pickup.near_items('):source.index('function pickup.push_near(')])
    return lua.execute("""
        return function(frames,record,hz)
            scans,copies,events,bounds=0,0,0,0
            for i=1,frames do
                state.ticks=state.ticks+(hz==1 and 1 or 20)
                local b=pickup.near_bodies(pawn)
                local it=pickup.near_items(pawn)
                if record then
                    assert(#b==3 and b[1].actor.id==1 and b[2].actor.id==3 and b[3].actor.id==4)
                    assert(#it==1 and it[1].id==1)
                    assert(b==pickup.near_bodies(pawn) and it==pickup.near_items(pawn))
                end
            end
            return scans,copies,events,bounds
        end
    """)


if __name__ == '__main__':
    new = replay(ROOT)(120, True, 1)
    assert new[:3] == (16, 16, 16), new
    if BASE.is_dir():
        old = replay(BASE)(120, True, 1)
        assert old[0] == new[0] and old[3] == new[3] and old[1] > new[1]
    print('PASS: identical IDs at distance cutoffs, hidden actors, bags, far roots, 12/20 tick rebuild intervals')
