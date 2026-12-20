from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf8')
l=LuaRuntime();l.execute(s)
l.execute("""pickup={l={},r={}}; live=function(o)return o~=nil end
function mesh(mat,overlay,level)
return {mat=mat,overlay=overlay,CustomPrimitiveData={Data={level}},GetNumMaterials=function()return 1 end,
GetMaterial=function(s)return s.mat end, SetMaterial=function(s,i,m)s.mat=m end,
get_class=function()return {find_function=function()return true end} end,
GetOverlayMaterial=function(s)return s.overlay end,SetOverlayMaterial=function(s,o)s.overlay=o end,
SetCustomPrimitiveDataFloat=function(s,i,v)s.CustomPrimitiveData.Data[i+1]=v end}
end""")
l.execute(s[s.index('function pickup.sync_appearance'):s.index('function pickup.contact_hand')])
l.execute("""local src,dst=mesh('sword','blood',.8),mesh('old',nil,0)
pickup.sync_appearance(src,dst)
assert(dst.mat=='sword' and dst.overlay=='blood' and dst.CustomPrimitiveData.Data[1]==.8)
src.overlay=nil;src.CustomPrimitiveData.Data[1]=0;pickup.sync_appearance(src,dst)
assert(dst.overlay==nil and dst.CustomPrimitiveData.Data[1]==0)""")
l.execute("""
local src,dst=mesh(),mesh()
local reads=0
function src:GetNumMaterials() return 99 end
src.list={};dst.list={}
for i=1,99 do src.list[i]=i;dst.list[i]=i end
dst.list[99]=false
function src:GetMaterials() return self.list end
dst.GetMaterials=src.GetMaterials
function src:GetMaterial(i) reads=reads+1;return self.list[i+1] end
dst.GetMaterial=src.GetMaterial
function dst:SetMaterial(i,v) self.list[i+1]=v end
pickup.sync_appearance(src,dst)
assert(dst.list[99]==99 and reads==2)
src.GetMaterials=function()return {} end
src.list[1]=nil
pickup.sync_appearance(src,dst)
assert(dst.list[1]==nil and reads>=200)
""")
l.execute("""
state={}; rig={source='blade',weapon=1,stopped_weapon=2,clone=6,right_driver={obj=7}}
stable_body={source='body',obj=3}; arm_preview={model=4}; right_arm_preview={model=5}
local counts={}; local previous_tick=-1
function pickup.sync_appearance(src,copy)
    assert(src==(copy<=2 and 'blade' or 'body'))
    assert(previous_tick~=state.ticks)
    previous_tick=state.ticks
    counts[copy]=(counts[copy] or 0)+1
end
for tick=1,36 do
    state.ticks=tick
    pickup.sync_next_appearance({})
end
for copy=1,7 do assert(counts[copy]==3) end
rig.clone=nil; rig.right_driver=nil
for tick=37,48 do state.ticks=tick;pickup.sync_next_appearance({}) end
assert(counts[6]==3 and counts[7]==3)
""")
