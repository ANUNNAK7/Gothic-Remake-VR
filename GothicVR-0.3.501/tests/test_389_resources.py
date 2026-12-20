"""Use the actual resource helper, with a stub for cooked path resolution."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

src=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text('utf8')
vm=LuaRuntime()
vm.execute("""
Core={profile_clock=os.clock};pickup={};calls=0;events={}
function live(obj) return obj and obj.valid~=false end
function GothicVR_perf_event(k,v) events[k]=v end
local kind='BlueprintGeneratedClass'
path='/Game/Test/Test.Test_C'
correct={get_full_name=function()return kind..' '..path..string.char(0) end}
wrong={get_full_name=function()return kind..' /Game/Other/Test.Test_C' end}
lib={Conv_StringToName=function(_,s)return s end,
 GetAsset=function(_,d)
    assert(d.PackageName..'.'..d.AssetName==path and d.PackagePath=='/Game/Test')
    assert(d.AssetClassPath.AssetName==kind and d.AssetClassPath.PackageName=='/Script/Engine')
    calls=calls+1;return value end}
StructObject={new=function()return {AssetClassPath={}} end}
uevr={api={find_uobject=function(_,name)
    assert(not name:find('/Game/'))
    return {get_class_default_object=function() return lib end}
end}}
""")
vm.execute(src[src.index('function pickup.cooked_resource('):src.index('function pickup.ember_asset(')])
vm.execute("""
local function lookup() return pickup.cooked_resource('BlueprintGeneratedClass',path,'cost') end
value=correct;assert(lookup()==correct and calls==1 and events.cost and not events.path_fallback)
assert(lookup()==correct and calls==2)
value=wrong;assert(not lookup() and events.path_fallback==1)
value=nil;assert(not lookup())
value=correct;value.valid=false;assert(not lookup())
lib.GetAsset=nil;assert(not lookup())
""")
print("PASS: exact cooked path, missing bindings, stale object and wrong package")
