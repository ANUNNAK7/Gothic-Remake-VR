"""Exercise reversible per-copy masks, including material sharing and travel."""
from pathlib import Path

from lupa import LuaRuntime

vm = LuaRuntime()
module = Path(__file__).resolve().parents[1] / 'scripts' / 'gothic_hero_sections.lua'
vm.globals().sections = vm.execute(module.read_text(encoding='utf-8'))
vm.execute("""
local asset={}
local function component()
    return {SkeletalMesh=asset,hidden={},calls=0,
        IsMaterialSectionShown=function(self,slot,lod) return not self.hidden[lod*8+slot] end,
        ShowMaterialSection=function(self,slot,section,show,lod)
            assert(section==-1)
            self.calls=self.calls+1
            self.hidden[lod*8+slot]=not show
            if self.fail and not show then error('test rollback') end
        end}
end
local m={asset=asset,world={},pawn={},source=component(),body=component(),head_shadow=component()}
function m.source:GetNumLODs() return 2 end
function m.source:GetNumMaterials() return 5 end
for _,k in ipairs({'left_sleeve','right_sleeve','left_hand','right_hand'}) do m[k]=component() end
local p={asset_ref=asset,proof='render_bone_map',material_space='resolved_lod_slot',
    num_lods=2,num_materials=5,bones={{name='root'},{name='head',parent='root'},
        {name='upperarm_l',parent='root'},{name='hand_l',parent='upperarm_l'},
        {name='upperarm_r',parent='root'},{name='hand_r',parent='upperarm_r'}},lods={}}
for i=1,2 do
    p.lods[i]={id=i-1,section_count=6,sections={
        {index=0,material=0,bones={'head'},triangles=20},
        {index=1,material=1,bones={'head'},triangles=4},
        {index=2,material=1,bones={'hand_l','hand_r'},triangles=12},
        {index=3,material=2,bones={'upperarm_r'},triangles=8},
        {index=4,material=3,bones={'upperarm_l'},triangles=9},
        {index=5,material=4,bones={},triangles=1}}}
end
assert(not sections.can_apply(m,{slot_names={'Head'}}))
p.lods[2].section_count=7;assert(not sections.can_apply(m,p));p.lods[2].section_count=6
p.asset_ref={};assert(not sections.can_apply(m,p));p.asset_ref=asset
local saved=m.left_hand;m.left_hand=m.source;assert(not sections.can_apply(m,p));m.left_hand=saved
m.left_hand.hidden[0]=true
local ok,r=sections.apply(m,p);assert(ok and r.masks==19)
assert(r.triangles_by_lod[1]==111 and r.triangles_by_lod[2]==131)
assert(m.left_sleeve.hidden[2] and not m.left_sleeve.hidden[3])
assert(m.right_sleeve.hidden[3] and not m.right_sleeve.hidden[2])
assert(not m.right_hand.hidden[1] and not m.right_hand.hidden[4])
assert(m.source.calls==0 and m.body.calls==0 and m.head_shadow.calls==0)
assert(sections.restore(m) and m.left_hand.hidden[0] and not m.left_hand.hidden[8])
m.right_hand.fail=true;assert(not sections.apply(m,p));m.right_hand.fail=false
assert(not m.left_hand.hidden[2] and not m.right_hand.hidden[0])
assert(sections.apply(m,p))
local count=m.left_hand.calls
assert(sections.restore({world={},pawn={}}) and count==m.left_hand.calls)
""")
print("Hero section masks: shared slots, hierarchy, LODs, rollback and travel OK")
