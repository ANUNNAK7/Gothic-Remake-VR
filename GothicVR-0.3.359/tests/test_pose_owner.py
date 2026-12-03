from pathlib import Path
import re

from lupa import LuaRuntime


base = Path(__file__).resolve().parents[1]
native = (base / "native/GothicVRBridge/Script/GothicVRRuntime.as").read_text("utf8")
assert re.search(r"class\s+AGothicVRPoseOwner\s*:\s*AActor\s*\{\s*"
                 r"default bNeverApplyTickOptimizations = true;\s*\}", native)
source = (base / "scripts/gothic_vr.lua").read_text("utf8")
factory = source[source.index("local function new_visual("):source.index("local function create_real_hand(")]
lua = LuaRuntime()
lua.execute("""
pose_class = 'ASClass /Script/Angelscript.GothicVRPoseOwner'
regular_class = 'Class /Script/Engine.Actor'
local function noop() end
rig = {actors={}, owned={}, anchors={}}
engine_vec = noop
pawn = {K2_GetActorRotation=function() return {} end, K2_GetActorLocation=noop}
spawned = 0
local statics = {}
function statics:BeginDeferredActorSpawnFromClass(p, class)
    assert(p == pawn)
    spawned = spawned + 1
    return {class=class, SetActorHiddenInGame=noop, SetActorEnableCollision=noop}
end
function statics:FinishSpawningActor(actor)
    assert(rig.actors[actor])
    actor.finished = true
    if root_at_spawn then
        actor.RootComponent={SetMobility=noop, SetHiddenInGame=noop, SetVisibility=noop}
    end
end
uevr = {api={}}
function uevr.api:find_uobject(path)
    if path == pose_class and missing then return nil end
    if path == 'Class /Script/Engine.GameplayStatics' then
        return {get_class_default_object=function() return statics end}
    end
    if path == 'Class /Script/Engine.KismetMathLibrary' then
        return {get_class_default_object=function() return {MakeTransform=noop} end}
    end
    return path
end
function uevr.api:add_component_by_class(owner, class)
    assert(owner.finished)
    local mesh = setmetatable({AttachParent=owner.RootComponent,
        SetStaticMesh=function() return true end}, {__index=function() return noop end})
    owner.RootComponent = owner.RootComponent or mesh
    return mesh
end
""")
create = lua.execute(factory + "\nreturn function(kind) return rig.owned[new_visual(pawn,kind,{},0,true)].class end")
assert create("PoseableMeshComponent") == lua.globals().pose_class
lua.globals().root_at_spawn = True
assert create("PoseableMeshComponent") == lua.globals().pose_class
lua.globals().root_at_spawn = False
for kind in ("StaticMeshComponent", "SkeletalMeshComponent", "TextRenderComponent", "WidgetComponent"):
    assert create(kind) == lua.globals().regular_class
lua.globals().missing = True
before = lua.globals().spawned
ok, error = lua.eval("pcall")(create, "PoseableMeshComponent")
assert not ok and "GothicVRPoseOwner" in error and lua.globals().spawned == before
assert create("StaticMeshComponent") == lua.globals().regular_class

# Build106 checks the owner before it registers interpolation for new skinned components.
# Each native creator must opt out on its class defaults, before Create/registration.
def check_pose_creators(text):
    for creator in re.finditer(r"UPoseableMeshComponent::Create\s*\(\s*(\w+)\s*\)", text):
        classes = list(re.finditer(r"class\s+(\w+)\s*:\s*(\w+)", text[:creator.start()]))
        assert classes, "poseable creator has no owning script class"
        name, parent = classes[-1].groups()
        assert creator.group(1) == "this" and parent == "AGothicVRPoseOwner", name

sources = base / "native/GothicVRBridge/Script"
for script in sources.glob("*.as"):
    check_pose_creators(script.read_text("utf8"))
severed = (sources / "GothicVRSeveredPart.as").read_text("utf8")
assert re.search(r"class AGothicVRSeveredPart\s*:\s*AGothicVRPoseOwner", severed)
assert "GothicVRPreparedParts::Build(Target,Bone,this,Originals)" in severed
assert "CopyBranch(" not in severed
assert "ctx.spawn=new_visual" in source
