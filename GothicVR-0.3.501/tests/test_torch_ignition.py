from pathlib import Path

from lupa import LuaRuntime

root = Path(__file__).resolve().parents[1]
source = (root / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
lua.execute("""
    function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
    function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
    function live(x) return x and not x.dead end
    function loc(x) return engine_vec(x,0,0) end
    function hit_actor(hit) return hit.actor end
    km={TransformLocation=function(_,tr,v) return loc(tr+v.X) end,
        InverseTransformLocation=function(_,tr,v) return loc(v.X-tr) end}
    uevr={api={find_uobject=function(_,name)
        return {get_class_default_object=function() return name:find('MathLibrary') and km or sys end} end}}
    StructObject={new=function() return {} end};rig={actors={}};state={ticks=1}
    mesh={StaticMesh={get_full_name=function() return 'SM_ItLs_Torchburned' end,
        GetBounds=function() return {BoxExtent=engine_vec(30,3,4),Origin=loc(0)} end},
        K2_GetComponentToWorld=function() return 100 end}
    burner={};emitter={IsActive=function() return active end,GetOwner=function() return burner end}
    burner.Niagara=emitter
    actor={K2_GetComponentsByClass=function() return {mesh} end,
        TorchFire_ChildActor={ChildActor=burner,K2_GetComponentLocation=function() return loc(73) end}}
    copy={K2_GetComponentToWorld=function() return 230 end}
    live_calls=0;clears=0;pawn={};active=true
    releases=0;submits=0
    pickup={r={},l={},runtime={ClearVRTorchProbe=function(_,slot) assert(slot==1);releases=releases+1 end,
      SubmitVRTorchTip=function(_,slot,src,fire,base,tip)
        assert(slot==1 and src==actor and fire==emitter and base.X>tip.X);submits=submits+1 end}}
""")
code = source[source.index("function pickup.torch_segment("):source.index("function pickup.orient_torch(")]
lua.execute(code)
lua.execute("""
    local base,tip,lit=pickup.torch_segment(actor,copy)
    assert(base.x==260 and tip.x==203 and lit) -- authored fire is the negative end on this mesh
    base,tip,lit=pickup.torch_segment(actor);assert(base.x==130 and tip.x==73 and lit)
    active=false;base,tip,lit=pickup.torch_segment(actor,copy);assert(not lit);active=true
    base,tip,lit=pickup.torch_segment(actor,copy)
    pickup.torch_fire_contact(pawn,'r',actor,tip,lit,base)
    pickup.torch_fire_contact(pawn,'r',actor,tip,lit,base)
    assert(submits==2 and releases==0)
    pickup.torch_fire_contact(pawn,'r',actor,tip,false,base)
    assert(releases==1 and submits==2 and not pickup.r.torch_touch)
    pickup.torch_fire_contact(pawn,'r',nil,nil,false)
    assert(releases==1 and submits==2)
    burner.bHidden=true;base,tip,lit=pickup.torch_segment(actor,copy);assert(not lit)
""")
native = (root / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text(encoding="utf-8")
probe = native[native.index("void RefreshTorchBurners("):native.index("void ResolveTorchTip(")]
spot, physical = probe.split("TArray<EObjectTypeQuery> Types;")
assert "InteractionSpots::FindSpotsInRadius" in spot and "Spot.IsActionPossibleHere(GameplayTag::Action_StartFire)" in spot
assert "Spot.ActorToInteractWith" in spot and "GetInteractiveObjectDefinition()" not in spot
assert "System::SphereOverlapActors(" in physical and "Definition.m_DefaultInteraction" in physical
assert 'PartName.StartsWith("FirePlane") || PartName.StartsWith("Spells Collision")' in physical
tick = native[native.index("void ResolveTorchTip("):native.index("bool Ready() const")]
assert tick.index("if (!Probe.Pending)") < tick.index("RefreshTorchBurners")
assert tick.index("System::LineTraceSingle(Start, Wick") < tick.index("Probe.Latched = Target") < tick.index("Target.SetLit(true, true)")
assert tick.index("Fire.IsFireOn()") < tick.index("Target.SetLit(true, true)")
assert "Gap > 22.0f" in tick and "Gap > 13.0f" in tick
assert 'ComponentHasTag(n"InnosPray")' in probe and "Interaction.GetForceDisableInteraction()" in tick
assert "TorchContactTick();" in native[native.index("void Tick(float DeltaSeconds)"):]
print("PASS: visible burning end to native tick even without collider, registered StartFire spots, impact volume, occlusion and contact latch")
