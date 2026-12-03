"""Check the LOD0 material trial against the ordered 99-slot fingerprint from headset build 254."""
import hashlib
import json
import re
from pathlib import Path

from lupa import LuaRuntime

here = Path(__file__).resolve().parent
module = here / 'gothic_hero_material_trial.lua'
if not module.exists():
    module = here.parent / 'scripts' / module.name
source = module.read_text(encoding='utf-8-sig')
pairs = [json.loads('[' + row + ']') for row in re.findall(r'^    \{("MaterialInstanceConstant [^\n]+?)\},$', source, re.M)]
order = [int(n) for n in re.findall(r'\d+', source.split('local order={')[1].split('}')[0])]
stable = '\n'.join('|'.join(pairs[n - 1]) for n in order)
assert len(order) == 99
assert hashlib.sha256(stable.encode()).hexdigest() == '1d5ddc411289bab86c18f378b7b8214d66af808fabbfaca6c390f3f04a3addd5'
vm = LuaRuntime(unpack_returned_tuples=True)
G = vm.globals()
G.trial = vm.execute(source).new()
G.fixture = vm.table_from([vm.table_from(pairs[n-1]) for n in order])
vm.execute("""
local keys={'left_hand','right_hand','left_sleeve','right_sleeve'}
local asset={}
local function engine_material(name,parent)
    return {get_full_name=function() return name end,Parent=parent}
end
local p={slots={},num_materials=99,num_lods=6}
local mats={}
for i,pair in ipairs(fixture) do
    p.slots[i]={id=i-1,chain={'MaterialInstanceDynamic random',pair[1],pair[2]}}
    mats[i]=engine_material('MaterialInstanceDynamic random',engine_material(pair[1],engine_material(pair[2])))
end
local function component()
    local c={SkeletalMesh=asset,writes=0,lod=0,hidden={}}
    function c:GetPredictedLODLevel() return self.lod end
    function c:GetNumLODs() return 6 end
    function c:GetNumMaterials() return 99 end
    function c:GetMaterial(slot) return self.override or mats[slot+1] end
    function c:IsMaterialSectionShown(slot,lod) assert(lod==0);return not self.hidden[slot] end
    function c:ShowMaterialSection(slot,sec,show,lod)
        assert(sec==-1 and lod==0)
        self.writes=self.writes+1
        self.hidden[slot]=not show
        if self.fail and not show then error('write fault') end
    end
    return c
end
local m={asset=asset,pawn={},world={},source=component(),body=component(),head_shadow=component()}
for _,k in ipairs(keys) do m[k]=component() end
local ok,id=trial.eligible(m,p)
assert(ok and id:find('lod0',1,true),tostring(id))
assert(not trial.apply_confirmed(m,p,'no consent'))
m.left_hand.hidden[3]=true
local ok,r=trial.preview(m,p)
assert(ok and r.verified_masks==104 and r.changed_masks==103 and r.already_hidden==1)
assert(trial.valid(m,true))
for _,k in ipairs(keys) do
    for i,pair in ipairs(fixture) do
        local path=pair[1]:match('%.([^%.]+)$')
        local expected=path=='MI_NH_Eye' or path=='MI_EyeAO_01' or path=='MI_Eye_Meniscus_Trailer' or path=='MI_NH_Mouth'
        assert((not not m[k].hidden[i-1])==expected)
    end
end
m.right_hand.lod=1
assert(not trial.valid(m))
assert(not trial.restore(nil)) -- temporary missing model must not discard the pending rollback
assert(trial.restore(m) and m.left_hand.hidden[3] and not m.right_hand.hidden[3])
assert(not trial.preview(m,p)) -- preview measures only the observed LOD
assert(trial.apply_confirmed(m,p,id) and trial.valid(m,true));assert(trial.restore(m))
m.right_hand.lod=0
p.slots[99],p.slots[98]=p.slots[98],p.slots[99]
assert(not trial.preview(m,p))
p.slots[99],p.slots[98]=p.slots[98],p.slots[99]
m.right_sleeve.override=mats[1]
assert(not trial.preview(m,p))
m.right_sleeve.override=nil
m.right_sleeve.fail=true
assert(not trial.preview(m,p))
m.right_sleeve.fail=false
for _,k in ipairs(keys) do
    for i=0,98 do assert((not not m[k].hidden[i])==(k=='left_hand' and i==3)) end
end
assert(m.source.writes==0 and m.body.writes==0 and m.head_shadow.writes==0)
assert(trial.preview(m,p));local n=m.right_hand.writes
assert(trial.restore({world={},pawn={}}) and n==m.right_hand.writes)
""")
print('Material trial: LOD0, 104 masks, equipment signature, rollback, travel OK')


