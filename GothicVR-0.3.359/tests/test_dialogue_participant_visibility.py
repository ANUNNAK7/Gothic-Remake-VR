from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().flow = vm.execute((root / "scripts/gothic_conversation.lua").read_text("utf-8"))
vm.execute("""
local presets={}
for i=0,7 do presets[#presets+1]={HideMode=i} end
local scans=0
local cls={get_objects_matching=function(_,defaults)
    assert(defaults);scans=scans+1;return presets
end}
local api={find_uobject=function(_,name)
    assert(name=='Class /Script/G1R.ConversationCameraPresetBase');return cls
end}
local m=flow.new(api,function(obj)return obj and not obj.expired end)
local world={}
m.prepare_shots(world,false)
local body={[1]=true,[2]=true,[5]=true,[6]=true}
for i=0,7 do assert(presets[i+1].HideMode==(body[i] and 0 or i)) end
for i=1,120 do m.prepare_shots(world,false) end
assert(scans==1)
local late={HideMode=2};table.insert(presets,late)
m.prepare_shots(world,true)
assert(late.HideMode==0 and scans==2)
for i=1,120 do m.prepare_shots(world,true) end
assert(scans==2)
presets[2].HideMode=4 -- an external edit owns this value
late.expired=true
m.restore_shots()
assert(late.HideMode==0 and presets[2].HideMode==4)
for i=2,7 do assert(presets[i+1].HideMode==i) end
""")
print("PASS: dialogue shots keep both participants, preserve weapon modes and restore original presets")
