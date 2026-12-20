"""Only typed, live classes with an exact package may bypass the legacy finder."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

src=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text('utf8')
vm=LuaRuntime()
vm.execute('pickup={};function live(v)return v and v.alive end')
vm.execute(src[src.index('function pickup.generated_class('):src.index('function pickup.ember_asset(')])
vm.execute("""
local path='/Game/UI/W_Demo.W_Demo_C'
local n=0
local cls={alive=true,get_full_name=function()return 'WidgetBlueprintGeneratedClass '..path..string.char(0) end}
local obj={get_class=function()return cls end}
pickup.cooked_resource=function(name,full)
    assert(name=='W_Demo_C' and full=='/Game/UI/W_Demo.Default__W_Demo_C')
    n=n+1;return obj
end
assert(pickup.generated_class(path,true)==cls and pickup.generated_class(path,true)==cls and n==1)
assert(not pickup.generated_class(path,false) and n==2)
cls.alive=false;assert(not pickup.generated_class(path,true) and n==3)
cls={alive=true,get_full_name=function()return 'WidgetBlueprintGeneratedClass /Game/Other.W_Demo_C' end}
assert(not pickup.generated_class(path,true))
obj.get_class=nil;assert(not pickup.generated_class(path,true))
assert(not pickup.generated_class('/Game/F.Bad',true))
local fallback,requested=0,0
uevr={api={find_uobject=function(_,full) fallback=fallback+1;return nil end}}
local bridge={alive=true}
pickup.class_resolver=bridge
function bridge:GetVRResidentClassDescriptor(k) assert(k==path);requested=requested+1 end
assert(not pickup.resident_class(path,true) and requested==1 and fallback==0)
cls={alive=true,get_full_name=function()return 'WidgetBlueprintGeneratedClass '..path end}
function bridge:GetVRResidentClassDescriptor(k)
    requested=requested+1;return {alive=true,get_class=function()return cls end}
end
assert(pickup.resident_class(path,true)==cls and pickup.resident_class(path,true)==cls and requested==2)
cls.alive=false
assert(not pickup.resident_class(path,true) and requested==3 and fallback==1)
""")
print('PASS: cached UClass, stale handle, full path, wrong class and missing reflection')
