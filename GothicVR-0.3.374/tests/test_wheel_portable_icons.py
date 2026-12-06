"""Replay the ten occupied slots from 366, including the pipe's soft icon."""
import sys
from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
path = Path(sys.argv[1]) if len(sys.argv) == 2 else root / "scripts/gothic_vr.lua"
src = path.read_text("utf-8")
vm = LuaRuntime()
vm.execute("""
state={ticks=1};global_searches=0;native_queries=0;disk_loads=0
wheel={nodes={},icons={},pool={mids={}}}
live=function(x)return type(x)=='table' end
local dir='/Game/UI/Textures/ItemIcons/T_ItemIcon_'
local ids={'ItMw_1H_Sword_Scar','ItRw_Bow_War_04','ItMi_VRWaterPipe','ItAr_Rune_BreathOfDeath',
 'ItFo_Potion_Health_03','ItFo_Potion_Mana_02','ItAr_Rune_Heal','ItAr_Scroll_SummonDemon',
 'ItAr_Scroll_TransformShadowbeast','ItAr_Scroll_SummonArmyOfDarkness'}
local function key(s)return dir..s..'.T_ItemIcon_'..s end
local names={ItMi_VRWaterPipe='ItMi_Stuff_Pipe_01',ItMi_VRBedroll='ItMi_Smith_Leatherstraps'}
local textures,entries={},{}
local function make(path)
    textures[path]={get_full_name=function()return 'Texture2D '..path end}
    return textures[path]
end
function assign(i,id)
    local path=key(names[id] or id)
    local cls={real_path=path,get_class_default_object=function()return {m_Icon={soft_path=path}} end}
    entries[i]={id=id,cls=cls,inventory=5,slot_id=i-3,count=1}
    if not names[id] then make(path) end
end
for i,id in ipairs(ids) do
    assign(i,id)
    wheel.nodes[i]={SetVisibility=function(self,v)self.shown=v end,
        CreateDynamicMaterialInstance=function()return {SetTextureParameterValue=function()end} end}
    wheel.pool.mids[i]={SetTextureParameterValue=function()end}
end
wheel.native_entries=function()
    local snapshot={}
    for i,entry in pairs(entries) do snapshot[i]=entry end
    return snapshot
end
wheel.icon_bridge={ResolveVRWheelIcon=function(_,cls,path,load)
    native_queries=native_queries+1
    local p=cls and cls.real_path or path
    if not textures[p] and load then disk_loads=disk_loads+1;return make(p) end
    return textures[p]
end}
uevr={api={find_uobject=function(_,path)
    global_searches=global_searches+1
    return textures[path:match('^Texture2D (.+)$')]
end}}
json={dump_file=function()end}
""")
vm.execute(src[src.index("function wheel.icon("):src.index("function wheel.is_weapon(")])
vm.execute("""
    for pass=1,18 do
        state.ticks=pass*20
        wheel.read_native({})
        for _,i in ipairs(wheel.pending_icons) do
            local tex,path=wheel.icon(wheel.ids[i],wheel.classes[i]);wheel.paint_icon(i,tex,path)
        end
    end
    ready=0
    for i=1,10 do if wheel.nodes[i].shown then ready=ready+1 end end
""")
state = vm.globals()
print(f"18 refreshes: {state.ready}/10 icons, {state.global_searches} global searches, "
      f"{state.native_queries} soft-path queries, {state.disk_loads} successful cold loads")
if path.parent.parent == root:
    assert (state.ready, state.global_searches, state.native_queries, state.disk_loads) == (10, 0, 11, 1)
    vm.execute("""
        -- The slot reader returns a new snapshot when swapping the two stations.
        assign(3,'ItMi_VRBedroll')
        wheel.read_native({});assert(wheel.ids[3]=='ItMi_VRBedroll' and not wheel.nodes[3].shown)
        local tex,path=wheel.icon(wheel.ids[3],wheel.classes[3]);wheel.paint_icon(3,tex,path)
        assert(wheel.nodes[3].shown and path:find('Smith_Leatherstraps',1,true) and disk_loads==2)
    """)

vm.execute(src[src.index("function wheel.target("):src.index("function wheel.report_open(")])
switches = vm.execute("""
    Core={distance=function(a,b)return math.abs(a.x-b.x)end}
    wheel.points={{x=0},{x=10}};wheel.ids={'one','two'}
    local selected=1
    local count=0
    for i=1,20 do
        local hand={x=i%2==1 and 5.1 or 4.9}
        local next_slot=wheel.target(hand,10,selected)
        if next_slot~=selected then count=count+1 end
        selected=next_slot
    end
    assert(wheel.target({x=5.5},10,selected)==2)
    wheel.ids[2]=nil;assert(not wheel.target({x=10},10,2))
    return count
""")
print(f"20 samples at the boundary, ±1 mm: {switches} highlight changes")
if path.parent.parent == root:
    assert switches == 0
