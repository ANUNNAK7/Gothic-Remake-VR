"""The real native slot reader never streams a cold icon on the opening tick."""
from pathlib import Path

from lupa import LuaRuntime


source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text("utf-8")
lua = LuaRuntime()
lua.execute("""
    frame=10;now=2.005;loads={};events={};creates=0
    Core={profile_clock=function()return now end}
    state={ticks=frame};wheel={pool={mids={},map=true,tiles=2,count=11},nodes={[11]={}}}
    live=function(value)return type(value)=='table'end
    local function texture(id)return {name=id}end
    local resident={Apple=true}
    wheel.icon=function(id,cls,resident_only)
        if not id then return nil,'' end
        if not resident[id] then
            if resident_only then return nil,'' end
            assert(not loads[frame],'more than one synchronous icon load in a frame')
            loads[frame]=id;resident[id]=true;now=now+.003
        end
        return texture(id),'Texture2D '..id
    end
    selected={'Apple','Bottle','Lute'}
    wheel.native_entries=function()
        local entries={}
        for i,id in pairs(selected)do entries[i]={id=id,cls={},inventory=5,slot_id=i-1,count=1}end
        return entries
    end
    for i=1,10 do
        wheel.nodes[i]={SetVisibility=function(self,on)self.visible=on end,
            CreateDynamicMaterialInstance=function(self)creates=creates+1;return {
                SetTextureParameterValue=function(_,name,tex)assert(name=='SlateUI');self.texture=tex.name end}end}
    end
    uevr={api={find_uobject=function()return {}end}}
    json={dump_file=function(path,report)if path=='gothic_vr_wheel_open.json' then
        events[#events+1]=report.recent[#report.recent] end end}
    wheel.open_measure={press=2,cold=true}
""")
lua.execute(source[source.index("function wheel.paint_icon("):source.index("function wheel.is_weapon(")])
lua.execute(source[source.index("function wheel.report_open("):source.index("function wheel.prepare(")])
lua.execute(source[source.index("function wheel.complete_art("):source.index("function wheel.step(")])
lua.execute("""
    wheel.read_native({})
    assert(wheel.ids[3]=='Lute' and wheel.nodes[1].visible and not wheel.nodes[2].visible)
    assert(creates==1 and not next(loads) and #wheel.pending_icons==2)
    assert(math.abs(wheel.open_measure.first_item_ms-5)<.001)
    frame=11;now=2.020;wheel.complete_art();assert(loads[11]=='Bottle' and wheel.nodes[2].visible)
    frame=12;now=2.040;wheel.complete_art();assert(loads[12]=='Lute' and wheel.nodes[3].visible)
    frame=13;now=2.06;wheel.complete_art()
    assert(#events==1 and events[1].items==3 and events[1].ready_items==3)
    assert(math.abs(events[1].elapsed_ms-60)<.001 and events[1].stage=='settled')
    -- Between opens the authoritative bag changes: old bottle disappears,
    -- lute moves. Its existing plane/material is reused without another load.
    wheel.open_measure={press=2.06,cold=false};selected={'Lute','Apple'};frame=14;now=2.065
    wheel.read_native({});wheel.complete_art()
    assert(creates==3 and not loads[14] and not wheel.nodes[3].visible)
    assert(wheel.nodes[1].texture=='Lute' and wheel.nodes[2].texture=='Apple')
    assert(#events==2 and not events[2].cold and events[2].ready_items==2)
""")
print("PASS: resident icons and authoritative IDs on open, one cold asset per tick, warm reuse and opening metrics")
