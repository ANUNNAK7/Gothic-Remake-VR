"""Only current previews may be published. Death unbinds before camera setup."""
from pathlib import Path
from lupa.lua54 import LuaRuntime

root=Path(__file__).resolve().parents[1]
src=(root/'scripts/gothic_vr.lua').read_text('utf8')
sync=src[src.index('function pickup.sync_embedded_models('):src.index('function pickup.hero_components(')]
vm=LuaRuntime()
vm.execute("""
local writes=0
local values={}
local r=setmetatable({},{__newindex=function(_,k,v) values[k]=v;writes=writes+1 end})
local body,left,right,lh,rh={},{},{},{},{}
stable_body={ready=true,obj=body}
arm_preview={model=left};right_arm_preview={model=right}
rig={clone=lh,right_driver={obj=rh},owned={}}
for _,o in ipairs({body,left,right,lh,rh}) do rig.owned[o]={} end
pickup={}
function live(v) return v and not v.dead end
"""+sync+"""
pickup.sync_embedded_models(r)
assert(values.EmbeddedBody==body and values.EmbeddedLeftArm==left and values.EmbeddedRightArm==right)
assert(values.EmbeddedLeftHand==lh and values.EmbeddedRightHand==rh)
for i=1,180 do pickup.sync_embedded_models(r) end
assert(writes==5)
-- Removed, same address still visible to UEVR. Other arm pending destruction.
rig.owned[left]=nil;right.dead=true;rig.clone=nil
pickup.sync_embedded_models(r)
assert(not values.EmbeddedLeftArm and not values.EmbeddedRightArm and not values.EmbeddedLeftHand)
assert(values.EmbeddedBody==body and values.EmbeddedRightHand==rh)
pickup.sync_embedded_models(r,true)
assert(not next(values))
rig.owned={};rig.right_driver=nil
pickup.sync_embedded_models(r);assert(not next(values))
-- Same controller after recovery, new owned previews.
stable_body.obj={};rig.owned[stable_body.obj]={};rig.clone={};rig.owned[rig.clone]={}
pickup.sync_embedded_models(r)
assert(values.EmbeddedBody==stable_body.obj and values.EmbeddedLeftHand==rig.clone)
assert(not values.EmbeddedRightHand and not values.EmbeddedLeftArm)
""")
branch=src.split('state.death_hidden.confirmed=true',1)[1].split('pcall(Core.begin_death_view',1)[0]
assert 'pickup.runtime_pawn==player and live(pickup.runtime)' in branch
assert 'pcall(pickup.sync_embedded_models,pickup.runtime,true)' in branch
print('PASS: confirmed death, pending arm destruction, tracking loss, unchanged frames, same-owner recovery')

