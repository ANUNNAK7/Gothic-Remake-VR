from pathlib import Path
from lupa import LuaRuntime

s = (Path(__file__).resolve().parents[1] / 'scripts/gothic_vr.lua').read_text(encoding='utf8')
body = s[s.index('local function character_mesh('):s.index('local function destroy_visual(')]
LuaRuntime().execute('''
local mesh_frame={};local state={ticks=0};local rig={owned={}}
local function live(x) return x and x.valid~=false end
local function bone_named() return true end
local uevr={api={find_uobject=function()return {} end}}
local function model() return {SkeletalMesh={},GetNumBones=function()return 10 end} end
local first=model();local pawn={Mesh=first};local scans=0
function pawn:K2_GetComponentsByClass() scans=scans+1;return {self.Mesh} end
''' + body + '''
for tick=0,29 do state.ticks=tick;assert(character_mesh(pawn)==first) end
assert(scans==2)
first.SkeletalMesh={}; state.ticks=30;character_mesh(pawn);assert(scans==3)
state.ticks=31;first.SkeletalMesh={};character_mesh(pawn);assert(scans==4)
pawn.Mesh=model();state.ticks=32;assert(character_mesh(pawn)==pawn.Mesh and scans==5)
''')
print('PASS: component scans on a stable primary body and immediate refresh on mesh/asset replacement')
