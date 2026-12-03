"""Replay a controller swing through a recovering PhysicsAsset, up to the Bridge API."""
import runpy
import sys
from pathlib import Path

fixture = runpy.run_path(str(Path(__file__).with_name("test_weapon_world_reload.py")))
source = fixture["source"]
vm = fixture["lua"]
def section(start, end):
    a = source.index(start)
    return source[a:source.index(end,a)]
vm.execute(section("function pickup.body_socket", "function pickup.body_hit") +
           section("function pickup.body_hit", "    return contact,earliest\nend") +
           "    return contact,earliest\nend")
vm.execute(section("local direct_trial={", "local function request_contact_attack(") + """
direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true
_G.try_direct_trial=try_direct_trial
""")
vm.execute(section("function pickup.prepare_blade_lodge", "local function update_contact("))
vm.globals().baseline351 = len(sys.argv)==2 and Path(sys.argv[1]).resolve().parents[1].name=="GothicVR-0.3.351"
vm.globals().baseline352 = len(sys.argv)==2 and Path(sys.argv[1]).resolve().parents[1].name=="GothicVR-0.3.352"
results=vm.execute("""
local v=engine_vec
local Def={}
local npc={is_a=function() return true end,get_full_name=function()return 'RecoveringNPC' end,
    GetActorBounds=function(_,_,origin,extent) origin.result=v(35,0,40);extent.result=v(80,40,60) end}
local mesh={get_class=function() return {find_function=function() return 1 end} end}
npc.Mesh=mesh
local body={actor=npc,mesh=mesh,parts={},loose=true,weapon_checked=true}
local forearm={to_string=function()return 'lowerarm_r' end}
local spine={to_string=function()return 'spine_03' end}
local complex_visible,static_only=false,false
function mesh:K2_SphereTraceComponent(p,q,r,complex,unused1,unused2,loc,n,bone,hit)
    if complex and not complex_visible then return false end
    if static_only and q.Z~=p.Z then return false end
    local t,region
    if q.Z>=50 and q.Z~=p.Z then
        if p.X>=50 and p.X<=60 then t=(50-p.Z)/(q.Z-p.Z);region=forearm
        elseif p.X>=12 and p.X<=18 then t=(53-p.Z)/(q.Z-p.Z);region=spine end
    elseif q.Z>=53 and p.X<15 and q.X>15 then t=(15-p.X)/(q.X-p.X);region=spine end
    if not t or t<0 or t>1 then return false end
    hit.Time=t;hit.BoneName=region;hit.ImpactNormal=v(0,0,-1);hit.Normal=hit.ImpactNormal
    hit.ImpactPoint=v(p.X+(q.X-p.X)*t,0,p.Z+(q.Z-p.Z)*t)
    hit.ImpactPoint.struct='Vector_NetQuantize'
    return true
end
local stats={}
local cases={'finisher','ordinary','overlap','static','corpse','ground','held','held_stale','weak_live','weak_ko','weak_dead'}
if not baseline351 and not baseline352 then
    table.insert(cases,'humanoid_creature')
    table.insert(cases,'animal')
    table.insert(cases,'parried')
end
for _,kind in ipairs(cases) do
    local weak=kind:find('weak_',1,true)~=nil
    local creature=kind=='humanoid_creature' or kind=='animal'
    body.creature_blade=kind=='humanoid_creature'
    body.nonhuman=kind=='animal'
    body.corpse=kind=='corpse' or kind=='weak_dead'
    body.loose=not creature and kind~='weak_live' and kind~='overlap' and kind~='held_stale'
    static_only=kind=='static'
    complex_visible=kind=='overlap' or static_only or kind=='weak_live'
    rig.bow_pose=false;wall=false;bodies={body};pickup.suspend_blade();equip()
    pickup.l.npc=nil;rig.lodge=nil;contact.events={};contact.hits=0
    pickup.grass=nil;pickup.grass_resources=function()return false end
    contact.clock=(contact.clock or 0)+1
    dialogue_input={};json={dump_file=noop};capture_trajectory=noop
    local offset=0
    tracked_hand_view=function()return {relative={x=0,y=-offset/100,z=0},right={x=1,y=0,z=0}} end
    rig.weapon.K2_GetComponentToWorld=function()return transform(v(0,0,offset))end
    km.InverseTransformLocation=function(_,tr,p)
        assert(not p.struct,'Invalid struct type for struct property (expected Vector, got '..tostring(p.struct)..')')
        return v(p.X-tr.Translation.X,p.Y-tr.Translation.Y,p.Z-tr.Translation.Z)
    end
    pickup.blade_trace_types=function() return {km=km,sys=sys} end
    pickup.body_input=function() return true end
    local runtime=pickup.runtime
    runtime.IsCorpse=function()return body.corpse end
    runtime.HasContactWeapon=function()return false end
    pawn.GetCarryComponent=function()return {GetEquippedItemDefinition=function()return Def end}end
    local strikes,cuts=0,0
    local marks=0
    runtime.QueueVRBladeMark=function(_,h,target,hit,swing,thrust,speed,p,q)
        assert(h==pawn and target==npc and hit.ImpactPoint and hit.ImpactNormal and hit.BoneName)
        assert(speed>=2.4 and swing>0 and p and q)
        marks=marks+1;return true
    end
    local used,prepared
    runtime.PrepareVRBladeSegment=function(_,h,target,d,hit,swing,speed,thrust,p,q)
        assert(h==pawn and target==npc and d==Def and not thrust and speed>=2.4)
        used=hit.BoneName:to_string()
        assert(used=='lowerarm_r' and p.X==q.X and p.Z<50 and q.Z>=50,used)
        prepared=used
        return not creature
    end
    runtime.PrepareVRBladeLodge=function()return false end
    runtime.TryVRRisingCut=function() if kind~='ordinary' then cuts=cuts+1;return 1 end return 0 end
    runtime.QueueVRMeleeHit=function(_,h,target,hit)
        strikes=strikes+1
        used=hit.BoneName:to_string()
        if creature then assert(prepared==used,'creature damage must carry the segment from this swing') end
        return true
    end
    runtime.QueueVRCorpseBladeCut=function(_,h,target,hit,swing,speed,p,q)
        assert(h==pawn and target==npc and swing==contact.swing.number and p~=nil and q~=nil and speed>=2.4)
        cuts=cuts+1;used=hit.BoneName:to_string()
        return true
    end
    runtime.IsVRBladeLodgeConfirmed=function()return false end
    if kind=='held' or kind=='held_stale' then pickup.l.npc={actor=npc} end
    pickup.inventory_bridge=function()return {
        IsVRFinishingTarget=function()return kind=='ground' or kind=='held' or kind=='held_stale' end,
        TryVRFinishingHit=function(_,h,target) assert(h==pawn and target==npc);cuts=cuts+1;return 1 end} end
    uevr.api.find_uobject=function(_,name)
        if name:find('StringLibrary')then return {get_class_default_object=function()
            return {Conv_StringToName=function(_,s)return s end} end} end
        return name
    end
    if kind=='parried' then
        local dispatch=try_direct_trial
        try_direct_trial=function(h,actor,hit,event,...)
            contact.parried={[actor]=event.swing}
            return dispatch(h,actor,hit,event,...)
        end
    end
    step();step()
    if weak then
        for i=1,95 do offset=i*.6;step() end
        for i=1,35 do step() end
    else
        for i=1,9 do offset=i*6;step() end
    end
    if not baseline351 and not baseline352 then assert(marks==((weak or kind=='parried') and 0 or 1),kind..' marks='..marks) end
    if weak or kind=='parried' then
        assert(strikes==0 and cuts==0,kind..' weak contact changed gameplay')
    elseif baseline351 then
        if complex_visible then assert(strikes==1 and used=='spine_03')
        else assert(strikes+cuts==0 and used==nil) end
    elseif baseline352 then
        assert(strikes==1 and cuts==0 and used==(static_only and 'spine_03' or 'lowerarm_r'))
        assert(contact.events[#contact.events].blade_error:find('Vector_NetQuantize',1,true))
    elseif kind=='corpse' or kind=='ground' or kind=='held' or kind=='held_stale' then
        assert(cuts==1 and strikes==0 and used=='lowerarm_r', kind..' '..strikes..'/'..cuts..' '..tostring(used))
    elseif static_only then
        assert(strikes==1 and cuts==0 and used=='spine_03')
    elseif creature then
        local event=contact.events[#contact.events]
        assert(strikes==1 and cuts==0 and prepared=='lowerarm_r' and used==prepared)
        assert(event.direct_called and not event.direct_error and not event.blade_error)
    else
        assert(strikes+cuts==1 and used=='lowerarm_r',kind..' queued='..(strikes+cuts)..' bone='..tostring(used))
        assert(strikes==1 and cuts==0 and not contact.events[#contact.events].blade_error)
    end
    stats[#stats+1]=kind..'='..marks..' mark/'..strikes..' ordinary/'..cuts..(kind=='corpse' and ' cosmetic cut' or ' finisher')
end
return table.concat(stats,', ')
""")
print("PASS: real Lua controller tracking, body queries, hit selection and routing:",results)
