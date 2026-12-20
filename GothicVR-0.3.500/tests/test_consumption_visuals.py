from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
l=LuaRuntime(unpack_returned_tuples=True)
l.execute('''
pickup={};rig={actors={},owned={}};json={dump_file=function() end};uevr={api={find_uobject=function() return nil end}}
live=function(v) return type(v)=='table' end
function actor() return {get_full_name=function() return "Actor" end,bHidden=false,SetActorHiddenInGame=function(self,v) self.bHidden=v end} end
native=actor();back=actor();vr=actor();pawn=actor();rig.actors[vr]=true
function attached(owner,socket) return {get_full_name=function() return "Component" end,GetOwner=function() return owner end,AttachSocketName={to_string=function() return socket end}} end
stable_body={source={AttachChildren={attached(native,'hand_r'),attached(back,'weapon_back'),attached(vr,'hand_l')}}}
''')
l.execute(s[s.index('function pickup.hide_native_item('):s.index('function pickup.step_consumption(')])
l.execute('''
h={menu_visual=vr};pickup.hide_native_item(h,pawn)
assert(native.bHidden and not back.bHidden and not vr.bHidden)
assert(h.native_hidden[native]==false)
pickup.hide_native_item(h,pawn);assert(h.native_hidden[native]==false)
-- The current VR visual owns this mesh even if its registry entry is missing.
local mesh=attached(vr,'hand_r');mesh.bVisible=true
mesh.SetVisibility=function(self,v) self.bVisible=v end
rig.actors[vr]=nil;stable_body.source.AttachChildren={mesh}
pickup.hide_native_item(h,pawn);assert(mesh.bVisible and not vr.bHidden)
local nested=actor();local middle=attached(nil,'hand_l');middle.AttachChildren={attached(nested,'None')}
stable_body.source.AttachChildren={middle};pickup.hide_native_item(h,pawn);assert(nested.bHidden)
local part=attached(pawn,'hand_r');part.bHiddenInGame=false;part.SetHiddenInGame=function(self,v) self.bHiddenInGame=v end
stable_body.source.AttachChildren={part};pickup.hide_native_item(h,pawn);assert(part.bHiddenInGame and h.native_components[part]==false)
''')
print('PASS: hide native attached item without ItemVisual class; keep VR item/back gear and original visibility')
