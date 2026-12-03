from pathlib import Path
from lupa import LuaRuntime
s=(Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
block=s[s.index('local body_sockets='):s.index('local function clear_stable_body()')]
LuaRuntime().execute("""
local Core={};local player={};local uevr={api={get_local_pawn=function() return player end}}
local rig={owned={}};local state={ticks=15};local stable_body={attachments={}};local restore_body_attachments
local function live(x) return x~=nil end
local function socket(name) return {to_string=function() return name end} end
local source={AttachChildren={}};local obj={DoesSocketExist=function() return true end};stable_body.obj=obj
local function component(name,owner)
 local c={AttachParent=source,AttachSocketName=socket(name),GetOwner=function() return owner end}
 c.K2_AttachTo=function(self,parent,sock) self.AttachParent=parent;self.AttachSocketName=sock;return true end
 return c
end
local bow=component('weapon_hold_back_down_Bow',{});local hitbox=component('spine_02',player)
local quiver=component('weapon_hold_back_up_quiver',player)
local sword=component('Weapon_Hold_Back_Up',{});local held=component('weapon_r',{})
local crossbow=component('weapon_hold_back_down_Crossbow',{})
source.AttachChildren={bow,hitbox,quiver,sword,held,crossbow}
"""+block+"""
update_body_attachments(source,obj)
assert(bow.AttachParent==obj and quiver.AttachParent==obj and hitbox.AttachParent==source)
assert(sword.AttachParent==obj and held.AttachParent==source)
for frame=16,90 do
    state.ticks=frame;source.forward=math.sin(frame)*12
    update_body_attachments(source,obj)
    assert(sword.AttachParent==obj and not sword.AttachParent.forward)
    assert(crossbow.AttachParent==obj and not crossbow.AttachParent.forward)
end
state.swim_pose=true;state.ticks=16;update_body_attachments(source,obj);assert(bow.AttachParent==source and next(stable_body.attachments)==nil)
assert(sword.AttachParent==source and crossbow.AttachParent==source)
state.ticks=30;update_body_attachments(source,obj);assert(quiver.AttachParent==source)
state.swim_pose=false;update_body_attachments(source,obj);assert(quiver.AttachParent==obj)
assert(sword.AttachParent==obj and crossbow.AttachParent==obj)
-- Gothic's own equip notify moves the same visual from the back to weapon_r.
crossbow.AttachParent=source;crossbow.AttachSocketName=socket('weapon_r')
rig.refresh_body_attachments=true;state.ticks=31
update_body_attachments(source,obj)
assert(crossbow.AttachParent==source and not stable_body.attachments[crossbow])
crossbow.AttachSocketName=socket('weapon_hold_back_down_Crossbow')
rig.refresh_body_attachments=true;state.ticks=32
update_body_attachments(source,obj)
assert(crossbow.AttachParent==obj and crossbow.AttachSocketName:to_string()=='weapon_hold_back_down_Crossbow')
sword.AttachParent=source;sword.AttachSocketName=socket('weapon_r')
state.ticks=45;update_body_attachments(source,obj)
assert(sword.AttachParent==source and stable_body.attachments[sword]==nil)
sword.AttachSocketName=socket('weapon_hold_back_up');rig.refresh_body_attachments=true;state.ticks=46
update_body_attachments(source,obj);assert(sword.AttachParent==obj)
local hand={};bow.AttachParent=hand;bow.AttachSocketName=socket('hand_r')
restore_body_attachments();assert(bow.AttachParent==hand and next(stable_body.attachments)==nil)
assert(sword.AttachParent==source and held.AttachParent==source and crossbow.AttachParent==source)
obj.DoesSocketExist=function(_,name)return name:to_string():lower()~='weapon_hold_back_up' end
state.ticks=60;update_body_attachments(source,obj)
assert(sword.AttachParent==source and not stable_body.attachments[sword] and quiver.AttachParent==obj)
""")
print('PASS: back item transfer, hitbox exclusion, restoration, game equip change respected.')
