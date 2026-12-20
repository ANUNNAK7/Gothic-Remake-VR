from pathlib import Path
from lupa import LuaRuntime

source=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
lua=LuaRuntime()
lua.globals().Core=lua.execute(source)
group=source[source.index('local function restore_meshes('):source.index('local function apply_mesh_visibility(')]
lua.execute('''
local function vec(x,y,z) return {x=x,y=y,z=z} end
engine_vec=vec;diagnostic_vec=function(v) return v end
live=function(v) return v~=nil end;UEVR_UObjectHook={exists=live}
local function component()
    return {bVisible=true,bOwnerNoSee=true,bHiddenInGame=true,head_hidden=true,
        SetOwnerNoSee=function(self,x) self.bOwnerNoSee=x end,
        SetHiddenInGame=function(self,x) self.bHiddenInGame=x end,
        SetVisibility=function(self,x) self.bVisible=x end,
        UnHideBoneByName=function(self,b) assert(b=='head');self.head_hidden=false end}
end
local mesh,other=component(),component()
local p={Mesh=mesh,K2_GetActorLocation=function() return vec(45,60,20) end}
local world={}
local pc={PlayerCameraManager={GetCameraLocation=function() return vec(-65,65,100) end}}
local target={get_outer=function() return {get_outer=function() return world end} end}
function pc:GetViewTarget() return p end
function pc:SetViewTargetWithBlend(t,sec) assert(t==target and sec>.4);self.restores=(self.restores or 0)+1 end
view_restore={controller=pc,target=target};cfg={player_view=true}
hidden_meshes={[mesh]={pawn=p,owner=true,hidden=false,head='head',head_hidden=false},
    [other]={pawn={},owner=false,hidden=false,head='head',head_hidden=false}}
rig={actors={}};stable_body={source=mesh,tracker={K2_GetComponentRotation=function()return {Yaw=0} end}}
restore_body_attachments=function() attached=true end
local sweeps=0
local sys={SphereTraceSingle=function(_,pawn,start,goal,r,c,complex,ignore,debug,hit)
    assert(pawn==p and ignore[1]==p and r>=8 and goal.x==-65)
    sweeps=sweeps+1;hit.Time=.5;return true
end}
uevr={api={find_uobject=function() return {get_class_default_object=function() return sys end} end}}
StructObject={new=function()return {} end}
'''+group+'''
local d={pawn=p,last_view={x=45,y=60,z=100,yaw=33}}
Core.begin_death_view(d,p,pc,world)
assert(attached and sweeps==1 and pc.restores==1 and not view_restore)
assert(not mesh.bHiddenInGame and not mesh.bOwnerNoSee and not mesh.head_hidden)
assert(hidden_meshes[other] and other.bHiddenInGame and other.head_hidden)
local last=45
for i=1,160 do
    local frame=Core.death_camera_step(d.camera,1/90)
    assert(frame.yaw==33 and frame.x<=last and last-frame.x<2)
    last=frame.x
end
assert(math.abs(last-(45-110*.46))<.00001 and sweeps==1)
Core.end_death_body(d,{Mesh={}});assert(not mesh.bOwnerNoSee)
Core.end_death_body(d,p);assert(mesh.bOwnerNoSee and not mesh.bHiddenInGame)
local g=Core.death_camera_goal(d.last_view,{x=99999,y=1,z=0},90)
assert(math.abs(g.x-45)<.00001 and math.abs(g.y+75)<.00001)
''')
print('PASS: original corpse and head, current pawn only, one wall sweep, eased retreat, HMD yaw and same-pawn restoration')
