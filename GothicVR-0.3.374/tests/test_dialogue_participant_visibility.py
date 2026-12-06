from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
vm = LuaRuntime()
vm.globals().flow = vm.execute((root / "scripts/gothic_conversation.lua").read_text("utf-8"))
vm.execute("""
local world_class={}
local function object(o)
    o.is_a=function(self,c)return self.world==true and c==world_class end
    o.get_outer=function(self)return self.outer end
    return o
end
local world=object({world=true})
local presets={}
for i=0,7 do presets[#presets+1]=object({HideMode=i,channels=274}) end
local camera=object({outer=world,AlphaFadeRadius=.9,AlphaFadePercentage=80,HideCharacterAroundCameraExtent={x=45,y=45,z=20}})
local time=100
os.clock=function()return time end
local bridge={
    GetVRDialogueChannels=function(_,p)return p.channels end,
    SetVRDialogueChannels=function(_,p,v)p.channels=v end
}
local scans=0
local cls={get_objects_matching=function(_,defaults)
    assert(defaults);scans=scans+1;return presets
end}
local api={find_uobject=function(_,name)
    if name=='Class /Script/Engine.World' then return world_class end
    if name=='Class /Script/G1R.ConversationCameraPresetChoice' then
        return {get_objects_matching=function(_,defaults) assert(not defaults);return {camera} end}
    end
    assert(name=='Class /Script/G1R.ConversationCameraPresetBase');return cls
end}
local m=flow.new(api,function(obj)return obj and not obj.expired end,nil,nil,nil,function()return bridge end)
m.prepare_shots(world,false)
assert(camera.AlphaFadeRadius==0 and camera.AlphaFadePercentage==0 and camera.HideCharacterAroundCameraExtent.z==0)
for i=0,7 do assert(presets[i+1].HideMode==(i<=6 and 0 or i) and presets[i+1].channels==73) end
for i=1,120 do m.prepare_shots(world,false) end
assert(scans==1)
local late=object({HideMode=2,channels=155});table.insert(presets,late)
m.prepare_shots(world,true)
assert(late.HideMode==0 and late.channels==73 and scans==2)
for i=1,120 do m.prepare_shots(world,true) end
assert(scans==2)
local incoming=object({HideMode=3,channels=274});table.insert(presets,incoming)
time=time+2;m.prepare_shots(world,true)
assert(scans==3 and incoming.HideMode==0 and incoming.channels==73)
presets[2].HideMode=4 -- an external edit owns this value
late.expired=true
m.restore_shots()
assert(camera.AlphaFadeRadius==.9 and camera.AlphaFadePercentage==80 and camera.HideCharacterAroundCameraExtent.z==20)
assert(presets[1].channels==274 and incoming.HideMode==3 and incoming.channels==274)
assert(late.HideMode==0 and presets[2].HideMode==4)
for i=2,7 do assert(presets[i+1].HideMode==i) end
local instance=object({outer=world,HideMode=1,channels=274})
table.insert(presets,instance)
m.prepare_shots(world,true)
m.prepare_shots(object({world=true}),true)
m.restore_shots()
assert(instance.HideMode==0 and instance.channels==73 and camera.AlphaFadeRadius==0)
assert(incoming.HideMode==3 and incoming.channels==274)
""")
print("PASS: both roles and weapons kept visible, fixed world light channels, camera fade and settings restored")
