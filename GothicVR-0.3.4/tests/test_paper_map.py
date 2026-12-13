from pathlib import Path
from os.path import relpath
from lupa.lua54 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime()
lua.globals().test_scripts = relpath(root / 'scripts' / '?.lua')
lua.execute("package.path=test_scripts..';'..package.path")
source = (root / 'scripts/gothic_paper_map.lua').read_text('utf-8')
for constructor in ('WidgetBlueprintLibrary', 'WidgetComponent', 'RemoveFromParent', 'GetPlayerWidget', 'K2_GetTextureParameterValue(albedo', 'AddToViewport', 'ReadRenderTargetRawPixel'):
    assert constructor not in source
lua.globals().Paper = lua.execute(source)
lua.execute("""
local function vector(x,y,z)return {X=x,Y=y,Z=z}end
local pose={get_struct=function()return {get_properties_size=function()return 24 end}end}
local raw={[-1]=false,[0]=-.3398581686213618,[8]=-.07875917053545387}
function pose:read_double(offset)return raw[offset] end
local u,v=Paper.region_uv(pose)
assert(math.abs(u-.3300709157)<.00001 and math.abs(v-.4606204147)<.00001)
raw[0]=-2.81;assert(Paper.region_uv(pose)==nil)
raw[0]=-.026866;raw[8]=-.047215;u,v=Paper.region_uv(pose)
assert(math.abs(u-.486567)<.00001 and math.abs(v-.4763925)<.00001)
local function noop()end
local function live(o)return type(o)=='table' and not o.dead end
local actor={x=116875.767614,y=-104711.430568,yaw=90}
function actor:K2_GetActorLocation()return vector(self.x,self.y,0)end
function actor:K2_GetActorRotation()return {Yaw=self.yaw}end
local owner={};local paper={GetOwner=function()return owner end,K2_GetComponentToWorld=function()return {}end}
function paper:SetVisibility(show,children)assert(not children);self.visible=show end
function paper:SetCastShadow(shadow)self.CastShadow=shadow end
local map={paper=paper,pawn=actor}
local sprites=true;local ready=false;local flat_fault=false;local has_name=true;local bad_names=false;local paint_fault=false;local denied=false
local saved='42000,52000;';local pulls=0;local frames=0;local destroys=0;local released=0
local lang='ru';require('gothic_i18n').language=function()return lang end
local place={ru='Старый лагерь',de='Altes Lager',pl='Stary Obóz',es='Campamento Viejo',en='Old Camp'}
local reads=0
local bridge={OwnPaper=function(_,p) assert(p==paper);return {K2_DestroyComponent=function(s,o)assert(o==owner);s.dead=true end} end,
    BuildPaperSurface=function(_,n)assert(n.kind=='ProceduralMeshComponent');return not flat_fault end,
    PaperPoint=function(_,u,v)return vector(-14.93+29.44*u,-10.48+21.06*v,.78) end,
    PaperUVAt=function(_,x,y)return vector((x+14.93)/29.44,(y+10.48)/21.06,.78) end,
    ReadPaperMarks=function(_,data,tag)assert(tag.TagName=='Area');pulls=pulls+1;return saved end,
    ReadPaperPlaceName=function(_,key)assert(key=='ui_map_oldcamp');reads=reads+1;return place[lang] end}
local data={AddMarkerToMap=function(_,a,p,t)
    assert(a.TagName=='Area' and t.TagName=='UI.Map.Marker.Generic')
    if denied then return false end
    saved=saved..math.floor(p.X*1e5+.5)..','..math.floor(p.Y*1e5+.5)..';';return true end}
local enable_lit=false
local drawing={reads=0}
function drawing:CreateRenderTarget2D(ctx,w,h)
    if enable_lit and w==4 and h==4 then return {orm=true} end
    assert(ctx==actor and w==3840 and h==2160);self.rt={};return self.rt end
function drawing:ClearRenderTarget2D(ctx,tex,color)assert(tex.orm and color.R==1 and color.B==0)end
function drawing:BeginDrawCanvasToRenderTarget(ctx,target,out,size,c)
    assert(target==self.rt and size.X==0);c.ready=true
    out.result={K2_DrawTexture=function(_,tex,pos,dim)assert(tex.path:find('T_Map_Overworld') and dim.X>0);frames=frames+1 end,
        K2_DrawText=function(_,font,s,p)assert(not bad_names,'text draw failed');assert(s==place[lang] and math.abs(p.X/3840-.520312)<1e-6)end} end
function drawing:EndDrawCanvasToRenderTarget(ctx,c)assert(c.ready)end
function drawing:ReleaseRenderTarget2D(rt)
    for _,m in ipairs(self.mids or {}) do assert(m.texture~=rt,'RT released while still sampled') end
    released=released+1
end
local mathlib={InverseTransformLocation=function(_,tr,p)return p end,
    MakeTransform=function(_,p,r,s)return {p=p,yaw=r.Yaw,s=s} end}
local libs={GothicVRPaperInk=bridge,MapData={GetInstance=function()return data end},
    KismetMathLibrary=mathlib,KismetSystemLibrary={MakeSoftObjectPath=function(_,p)return p end,
        Conv_SoftObjPathToSoftObjRef=function(_,p)return p end,LoadAsset_Blocking=function()return nil end},
    KismetRenderingLibrary=drawing,KismetStringLibrary={Conv_StringToName=function(_,n)return n end}}
local api={nodes={}}
function api:find_uobject(path)
    local n=path:match('%.([^%.]+)$')
    assert(n and not n:find('WidgetBlueprint'))
    return {n=n,get_class_default_object=function()return libs[n] or {}end}
end
function api:add_component_by_class(o,c)
    assert(o==owner)
    local n={kind=c.n}
    for _,m in ipairs({'SetVisibility','SetMobility','SetCastShadow','SetCollisionEnabled','SetGenerateOverlapEvents',
        'SetHiddenInGame','SetTranslucentSortPriority'}) do n[m]=function(s,v)s[m..'_value']=v end end
    function n:SetStaticMesh(mesh)assert(mesh.path:find('BasicShapes/Plane'));return true end
    function n:GetMaterial(i)return self.mid end
    function n:SetMaterial(i,m)if i==1 then self.reverse=m else assert(i==0);self.mid=m end end
    function n:K2_AttachToComponent(root)return root==paper end
    function n:K2_SetRelativeTransform(tr)self.tr=tr end
    function n:CreateDynamicMaterialInstance(i,mat)
        if enable_lit and mat.path and mat.path:find('M_PropsMat') then
            local mid={SetTextureParameterValue=function(m,k,v)m[k]=v end,
                K2_GetTextureParameterValue=function(m,k)return m[k] end}
            self.mid=mid;return mid
        end
        assert(i==0 and mat.n=='Widget3DPassThrough' and not paint_fault)
        local mid={SetScalarParameterValue=function(_,k,v)assert(k=='OpacityFromTexture' and v==1) end,SetTextureParameterValue=function(m,k,t)assert(k=='SlateUI');m.texture=t end,
            K2_GetTextureParameterValue=function(m,k)assert(k=='SlateUI');return m.texture end}
        drawing.mids=drawing.mids or {};table.insert(drawing.mids,mid);self.mid=mid
        return mid
    end
    function n:K2_DestroyComponent(o)assert(o==owner and not self.dead);self.dead=true;destroys=destroys+1 end
    table.insert(self.nodes,n);return n
end
StructObject={new=function(...)assert(select('#',...)==1);return {}end}
local function asset(kind,path)
    if not ready and path:find('T_Map_Overworld') then return end
    if not sprites and (path:find('T_PlayerMapPosition') or path:find('T_MapPin_Default')) then return end
    return {path=path,get_full_name=function(o)return kind..' '..o.path end,Blueprint_GetSizeX=function()return 3840 end,Blueprint_GetSizeY=function()return 2160 end}
end
local function count(_,c)return (c.n=='ItWr_Map_World' or has_name and c.n=='ItWr_Map_OldCamp') and 1 or 0 end
local f=Paper.new(api,live,vector)
local stock={World='WorldHuman',WorldComplete='WorldComplete',Cliff='Cliff',Focus='Focus',Lighthouse='Lighthouse',
    OldMine='OldMine',OldMineSC='OldMineSC',OldCamp='OldCamp',NewCamp='NewCamp',SwampCamp='SwampCamp',
    Orc='OrcCamp',Temple='SleepersTemple'}
local function item(classname)
    return {get_full_name=function()return 'ASClass /Script/Angelscript.'..classname end}
end
for name,id in pairs(stock) do assert(f.inventory_chart(item('ItWr_Map_'..name))==id) end
assert(f.inventory_chart(item('ItWr_Book_Arcanum'))==nil and f.inventory_chart(item('ItWr_Map_Unknown'))==nil)
f.open(map,asset,count);assert(not f.update(map,0) and #api.nodes==0 and pulls==1)
ready=true
local result=f.update(map,2.1)
assert(result.stage=='printed' and result.method=='texture_with_names' and result.surface=='paper_contour')
assert(map.ink.mid.texture==drawing.rt and not map.ink.label_mid)
assert(result.camp_labels==1 and result.placed==1 and result.pin_source=='saved_map_data')
assert(map.ink.glyph.tr.yaw==0 and map.ink.glyph.tr.p.Z>.78)
assert(map.ink.face.SetGenerateOverlapEvents_value==false and map.ink.face.SetCollisionEnabled_value==0)
for _,v in ipairs({0,.001,26/3840,.49,.5,.98,.999,1}) do
    local x,y=f.coordinates(map.ink,v,v)
    local u,w=f.coordinates(map.ink,x,y,true)
    assert(math.abs(v-u)<1e-12 and math.abs(v-w)<1e-12)
end
local edgeX,edgeY=f.coordinates(map.ink,26/3840,38/2160)
assert(edgeX==26/3840 and edgeY==38/2160 and paper.visible==false and paper.CastShadow==false)
local nodes=#api.nodes
assert(not f.update(map,2.23) and nodes==#api.nodes and frames==1)
actor.x=actor.x+2215.75;actor.yaw=130
result=f.update(map,2.4);assert(math.abs(result.x-.49)<1e-6 and result.heading==40 and result.marker_moves==1)
assert(#api.nodes==nodes and map.ink.glyph.tr.yaw==40 and frames==1 and pulls==1)
assert(not f.mark(map,vector(17,0,.8)) and not f.mark(map,vector(0,0,-1)))
denied=true;assert(not f.mark(map,vector(0,0,.8)) and pulls==1)
denied=false;assert(f.mark(map,vector(0,0,.8)) and pulls==2)
assert(f.update(map,2.6).placed==2)
local before_nodes=#api.nodes
for i,code in ipairs({'en','de','es','pl','ru'}) do
    local old=frames;lang=code;f.update(map,2.6+i*.15)
    assert(map.ink.labels[1].title==place[lang] and frames==old+1)
end
assert(#api.nodes==before_nodes and pulls==2 and #f.pins==2 and reads==6)
local ownership=map.ink.resources
assert(ownership.Chart==map.ink.sheet and ownership.PrintedPage==map.ink.flat)
f.close(map);f.close(map);assert(ownership.dead and released==0 and destroys==#api.nodes and not map.ink and paper.visible)
flat_fault=true;bad_names=true;f.open(map,asset,count)
result=f.update(map,0);assert(result.method=='direct_texture' and result.surface=='flat_clear_of_paper')
assert(map.ink.face.tr.p.Z>1.833 and map.ink.mid.texture==drawing.rt and result.label_error)
assert(result.placed==2 and released==0);f.close(map);assert(released==0)
bad_names=false;flat_fault=false;has_name=false;saved='';sprites=false;f.open(map,asset,count)
paint_fault=true;local ok=pcall(f.update,map,0)
assert(not ok and destroys==#api.nodes and #map.ink.nodes==0)
paint_fault=false
result=f.update(map,2.1);assert(result.method=='direct_texture' and result.camp_labels==0 and result.placed==0 and not result.player_glyph and #map.ink.nodes==1)
local done=destroys;f.forget_world();assert(destroys==done and not f.pin_owner and not f.pins)
f.close(map);has_name=true;enable_lit=true
f.open(map,asset,count);local lit_report=f.update(map,0)
assert(lit_report.material=='M_PropsMat.Diffuse' and map.ink.mid.Diffuse==drawing.rt)
assert(map.ink.mid.ORM.orm and map.ink.mid.Normal.path:find("DefaultNormal") and map.ink.face.SetCastShadow_value)
local drawn=frames;f.update(map,.4);f.update(map,1.1)
assert(frames==drawn)
local old=map.ink.flat
map.ink.mid.Diffuse=nil;map.ink.face.mid=nil
f.update(map,2.6)
assert(map.ink.face.mid==map.ink.mid and map.ink.mid.Diffuse==old)
old.dead=true
f.update(map,4)
assert(map.ink.mid.Diffuse==map.ink.flat and map.ink.flat~=old and map.ink.ink_redraw)
local page=map.ink;drawn=frames
f.update(map,17)
assert(frames==drawn+1 and map.ink==page and page.mid.Diffuse==page.flat)
f.update(map,17.4);assert(frames==drawn+1)
f.close(map)
""")
print('OK: physical world chart, readable fallback, save-backed pins, localized names, movement and resource ownership')
