from pathlib import Path
from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
start = source.index('local function try_weapon(pawn)')
stop = source.index('local function update_rig(pawn)', start)
vm = LuaRuntime()
vm.execute('''
rig={weapon={},source={}}; state={swim_pose=true,ticks=1}
clears=0;updates=0;error_trace=tostring
function clear_weapon() rig.weapon=nil;rig.source=nil;clears=clears+1 end
function update_weapon() updates=updates+1 end
''' + source[start:stop] + '''
for i=1,100 do try_weapon({}) end
assert(clears==1 and updates==0)
state.swim_pose=false;try_weapon({});assert(updates==1)
''')
print('PASS: swimming releases a visual once, skips game equip transitions and resumes on land')

start = source.index('local body_sockets=')
stop = source.index('restore_body_attachments=function()', start)
vm.execute('Core={}; rig={owned={}}; function live(obj) return obj and not obj.dead end\n'
           + source[start:stop] + '''
local body={}
local src={}
local root={AttachParent=src,AttachSocketName={to_string=function() return "weapon_hold_back_up_quiver" end}}
local other={AttachParent=src,AttachSocketName={to_string=function() return "hand_r" end}}
src.AttachChildren={root,other}
local mesh={bRenderInMainPass=true,bRenderInDepthPass=false,CastShadow=true}
local shadow_only={bRenderInMainPass=false,bRenderInDepthPass=false,CastShadow=true,bCastHiddenShadow=true}
local unlit={bRenderInMainPass=true,bRenderInDepthPass=false,CastShadow=false}
local head={bRenderInMainPass=false,bRenderInDepthPass=false,CastShadow=true}
root.AttachChildren={mesh,shadow_only,unlit}
other.AttachChildren={head}
function mesh:SetRenderInMainPass(value) self.bRenderInMainPass=value end
function mesh:SetRenderInDepthPass(value) error("originally disabled depth pass was touched") end
local shadow_writes=0
function mesh:SetCastShadow(value) self.CastShadow=value;shadow_writes=shadow_writes+1 end
for _,piece in ipairs({shadow_only,unlit,head}) do
    piece.SetRenderInMainPass=mesh.SetRenderInMainPass
    piece.SetRenderInDepthPass=mesh.SetRenderInDepthPass
    piece.SetCastShadow=mesh.SetCastShadow
end
Core.swim_back_visibility(body,src)
assert(not mesh.bRenderInMainPass and not mesh.CastShadow and root.AttachParent==src)
assert(not shadow_only.CastShadow and shadow_only.bCastHiddenShadow and not unlit.CastShadow and head.CastShadow)
Core.swim_back_visibility(body,src)
assert(shadow_writes==2)
root.AttachChildren={};other.AttachChildren={mesh}
Core.swim_back_visibility(body,src)
assert(mesh.bRenderInMainPass and mesh.CastShadow and not next(body.swim_gear))
assert(shadow_only.CastShadow and not shadow_only.bRenderInMainPass and not unlit.CastShadow and unlit.bRenderInMainPass)
root.AttachChildren={mesh};Core.swim_back_visibility(body,src)
Core.swim_back_visibility(body,nil);assert(mesh.bRenderInMainPass)
-- An armor mesh beside the body holds a heavy weapon or a crossbow. A hand socket stays visible.
local pivot={AttachSocketName={to_string=function() return "weapon_hold_back_up" end},AttachChildren={mesh}}
local clothing={AttachChildren={pivot}}
local pawn_root={AttachChildren={src,clothing}}
root.AttachChildren={};other.AttachChildren={}
Core.swim_back_visibility(body,src,pawn_root);assert(not mesh.bRenderInMainPass)
mesh.bRenderInMainPass=true;mesh.CastShadow=true -- the game refreshed its equipment flags during a dive
pivot.AttachSocketName.to_string=function() return "weapon_hold_back_down_Crossbow" end
Core.swim_back_visibility(body,src,pawn_root);assert(not mesh.bRenderInMainPass and not mesh.CastShadow)
pivot.AttachSocketName.to_string=function() return "weapon_r" end
Core.swim_back_visibility(body,src,pawn_root);assert(mesh.bRenderInMainPass and mesh.CastShadow)
''')
