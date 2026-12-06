from pathlib import Path
from lupa import LuaRuntime

scripts = Path(__file__).resolve().parents[1] / "scripts"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().pointer = lua.execute((scripts / "gothic_menu_pointer.lua").read_text(encoding="utf-8"))
lua.globals().module = lua.execute((scripts / "gothic_menu_placement.lua").read_text(encoding="utf-8"))
game = (scripts / "gothic_vr.lua").read_text(encoding="utf-8")
lua.execute("cb={on_early_calculate_stereo_view_offset=function(f) eye_view=f end}")
lua.execute(game[game.index('cb.on_early_calculate_stereo_view_offset(function('):game.index('-- Read only the final stereo positions.')])
lua.execute("""
UEVR_Vector3f={new=function() return {} end};UEVR_Quaternionf=UEVR_Vector3f
StructObject=UEVR_Vector3f
local pos={x=.28,y=1.58,z=.14};local q={x=0,y=0,z=0,w=1}
local prefs={UI_FollowView='true',UI_Distance='1.6',UI_X_Offset='.12',UI_Y_Offset='-.1'}
for _,k in ipairs({'VR_RoomscaleMovement','VR_SnapTurn','VR_AimModifyPlayerControlRotation','VR_DecoupledPitch'}) do prefs[k]='false' end
for _,k in ipairs({'VR_CameraForwardOffset','VR_CameraRightOffset','VR_CameraUpOffset'}) do prefs[k]='0' end
local stage={x=0,y=0,z=0,w=1};local changes=0
pointer.setting=function(k,d) return prefs[k] or d end
local function copy(dst,src) for k,v in pairs(src) do dst[k]=v end end
local vr={get_hmd_index=function() return 0 end,get_pose=function(i,p,r) copy(p,pos);copy(r,q) end,
 get_standing_origin=function(p) copy(p,{x=0,y=1.45,z=0}) end,
 get_rotation_offset=function(r) copy(r,stage) end,set_rotation_offset=function(r) copy(stage,r);changes=changes+1 end,
 set_mod_value=function(k,v) prefs[k]=v end}
local function near(x,y) assert(math.abs(x-y)<.0002) end
local function direction(a,b)
 local d={x=b.x-a.x,y=b.y-a.y,z=b.z-a.z};local l=math.sqrt(d.x^2+d.y^2+d.z^2)
 return {x=d.x/l,y=d.y/l,z=d.z/l}
end
local api={};local m=module.new(pointer,vr,api,function(x) return x~=nil end)
m.can_compensate=function()return true end
prefs.UI_Size='2.0';prefs.UI_FollowView='false'
m.play_view(true);assert(prefs.UI_FollowView=='true' and prefs.UI_X_Offset=='0')
near(tonumber(prefs.UI_Size),1.6*.84)
m.panel('inventory');assert(prefs.UI_Size=='2.0' and prefs.UI_FollowView=='false')
m.play_view(true);assert(prefs.UI_FollowView=='false')
m.close();assert(prefs.UI_FollowView=='false' and prefs.UI_X_Offset=='.12')
prefs.UI_FollowView='true'
local function aimed(kind)
 local f=m.panel(kind)
 local u,v=pointer.project(pos,direction(pos,m.anchor),f.origin,f.q,f.d,2,1.7,f.x,f.y)
 near(u,.5);near(v,.5)
end
aimed('inventory');assert(prefs.UI_FollowView=='false')
local original=m.anchor;pos.x=.47;q.y=.26;q.w=math.sqrt(1-q.y^2)
aimed('inventory');assert(m.anchor==original)
aimed('journal');assert(m.anchor==original);m.close() -- nested tabs keep their physical plane
q.y=1;q.w=0;aimed('trade');assert(prefs.UI_FollowView=='false' and changes==1)
near(m.anchor.z,pos.z+1.6)
original=m.anchor;pos.x=.1;q.y=.98;q.w=math.sqrt(1-q.y^2)
aimed('trade');assert(m.anchor==original)
local function yaw(deg) local a=math.rad(deg*.5);return {x=0,y=math.sin(a),z=0,w=math.cos(a)} end
menu_pointer={placement=m};cfg={enabled=true};snapshot={x=1,y=2,z=3,yaw=59}
for _,eye in ipairs({-.032,.032}) do
 local p={};local r={};eye_view(nil,eye,100,p,r);assert(p.x==1 and p.y==2 and p.z==3)
 local ray={x=.27+eye,y=.16,z=-.88}
 local before=pointer.rotate(yaw(-59),ray)
 local after=pointer.rotate(yaw(-r.Yaw),pointer.rotate(stage,ray))
 near(before.x,after.x);near(before.y,after.y);near(before.z,after.z)
 near(r.Yaw,59+m.camera_yaw);assert(changes==1)
end
local fixed=m.frame;local target=pointer.rotate(fixed.q,{x=.75,y=.25,z=0})
local u,v=pointer.project(pos,direction(pos,{x=m.anchor.x+target.x,y=m.anchor.y+target.y,z=m.anchor.z+target.z}),
 fixed.origin,fixed.q,fixed.d,2,1.5,fixed.x,fixed.y)
near(u,.75);near(v,.375) -- off-centre click after translating and turning the headset
m.close();assert(prefs.UI_Distance=='1.6' and prefs.UI_X_Offset=='.12' and prefs.UI_Y_Offset=='-.1' and prefs.UI_FollowView=='true')
assert(changes==2 and stage.w==1 and not m.camera_yaw)
aimed('inventory');local recenter=yaw(23);copy(stage,recenter);m.close()
near(stage.w,recenter.w);assert(not m.owned)
aimed('inventory');snapshot=nil;eye_view(nil,1,100,{},{});near(stage.w,recenter.w);assert(not m.owned)
m.close();local count=changes;prefs.VR_RoomscaleMovement='true'
m.panel('main');assert(changes==count and not m.owned and prefs.UI_FollowView=='false');m.close()
-- Actual named HUD children share a canvas with the chapter display; NPC speech is separate.
local pc={};local function widget(name)
 return {get_full_name=function() return 'Widget /Game/HUD.'..name end, RenderTransform={Translation={X=12,Y=-4}},
 SetRenderTranslation=function(self,v) self.offset=v;self.RenderTransform.Translation=v end}
end
local right,top,bubble=widget('W_NotificationArea_Right'),widget('W_NotificationArea_TopLeft'),widget('AmbientSpeech')
local children={right,top,bubble};local canvas={GetChildrenCount=function() return #children end,
 GetChildAt=function(_,i) return children[i+1] end,GetCachedGeometry=function() return {X=1000,Y=600} end}
local root={WidgetTree={RootWidget=canvas},GetOwningPlayer=function() return pc end};local scans=0
api.find_uobject=function(_,path)
 if path:find('W_NotificationMain',1,true) then return {get_objects_matching=function() scans=scans+1;return {root} end} end
 if path:find('SlateBlueprintLibrary',1,true) then return {get_class_default_object=function()
 return {GetLocalSize=function(_,geo) return geo end} end} end
 return {}
end
pointer.visible=function(w) return w==root end
m.hud(pc,true);assert(scans==1);near(right.offset.X,-288);near(top.offset.Y,128);assert(not bubble.offset)
m.hud(pc,true);assert(scans==1);m.clear_hud(true);near(right.offset.X,12);near(top.offset.Y,-4)
m.hud(pc,true);m.clear_hud(false);near(right.offset.X,-288)
m.hud(pc,true);near(right.offset.X,-288);m.clear_hud(true);near(right.offset.X,12)
""")
print("PASS: front/rear menu opening, room-scale world anchor, matching pointer, panel transition and restoration, named notification areas")
