"""Verify the production hand selector and the fixed tool profile decision in Lua."""
from pathlib import Path
from lupa import LuaRuntime

src=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf8')
vm=LuaRuntime()
anchors=src[src.index('function pickup.easel_anchors('):src.index('function pickup.free_for_paint(')]
profile=next(line.strip() for line in src.splitlines() if line.startswith('    local profile=pencil and'))
pencil=next(line.strip() for line in src.splitlines() if line.startswith("    local pencil=side=='r' and"))
vm.execute("""
local Core={pencil_fingers={},colony_map_fingers={},palette_fingers={},crossbow_fingers={}}
local state={}
local pickup={}
local left,right={},{}
local rig={clone=left,right_driver={obj=right},anchors={[left]={},[right]={}}}
"""+anchors+"""
local l,r=pickup.easel_anchors(true)
assert(l==left and r==right)
l,r=pickup.easel_anchors()
assert(l==rig.anchors[left] and r==rig.anchors[right])
local function finger_profile(side,crossbow)
"""+pencil+'\n'+profile+"""
return profile end
state.paint_hand_pose=true
assert(finger_profile('r')==Core.pencil_fingers)
assert(finger_profile('l')==Core.palette_fingers and Core.palette_fingers~=Core.colony_map_fingers)
state.paint_hand_pose=false
assert(finger_profile('r')==nil and finger_profile('l')==nil)
state.pencil_pose=true
assert(finger_profile('r')==Core.pencil_fingers and finger_profile('l')==nil)
state.pencil_pose=false
assert(finger_profile('r',true)==Core.crossbow_fingers)
""")

art=vm.execute((Path(__file__).resolve().parents[1]/"scripts/gothic_easel_paint.lua").read_text(encoding="utf8"))
for i in range(1,len(art.colors)+1):
    c=vm.eval("function(f,i) local u,v=f.swatch(i); return {u,v} end")(art,i)
    u,v=c[1],c[2]
    assert art.region(u,v)==i
    assert art.region(u,v+1.27/19)==i
    assert art.region(u,v+1.28/19)!=i
mix_v=.5+5.3/19
assert art.region(.5,mix_v)==0
assert art.region(.5,mix_v+2.09/19)==0
assert art.region(.5,mix_v+2.11/19) is None

