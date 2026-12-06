"""Replay the same tracked grip and animated target through the visible weapon path."""
import json
import runpy
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
fixture = runpy.run_path(str(root / "tests/test_weapon_world_reload.py"))
lua = fixture["lua"]
source = fixture["source"]
lua.execute(source[source.index("function pickup.prepare_blade_lodge("):source.index("local function update_contact(")])
replay = lua.eval("""
function(hz)
    local v=engine_vec
    pickup.suspend_blade();equip();rig.bow_pose=false;bodies={};wall=false
    local dx,dy=0,0
    rig.weapon.K2_GetComponentToWorld=function()return transform(v(dx,dy,0)) end
    local def={}
    pawn.GetCarryComponent=function()return {
        GetEquippedItemDefinition=function()return def end,
        GetItemVisual=function()return rig.source end} end
    local anchor=67
    local mesh={GetBoneIndex=function()return 1 end,
        GetSocketTransform=function()return transform(v(anchor,0,0)) end}
    local target={Mesh=mesh}
    km.InverseTransformLocation=function(_,tr,p)return v(p.X-tr.Translation.X,p.Y-tr.Translation.Y,p.Z-tr.Translation.Z) end
    local rt=pickup.runtime
    rt.EntryBone='spine';rt.BladeLodgeBone='spine';rt.EntryLocalPoint=v(0,0,0);rt.BladeLodgeLocalPoint=v(0,0,0)
    local entering,confirmed=true,false
    rt.HasVRBladeEntry=function()return entering end
    rt.IsVRBladeLodgeConfirmed=function()return confirmed end
    rt.PrepareVRBladeLodge=function()return true end
    rt.SubmitVRBladeHold=function()return true end
    rt.WithdrawVRBlade=function()confirmed=false end
    local shownAt
    local t=0
    rt.ReportVRBladeEntryDrawn=function()shownAt=shownAt or t end
    step(1/hz)
    rig.lodge=assert(pickup.prepare_blade_lodge(pawn,target,{actor=target,mesh=mesh},
        {ImpactPoint=v(65,0,0)},7,3,true,nil,nil,true))
    local lastX,lastY=0,0
    local peak,release,offset,first,settled=0,0,0,0,nil
    for frame=1,hz do
        t=(frame-1)/hz
        entering=t<.115
        confirmed=t>=.115 and t<.51
        if t>=.115 then anchor=59 end -- animation switches pose on confirmed hit
        dx=math.min(10,math.max(0,(t-.13)*58))
        dy=math.min(16,math.max(0,(t-.21)*85))
        step(1/hz)
        local x=sent.a.X-5-dx
        local y=sent.a.Y-dy
        local delta=math.sqrt((x-lastX)^2+(y-lastY)^2)
        if frame==1 then first=delta end
        peak=math.max(peak,delta)
        offset=math.max(offset,math.sqrt(x*x+y*y))
        if t>=.51 then
            release=math.max(release,delta)
            if not settled and math.sqrt(x*x+y*y)<.10 then settled=t-.51 end
        end
        lastX,lastY=x,y
    end
    assert(shownAt and not rig.lodge and rig.weapon.visible)
    return first,peak,release,offset,shownAt,settled
end
""")
metrics = {}
for hz in (60, 90, 120):
    lua_result = replay(hz)
    # LuaRuntime returns a tuple for multiple Lua return values.
    metrics[hz] = dict(zip(("entry_cm", "peak_step_cm", "release_step_cm", "max_offset_cm",
                            "entry_drawn_s", "returned_s"), lua_result))
print(json.dumps(metrics, indent=2))
if len(sys.argv) == 1:
    for hz, row in metrics.items():
        assert row["peak_step_cm"] <= 145 / hz + .10, row
        assert row["max_offset_cm"] <= 7.01, row
        assert row["entry_drawn_s"] < .12 and row["returned_s"] < .17, row
