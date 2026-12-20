from pathlib import Path

from lupa import LuaRuntime


source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
start = source.index("function pickup.grass_resources(pawn)")
end = source.index("local function update_contact(pawn,dt)", start)
runtime_source = (Path(__file__).resolve().parents[1] / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
assert "UPROPERTY(DefaultComponent) UTimelineComponent GrassDispatchSignal;" in runtime_source
assert 'GrassTickMarker.BindUFunction(GrassDispatchSignal, n"Stop");' in runtime_source
assert runtime_source.index("GrassDispatchWindow = true;") < runtime_source.index("GrassTickMarker.ExecuteIfBound();") < runtime_source.rindex("GrassDispatchWindow = false;")
lua = LuaRuntime()
lua.execute("""
    Core={profile_clock=os.clock};pickup={};contact={clock=0};pawn={};controller={};state={};live=function(obj) return obj~=nil end
    local marker={hook_ptr=function(_,pre,post)
        assert(pre==nil and type(post)=='function');hooks=(hooks or 0)+1;deliver=post
    end}
    signal={get_class=function() return {find_function=function(_,name)
        assert(name=='Stop');return marker end} end}
    runtime={Hero=pawn,GrassDispatchSignal=signal,GrassSignalReceipts=0}
    pickup.runtime=runtime
    local kinds={'ObjectProperty','StructProperty','StructProperty','BoolProperty'}
    fields={'Data','Origin','Forward','localVar'}
    local function prop(i)
        if not fields[i] then return end
        return {
            get_fname=function() return {to_string=function() return fields[i] end} end,
            get_next=function() return prop(i+1) end,
            get_class=function() return {get_name=function() return kinds[i] end} end,
            is_param=function() return i<=3 end
        }
    end
    local fn={
        get_child_properties=function() return prop(1) end,
        find_property=function(_,name) for i,n in ipairs(fields) do if n==name then return prop(i) end end end
    }
    local class={find_function=function(_,name) assert(name=='Launch Slice Grass Attack Raw');return fn end}
    local expected={}
    uevr={api={find_uobject=function(_,path)
        if path:find('BP_Gothic_Ninja_Controller',1,true) then return class end
        if path:find('BP_CustomWindInteractor',1,true) then return expected end
        return {get_class_default_object=function() return {GetActorOfClass=function(_,world,cls)
            assert(world==pawn and cls==class);lookups=(lookups or 0)+1;return controller
        end} end}
    end}}
    pickup.ember_asset=function(_,path)
        assert(path:find('/CutGrass/Interactors/',1,true));return {is_a=function(_,cls) return cls==expected end}
    end
""")
lua.execute(source[start:end])
lua.execute("""
    fields[3]='Unknown'
    assert(not pickup.grass_resources(pawn))
    fields[3]='Forward'
    assert(not pickup.grass_resources(pawn) and lookups==1)
    contact.clock=3
    local ok=pickup.grass_resources(pawn)
    assert(ok.controller==controller and ok.data and lookups==2)
    assert(pickup.grass_resources(pawn)==ok and lookups==2)
    assert(hooks==1)
    local calls=0
    runtime.GrassRequests=1;runtime.GrassData=ok.data;runtime.GrassController=controller
    runtime.CutLocation={X=97,Y=46,Z=24};runtime.CutDirection={X=.6,Y=.8,Z=0}
    controller.call=function(self,name,data,origin,forward)
        assert(self==controller and name=='Launch Slice Grass Attack Raw' and data==ok.data)
        assert(origin==runtime.CutLocation and forward==runtime.CutDirection)
        calls=calls+1
    end
    deliver(nil,signal);assert(calls==0) -- invoked outside native Tick
    runtime.GrassDispatchWindow=true
    deliver(nil,{});assert(calls==0 and runtime.GrassSignalReceipts==0)
    deliver(nil,signal);assert(calls==1 and runtime.GrassAcknowledged==1 and runtime.GrassSignalReceipts==1)
    local motion={x=6,y=8,z=0}
    assert(pickup.recent_grass_cut(ok,{X=100,Y=48,Z=26},motion))
    assert(not pickup.recent_grass_cut(ok,{X=160,Y=48,Z=26},motion))
    assert(not pickup.recent_grass_cut(ok,runtime.CutLocation,{x=-6,y=-8,z=0}))
    contact.clock=4.21;assert(not pickup.recent_grass_cut(ok,runtime.CutLocation,motion))
    deliver(nil,signal);assert(calls==1) -- duplicates do not repaint
    runtime.GrassRequests=2;state.loading=true;deliver(nil,signal);assert(calls==1)
    state.loading=false;runtime.GrassData={};deliver(nil,signal);assert(calls==1)
    runtime.GrassData=ok.data;runtime.GrassRequests=3
    controller.call=function() error('simulated Blueprint failure') end
    deliver(nil,signal);assert(runtime.GrassAcknowledged==1 and ok.status:find('Blueprint failure'))
    pawn={};controller={};local fresh=pickup.grass_resources(pawn)
    assert(fresh.controller==controller and lookups==3 and #fresh.cuts==0)
""")
print("PASS: one marker per function, native Tick delivery and acknowledgment, stale/duplicate rejection, asset and world caching")

lua.execute("""
    Core.relative=function(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end
    local function v(x,y,z) return {x=x,y=y,z=z} end
    local hero=v(0,0,50)
    local old={a=v(0,0,55),b=v(0,80,15),player=hero}
    local p,d=pickup.grass_edge_sample(old,v(10,0,55),v(20,80,15),hero,.025)
    assert(p and math.abs(p.x-9.1)<.001 and math.abs(p.y-65.6)<.001)
    assert(math.abs(d.x-18.2)<.001 and d.y==0)
    assert(not pickup.grass_edge_sample(old,v(10,0,55),v(10,80,15),v(10,0,50),.025))
    local high={a=v(0,0,155),b=v(0,80,115),player=hero}
    assert(not pickup.grass_edge_sample(high,v(10,0,155),v(20,80,115),hero,.025))
""")
