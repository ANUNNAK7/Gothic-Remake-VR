"""Execute pickup.contact_hand for both hands against an analytical wall and corner."""
from pathlib import Path
import sys

from lupa import LuaRuntime


def exercise(build, samples=None):
    source = (build / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
    vm = LuaRuntime()
    vm.globals().Core = vm.execute(source)
    if samples is not None:
        from time import perf_counter_ns
        vm.globals().timestamp = perf_counter_ns
        vm.globals().record = samples.append
    vm.execute("""
    function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
    function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
    function live(obj) return type(obj)=='table' end
    local zero=engine_vec(0,0,0)
    cfg={enabled=true};wheel={};dialogue_input={}; state={ticks=0,crossbow_input={}}
    pickup={l={},r={}}
    rig={actors={},anchors={}}
    allocations=0
    StructObject={new=function() allocations=allocations+1;return {} end}
    local mathlib={InverseTransformLocation=function(_,tr,p) return p end}
    uevr={api={find_uobject=function()return {get_class_default_object=function()return mathlib end}end}}
    pawn={K2_GetActorLocation=function()return zero end}
    anchor={K2_GetComponentToWorld=function()return {} end}
    driver={wrist='wrist',palm_index='index',palm_pinky='pinky'}
    obj={RelativeLocation=zero,GetSocketLocation=function(self,name)
        local z=name=='index' and 2 or name=='pinky' and -2 or 0
        return engine_vec(rawx+self.RelativeLocation.X,rawy+self.RelativeLocation.Y,z)
    end,K2_SetRelativeLocation=function(self,v)self.RelativeLocation=v end}
    rig.anchors[obj]=anchor
    pickup.near_bodies=function()return {} end
    pickup.body_hit=function()end;pickup.recall_body_surface=function()end
    pickup.push_near=function(_,_,point) last_push_x=point.x end
    hit_actor=function()return nil end
    pickup.world_sweep=function(_,_,a,b,r,_,hit)
        probes=probes+1
        local best,axis=2,nil
        for _,k in ipairs({'X','Y'}) do
            local start,finish=a[k],b[k]
            if (k~='X' or not wall_removed) and start>=0 and finish<=r+1e-9 then
                local t=start<=r+1e-9 and 0 or (r-start)/(finish-start)
                if t<best then best,axis=t,k end
            end
        end
        if not axis then return false,hit end
        hit.Time=best;hit.Normal=engine_vec(axis=='X' and 1 or 0,axis=='Y' and 1 or 0,0)
        hit.ImpactPoint=engine_vec(axis=='X' and 0 or a.X+(b.X-a.X)*best,
            axis=='Y' and 0 or a.Y+(b.Y-a.Y)*best,0)
        return true,hit
    end
    """)
    start = source.index("function pickup.contact_hand(")
    end = source.index("function pickup.end_pouch(", start)
    vm.execute(source[start:end])
    if samples is not None:
        vm.execute("""
        local contact=pickup.contact_hand
        pickup.contact_hand=function(pawn,side,driver,obj,dt)
            local start=timestamp()
            contact(pawn,side,driver,obj,dt)
            record((timestamp()-start)/1e6)
        end
        """)
    return vm.execute("""
    local penetration,slide_error,corner_error,release_error,edge_jump=0,0,0,0,0
    for _,side in ipairs({'l','r'}) do
        local function frame(x,y,dt)
            rawx,rawy=x,y;state.ticks=state.ticks+1;probes=0
            pickup.contact_hand(pawn,side,driver,obj,dt or 1/90)
            return x+obj.RelativeLocation.X,y+obj.RelativeLocation.Y
        end
        obj.RelativeLocation=engine_vec(0,0,0)
        frame(4,15)
        frame(-1,15)
        for i=1,80 do
            local _,y=frame(-1,15+i*.25)
            slide_error=math.max(slide_error,math.abs(y-(15+i*.25)))
        end
        frame(4,15)
        for i=1,152 do
            local x=frame(4-i*.5,15,i==146 and .12 or 1/90)
            penetration=math.max(penetration,2.2-x)
        end
        for i=1,80 do
            local _,y=frame(-72,15+i*.25)
            slide_error=math.max(slide_error,math.abs(y-(15+i*.25)))
        end
        for i=1,90 do
            local x,y=frame(-72,35-i*.5)
            corner_error=math.max(corner_error,2.2-x,2.2-y)
        end
        for i=1,152 do frame(-72+i*.5,-10+i*.2) end
        local x,y=frame(6,21)
        release_error=math.max(release_error,math.abs(x-6),math.abs(y-21))
        frame(206,21)
        assert(probes==0,'actual tracking jump should rebase without sweeping')
        frame(4,21)
        frame(-30,21)
        wall_removed=true
        local x=frame(-30,21)
        edge_jump=math.max(edge_jump,2.2-x)
        if x>-20 then assert(math.abs(last_push_x-x)<1e-6,'push only along resolved travel') end
        for i=1,10 do x=frame(-30,21) end
        assert(math.abs(x+30)<1e-6,'hand should reach tracking after release')
        wall_removed=false
    end
    return penetration,slide_error,corner_error,release_error,edge_jump,allocations
    """)


if __name__ == "__main__":
    build = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
    result = exercise(build)
    print("wall penetration, slide error, corner penetration, release error, edge release step (cm), reflected structs:", result)
    assert max(result[:4]) < 1e-6
    assert result[4] <= 350 / 90 + 1e-6
