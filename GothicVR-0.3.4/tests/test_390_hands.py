"""Exercise the Lua work that crosses the UEVR boundary, with fresh and stale inputs."""
from pathlib import Path
import runpy

from lupa.lua54 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / "GothicVR-0.3.389"
hands = runpy.run_path(str(ROOT / 'tests/test_388_hands.py'))['replay']


def setup(build):
    vm = LuaRuntime(unpack_returned_tuples=True)
    source = (build / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
    vm.globals().Core = vm.execute(source)
    vm.execute("""
        cfg={enabled=true}; state={ticks=0,grip_l=false,grip_r=false}
        wheel={}; dialogue_input={}; rig={actors={}}
        pickup={l={},r={},segments={},is_pouch=function()return false end}
        json={dump_file=function() end}
        function vec(x,y,z) return {X=x,Y=y,Z=z} end
        function engine_vec(...) vectors=vectors+1;return vec(...) end
        function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
        function live(o)
            if o then checks=checks+1;return not o.dead end
        end
        function clear()
            vectors,checks,queries,finds=0,0,0,0
        end
        clear()
        world={};level={get_outer=function()return world end}
        pawn={get_outer=function()return level end,K2_GetActorLocation=function()return vec(0,0,0) end}
        function find() finds=finds+1; return {} end
        uevr={api={find_uobject=find}}; StructObject={new=function(t) assert(not t.dead);return {} end}
    """)
    vm.execute(source[source.index('function pickup.world_actors('):source.index('function pickup.held_torch(')])
    vm.execute(source[source.index('function pickup.near_items('):source.index('function pickup.finger_contacts(')])
    return vm


def arms(build):
    vm = setup(build)
    return vm.execute("""
        local sides={'l','r'}
        local props={}
        local owners,enabled,impulses,points
        local x=0
        for i=1,8 do
            local actor={id=i}
            local component={Mobility=2}
            actor.RootComponent=component
            function actor:K2_GetActorLocation() return vec(i*3-11,4*i,1) end
            function actor:GetCollisionComponent() return component end
            function component:GetOwner() owners=owners+1;return actor end
            function component:GetCollisionEnabled() enabled=enabled+1;return i==8 and 0 or 3 end
            function component:IsSimulatingPhysics() return true end
            function component:AddImpulse(v)
                impulses=impulses+1
                if points then points[#points+1]=string.format('!%d %a %a %a',i,v.X,v.Y,v.Z) end
            end
            function component:GetClosestPointOnCollision(p,out)
                queries=queries+1
                assert(not self.dead and not self.AttachParent and i~=8 and not actor.bHidden)
                if points then points[#points+1]=string.format('%d %a %a %a',i,p.X,p.Y,p.Z) end
                out.result=actor:K2_GetActorLocation()
                return math.abs(p.X-out.result.X)+1
            end
            props[i]=actor
        end
        pickup.near_items=function()return props end
        return function(n,record)
            clear();owners,enabled,impulses=0,0,0;points=record and {} or nil
            for tick=1,n do
                state.ticks=state.ticks+1
                props[2].RootComponent.AttachParent=tick%3==0 and {} or nil
                props[3].bHidden=tick%4==0
                props[4].RootComponent.dead=tick%5==0
                props[5].dead=tick%6==0
                local previous=x
                x=tick%2==0 and -14.23 or 15.26
                for j,side in ipairs(sides) do
                    local pose={tick=state.ticks,source=pawn,points={
                        {x=x,y=0,z=.2*j},{x=x+.9,y=15,z=.7*j},{x=x+2.7,y=30,z=1.5*j}}}
                    pickup.push_arm(pawn,side,{contact_pose=pose},1/90)
                    pickup.push_near(pawn,{x=previous,y=0,z=1},{x=x,y=0,z=1},1/90,nil,false,side)
                end
            end
            return owners,enabled,vectors,checks,queries,impulses,points and table.concat(points,'|') or ''
        end
    """)


def character(build):
    vm = setup(build)
    return vm.execute("""
        local mesh,actor={},{get_full_name=function()return 'actor' end}
        local body={actor=actor,mesh=mesh,parts={{'a','b',3}},trace_supported=true}
        local bodies={body}
        local x,reads,hits,trace,previous,prior_time
        function mesh:GetSocketLocation(k)
            reads=reads+1;assert(not self.dead and not actor.dead)
            return vec(x,0,k=='a' and 0 or 30)
        end
        function mesh:K2_SphereTraceComponent(a,b,r,complex,_,_,loc,normal,bone,h)
            assert(not self.dead and not actor.dead)
            queries=queries+1
            if trace then trace[#trace+1]=string.format('%a %a %a %a',a.X,b.X,a.Y,b.Y) end
            if b.X<x or a.X>x then return false end
            h.Time=(x-a.X)/(b.X-a.X)
            h.Normal=vec(-1,0,0);h.ImpactPoint=vec(x,b.Y,14)
            return true
        end
        return function(n,record)
            clear();reads,hits=0,0;trace=record and {} or nil
            for tick=1,n do
                state.ticks=state.ticks+1
                x=176000+0.12*tick
                if tick%5==0 and body.trace_work then body.trace_work.hit_type.dead=true end
                for i=1,24 do
                    actor.dead=i==10; mesh.dead=i==11
                    local y=i%2==1 and i>2 and 100 or 1
                    local a,b={x=x-10,y=y,z=14},{x=x+i,y=y,z=14}
                    local hit,t=pickup.body_hit(bodies,a,b,1,1,true)
                    if previous then assert(previous.Time==prior_time) end
                    if hit then
                        assert(hit.exact and not actor.dead and not mesh.dead and t==10/(10+i))
                        previous,prior_time=hit.hit,t;hits=hits+1
                    end
                end
            end
            return finds,vectors,checks,reads,queries,hits,trace and table.concat(trace,'|') or ''
        end
    """)


def classes(build):
    return setup(build).execute("""
        local current={}
        pickup.actor_statics={GetAllActorsOfClass=function(_,_,cls,out)
            assert(not cls.dead);queries=queries+1;out.result={}
        end}
        pickup.body_bounds_lib={}
        uevr.api.find_uobject=function(_,name)
            local cls=find()
            current[name]=cls
            return cls
        end
        for i=1,120 do
            state.ticks=i
            if i==61 then for _,cls in pairs(current) do cls.dead=true end end
            if i==91 then
                world={}
                local before=finds
                pickup.near_bodies(pawn);pickup.near_items(pawn)
                assert(finds==before+2)
            end
            pickup.near_bodies(pawn);pickup.near_items(pawn)
        end
        return finds,queries
    """)


if __name__ == '__main__':
    new = classes(ROOT)
    assert new == (6,18), new
    if BASE.is_dir():
        assert classes(BASE) == (18,18)
        for scenario in ('free','wall','npc'):
            for hz in (30,45,90):
                a,b = [hands(build,scenario)(96,True,hz) for build in (BASE,ROOT)]
                assert a == b, (scenario,hz)
    for replay,compare_from in ((arms,4),(character,3)):
        new=replay(ROOT)(30,True)
        assert new[-2] > 0
        if BASE.is_dir():
            old=replay(BASE)(30,True)
            assert old[compare_from:] == new[compare_from:]
            assert old[0] > new[0] and old[1] > new[1]
            print(replay.__name__,old[:-1],'->',new[:-1])
    print("PASS: class replacement, level switch, both hands, moving item contacts and independent mesh hits")
