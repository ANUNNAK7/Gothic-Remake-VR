local i18n=require('gothic_i18n')
-- The chart itself is a folded, lit sheet. The original held prop supplies
-- the hand transform and remains visible only until the replacement is ready.
local Paper={}
local chart_folder='/Game/UI/Textures/ManagementUI/Map/'
local width,height=26.7,18
local left,top=-13.5,-9
-- Bounds of the visible stock chart (Build106 BC3 alpha >= 55), exclusive
-- right/bottom. Keep all original edge coordinates in the last texel.
local common={26,38,3794,2124}
local focus={26,37,3796,2124}
local partial={26,39,3794,2125}
local bounds={Overworld=common,OldMineOCSC=common,OldMineSC=common,Overworld_OldMine=common,
    Overworld_Complete={26,37,3796,2121},Focus=focus,FocusComplete=focus,
    Overworld_Both=partial,Overworld_Cliff=partial}
local function axis(t,lo,hi,size,inverse)
    local a,b=lo/size,hi/size
    local c,d=1/size,1-1/size
    if inverse then a,b,c,d=c,d,a,b end
    if t<a then return t*c/a end
    if t>b then return d+(t-b)*(1-d)/(1-b) end
    return c+(t-a)*(d-c)/(b-a)
end
function Paper.coordinates(model,u,v,inverse)
    local b=model.bounds
    if not b then return u,v end
    return axis(u,b[1],b[3],3840,inverse),axis(v,b[2],b[4],2160,inverse)
end
-- Local coordinates use the same paper component and surface as the quill.
-- Compare the original world point in the current book frame too: moving
-- the book under a stationary gripping hand cannot drag a page.
function Paper.page_drag(map,pressed,down,point)
    local d=map.document
    if not down then map.page_claim=nil end
    if not point or not down then map.page_drag=nil;return nil,0 end
    local model=map.ink
    local pose=map.paper:K2_GetComponentToWorld()
    local pos=model.math:InverseTransformLocation(pose,point)
    local x,y=pos.X,pos.Y
    local height=d:PaperUVAt(math.max(-13.49,math.min(13.19,x)),math.max(-8.99,math.min(8.99,y))).Z
    if d.Closed then height=d.ClosedTop end
    local gap=pos.Z-height
    if map.book_attempt then
        map.book_attempt.x=x;map.book_attempt.y=y;map.book_attempt.gap=gap
    end
    local drag=map.page_drag
    if not drag then
        if not pressed or math.abs(y)>9.5 then return nil,0 end
        if d.Closed then
            if gap < -2.2 or gap > 3 then return nil,0 end
        elseif gap < -1.2 or gap > 2.5 then return nil,0 end
        local dir=x>=8.6 and x<=14.7 and 1 or x<= -8.9 and x>= -15 and -1 or nil
        if d.Closed then dir=x>=d.ClosedHalfWidth*.25 and x<=d.ClosedHalfWidth+1.5 and 1 or nil end
        if not dir or not d:CanVRPageTurn(dir) then return nil,0 end
        drag={x=x,y=y,start=point,dir=dir}
        map.page_claim=true;map.page_drag=drag
    end
    if math.abs(y-drag.y)>5.5 or gap< -2 or gap>6 or math.abs(x)>16 then
        map.page_drag=nil;return nil,0
    end
    local travel=(drag.x-x)*drag.dir
    local world_start=model.math:InverseTransformLocation(pose,drag.start)
    local moved=(world_start.X-x)*drag.dir
    local progress=math.max(0,math.min(travel,moved)/(d.Closed and math.min(4,d.ClosedHalfWidth*.55) or 8))
    if progress>=1 then map.page_drag=nil;return drag.dir,0 end
    return nil,drag.dir*progress
end
local charts={WorldComplete='Overworld_Complete',LighthouseComplete='FocusComplete',WorldHuman='Overworld',
    Focus='Focus',Lighthouse='Focus',AllPartial='OldMineOCSC',BothOM='OldMineOCSC',BothSC='OldMineSC',
    Both='Overworld_Both',OldMineSC='OldMineSC',Cliff='Overworld_Cliff',OldMine='Overworld_OldMine',
    OldCamp='OldCamp',NewCamp='NewCamp',SwampCamp='SwampCamp',OrcCamp='OrcCamp',SleepersTemple='SleepersTemple'}
local inventory_charts={World='WorldHuman',WorldComplete='WorldComplete',Cliff='Cliff',Focus='Focus',Lighthouse='Lighthouse',
    OldMine='OldMine',OldMineSC='OldMineSC',OldCamp='OldCamp',NewCamp='NewCamp',SwampCamp='SwampCamp',Orc='OrcCamp',Temple='SleepersTemple'}
local regional={OldCamp=true,NewCamp=true,SwampCamp=true,OrcCamp=true,SleepersTemple=true}
local configs={
    {'WorldComplete','World','WorldComplete'},{'LighthouseComplete','Lighthouse','WorldComplete'},
    {'WorldHuman','World'},{'Focus','Focus'},{'Lighthouse','Lighthouse'},
    {'AllPartial','OldMine','OldMineSC','Cliff'},{'BothOM','OldMine','OldMineSC'},
    {'BothSC','Cliff','OldMineSC'},{'Both','Cliff','OldMine'},
    {'OldMineSC','OldMineSC'},{'Cliff','Cliff'},{'OldMine','OldMine'}
}
-- Authored button centres from W_Map_Main on its 1920 x 1080 canvas.
-- UIMapConfig uses the corresponding item class as the unlock condition.
local places={
    {'OldCamp','oldcamp',.520312,.477141}, {'NewCamp','newcamp',.319081,.366582},
    {'SwampCamp','swampcamp',.752936,.614731}, {'Orc','orccamp',.442519,.725842},
    {'Temple','sleepertemple',.180019,.803620}
}
-- Build106 MapData returns centred coordinates -1..1 from edge to edge.
function Paper.region_uv(pose)
    if pose:get_struct():get_properties_size()~=24 then return end
    local u,v=pose:read_double(0),pose:read_double(8)
    if u>=-1 and u<=1 and v>=-1 and v<=1 then
        if u==0 and v==0 and pose:read_double(16)==0 then return end
        return .5+.5*u,.5+.5*v
    end
end
function Paper.new(api,live,vec)
    local m={coordinates=Paper.coordinates,page_drag=Paper.page_drag}
    local function cls(path)return (assert(api:find_uobject(path),path))end
    local function lib(path)return cls('Class /Script/'..path):get_class_default_object()end
    function m.inventory_chart(item)
        local name=item:get_full_name():gsub('%z+$',''):match('%.ItWr_Map_(%w+)$')
        return inventory_charts[name]
    end
    local function v2(model,x,y)
        local v=StructObject.new(model.v2);v.X=x;v.Y=y;return v
    end
    local function phase(model,line,operation)model.line=line;model.operation=operation end
    local function tag(model,name)
        local t=StructObject.new(cls('ScriptStruct /Script/GameplayTags.GameplayTag'))
        t.TagName=model.strings:Conv_StringToName(name);return t
    end
    local function config(pawn,count)
        local ownership={}
        for _,entry in ipairs(configs) do
            local found=true
            for i=2,#entry do
                local id=entry[i]
                if ownership[id]==nil then
                    local item=api:find_uobject('ASClass /Script/Angelscript.ItWr_Map_'..id)
                    if live(item) then
                        local ok,n=pcall(count,pawn,item)
                        ownership[id]=ok and (n or 0)>0 or false
                    else ownership[id]=false end
                end
                if not ownership[id] then found=false;break end
            end
            if found then
                local def=api:find_uobject('ASClass /Script/Angelscript.UIMapConfig'..entry[1])
                if live(def) then return def:get_class_default_object(),entry[1] end
            end
        end
        -- The wheel supplies an ordinary colony chart before a special sheet is found.
        return cls('ASClass /Script/Angelscript.UIMapConfigWorldHuman'):get_class_default_object(),'WorldHuman'
    end
    local function get_position_field()
        local f=cls('ScriptStruct /Script/G1R.MapPlayerPosAndRot'):as_struct():get_child_properties()
        local candidate
        while f do
            local name=f:get_fname():to_string()
            if f:get_class():get_name()=='StructProperty' then
                if name:lower():find('correct') then return name end
                candidate=candidate or name
            end
            f=f:get_next()
        end
        return candidate
    end
    local function read_marks(model)
        if not (model.bridge and model.map_data) then return end
        local ok,encoded=pcall(function()return model.bridge:ReadPaperMarks(model.map_data,model.area_tag)end)
        if not ok or type(encoded)~='string' then return end
        local pins={}
        for sx,sy in encoded:gmatch('(%d+),(%d+);') do
            local x,y=tonumber(sx)/100000,tonumber(sy)/100000
            if x<=1 and y<=1 then pins[#pins+1]={x=x,y=y} end
        end
        m.pins=pins;model.pin_source='saved_map_data'
    end
    local function resolve(model,name)
        local path=chart_folder..name..'.'..name
        local function matches(obj)
            return live(obj) and obj:get_full_name():gsub('%z+$',''):sub(-#path)==path
        end
        local ok,tex=pcall(model.asset,'Texture2D',path)
        if ok and matches(tex) then return tex,'asset_registry' end
        ok,tex=pcall(function()
            return model.sys:LoadAsset_Blocking(model.sys:Conv_SoftObjPathToSoftObjRef(model.sys:MakeSoftObjectPath(path)))
        end)
        if ok and matches(tex) then return tex,'cooked_path' end
    end
    local function add_component(map,model,node_class)
        local node=assert(api:add_component_by_class(model.owner,cls(node_class)))
        model.nodes[#model.nodes+1]=node
        node:SetVisibility(false,false);node:SetMobility(2);node:SetCastShadow(false)
        node:SetGenerateOverlapEvents(false);node:SetCollisionEnabled(0);node:SetHiddenInGame(false,false)
        assert(node:K2_AttachToComponent(map.paper,'None',2,2,2,false))
        return node
    end
    local function move(model,node,x,y,z,w,h,angle)
        local rot=model.rotation
        rot.Yaw=angle or 0
        local tr=model.math:MakeTransform(vec(x,y,z),rot,vec(w,h,1))
        node:K2_SetRelativeTransform(tr,false,model.hit,true)
    end
    local function style(model,r,g,b,a)
        local color=StructObject.new(cls('ScriptStruct /Script/CoreUObject.LinearColor'))
        color.R,color.G,color.B,color.A=r,g,b,a;return color
    end
    local function paint_paper(map,model,node,atlas,slot)
        local path='/Game/Assets/VFX/Particles/Blood_3/RealisticBlood/Props/Materials/M_PropsMat.M_PropsMat'
        local parent=assert(model.asset('Material',path))
        local mid=assert(node:CreateDynamicMaterialInstance(slot or 0,parent,'None'))
        local normal=assert(model.asset('Texture2D','/Engine/EngineMaterials/DefaultNormal.DefaultNormal'))
        if not live(model.paper_orm) then
            local render=lib('Engine.KismetRenderingLibrary')
            local rough=style(model,1,.94,0,1)
            model.paper_orm=assert(render:CreateRenderTarget2D(map.pawn,4,4,3,rough,false,false))
            if model.resources then model.resources.RoughnessMap=model.paper_orm end
            render:ClearRenderTarget2D(map.pawn,model.paper_orm,rough)
        end
        mid:SetTextureParameterValue('Normal',normal)
        mid:SetTextureParameterValue('ORM',model.paper_orm)
        mid:SetTextureParameterValue('Diffuse',atlas)
        assert(mid:K2_GetTextureParameterValue('Diffuse')==atlas)
        node:SetCastShadow(true)
        return mid
    end
    local function paint(model,node,tex)
        local mid=assert(node:CreateDynamicMaterialInstance(0,model.material,'None'))
        mid:SetTextureParameterValue('SlateUI',tex)
        mid:SetScalarParameterValue('OpacityFromTexture',1)
        return mid
    end
    local function discard_nodes(model,keep)
        for i=#model.nodes,keep+1,-1 do
            local node=model.nodes[i]
            if live(node) then pcall(function()node:K2_DestroyComponent(model.owner)end) end
            model.nodes[i]=nil
        end
    end
    local function surface(map,model,texture,overlay)
        local keep=#model.nodes
        local node
        if model.bridge and (not overlay or model.curved) then
            local ok,err=pcall(function()
                node=add_component(map,model,'Class /Script/ProceduralMeshComponent.ProceduralMeshComponent')
                assert(model.bridge:BuildPaperSurface(node),'No paper mesh section')
            end)
            if not ok then
                discard_nodes(model,keep);node=nil
                if overlay then error(err) end
                model.surface_error=tostring(err)
            end
        end
        local curved=node~=nil
        if curved then
            if overlay then move(model,node,0,0,.035,1,1,0) end
        else
            node=add_component(map,model,'Class /Script/Engine.StaticMeshComponent')
            assert(node:SetStaticMesh(model.plane))
            -- The stock paper's highest folded tip is 1.833 cm.
            move(model,node,left+width/2,top+height/2,overlay and 1.935 or 1.90,width/100,height/100,0)
        end
        local mid
        if not overlay then
            local ok,value=pcall(paint_paper,map,model,node,texture)
            if ok then mid=value;model.lit=true else model.material_error=tostring(value) end
        end
        mid=mid or paint(model,node,texture)
        if curved and not overlay then
            node:SetMaterial(1,mid)
            pcall(function()
                local matte=assert(model.asset('Material','/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial'))
                local back=assert(node:CreateDynamicMaterialInstance(1,matte,'None'))
                back:SetVectorParameterValue('Color',model.document and model.document.Book and style(model,.64,.49,.30,1) or style(model,.29,.19,.09,1))
                back:SetScalarParameterValue('Roughness',.94)
                if model.document and model.document.Book then node:SetMaterial(2,back) end
            end)
            if model.document and model.document.Book then
                model.document:ApplyBookEdge(node)
                pcall(function()
                    local paper=assert(model.asset('Texture2D','/Game/Cinematics/Inventory_Diary/Textures/T_Inventory_Book_D.T_Inventory_Book_D'))
                    paint_paper(map,model,node,paper,2)
                    paint_paper(map,model,node,paper,3)
                    if live(model.document.StockCoverMesh) then
                        local keep_covers=#model.nodes
                        local fitted=pcall(function()
                            model.stock_covers={}
                            for _,reverse in ipairs({false,true}) do
                                local shell=add_component(map,model,'Class /Script/Engine.StaticMeshComponent')
                                assert(model.document:FitStockCover(shell,reverse))
                                shell:SetCastShadow(true);shell:SetVisibility(not (model.document.Closed and reverse),false)
                                model.stock_covers[#model.stock_covers+1]=shell
                            end
                        end)
                        if not fitted then discard_nodes(model,keep_covers);model.stock_covers=nil else model.closed_bound=model.document.Closed end
                    end
                end)
            end
        end
        node:SetTranslucentSortPriority(overlay and 2 or 1);node:SetVisibility(not (model.document and model.document.Closed and model.closed_bound),false)
        return node,mid,curved
    end
    local function glyph(map,model,tex)
        if not tex then return end
        local node=add_component(map,model,'Class /Script/Engine.StaticMeshComponent')
        assert(node:SetStaticMesh(model.plane));paint(model,node,tex)
        node:SetTranslucentSortPriority(3)
        return node
    end
    local function glyph_pose(model,node,x,y,size,angle)
        x,y=m.coordinates(model,x,y)
        local p=model.curved and model.bridge:PaperPoint(x,y)
        if p and p.Z < -900 then node:SetVisibility(false,false);return end
        -- The glyph is less than 1 cm across. Lift it over the steepest crease.
        move(model,node,p and p.X or left+width*x,p and p.Y or top+height*y,(p and p.Z or 1.90)+.17,size/100,size/100,angle)
        node:SetVisibility(true,false)
    end
    local function sync_pins(map,model)
        if not model.pin then return end
        for i,p in ipairs(m.pins) do
            local n=model.pin_nodes[i] or glyph(map,model,model.pin)
            model.pin_nodes[i]=n;glyph_pose(model,n,p.x,p.y,.58,0)
        end
        for i=#m.pins+1,#model.pin_nodes do model.pin_nodes[i]:SetVisibility(false,false) end
    end
    function m.open(map,asset,count)
        local model={asset=asset,nodes={},pin_nodes={},labels={},label_language=i18n.language()};map.ink=model
        phase(model,1,'read_world_chart')
        model.owner=assert(map.paper:GetOwner())
        model.sys=lib('Engine.KismetSystemLibrary');model.math=lib('Engine.KismetMathLibrary')
        model.strings=lib('Engine.KismetStringLibrary')
        model.v2=cls('ScriptStruct /Script/CoreUObject.Vector2D')
        model.hit=StructObject.new(cls('ScriptStruct /Script/Engine.HitResult'))
        model.rotation=StructObject.new(cls('ScriptStruct /Script/CoreUObject.Rotator'))
        if map.document then model.id=tostring(map.document:InkKey()):gsub('%z+$','')
        elseif map.chart_id then
            model.id=map.chart_id
            model.def=cls('ASClass /Script/Angelscript.UIMapConfig'..map.chart_id):get_class_default_object()
            model.regional=regional[map.chart_id]
        else model.def,model.id=config(map.pawn,count) end
        local material_path='/Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough'
        model.material=api:find_uobject('Material '..material_path)
        if not live(model.material) then model.material=assert(asset('Material',material_path)) end
        model.plane=assert(asset('StaticMesh','/Engine/BasicShapes/Plane.Plane'))
        local bridge=api:find_uobject('ASClass /Script/Angelscript.GothicVRPaperInk')
        if live(bridge) then
            model.bridge=bridge:get_class_default_object()
            model.resources=assert(model.bridge:OwnPaper(map.paper),'Missing paper resource owner')
        end
        if map.document then
            model.bridge=map.document
            model.document=map.document
            model.commit_ink=function(current,epoch,append,data)
                return live(map.document) and map.document:CommitInk(epoch,append,data,current.ink_color or 0)
            end
            return
        end
        model.area_tag=tag(model,'Area')
        local ok,t=pcall(function()return model.def.MapTag end)
        if ok and t then model.area_tag=t end
        model.marker_tag=tag(model,'UI.Map.Marker.Generic')
        local available,data=pcall(function()return lib('G1R.MapData'):GetInstance()end)
        if available and live(data) then
            model.map_data=data
            local reflected,name=pcall(get_position_field)
            if reflected then model.pos_field=name end
        end
        local pin_area=model.regional and model.id or 'world'
        if m.pin_owner~=map.pawn or m.pin_area~=pin_area then m.pin_owner=map.pawn;m.pin_area=pin_area;m.pins={} end
        read_marks(model)
        if model.regional then return end
        for _,place in ipairs(places) do
            local item=api:find_uobject('ASClass /Script/Angelscript.ItWr_Map_'..place[1])
            if live(item) and model.bridge then
                local owned,n=pcall(count,map.pawn,item)
                if owned and (n or 0)>0 then
                    local key='ui_map_'..place[2]
                    local read,title=pcall(function()return model.bridge:ReadPaperPlaceName(key) end)
                    if read and type(title)=='string' and #title>0 then
                        model.labels[#model.labels+1]={x=place[3],y=place[4],key=key,title=title}
                    end
                end
            end
        end
    end
    require('gothic_map_pencil').install(m,api,live,vec,cls,lib,v2,style,surface,add_component)
    function m.paper_canvas(map,model)
        if not live(model.flat) then
            local w,h
            if model.document then w,h=model.sheet.SizeX,model.sheet.SizeY
            else w,h=model.sheet:Blueprint_GetSizeX(),model.sheet:Blueprint_GetSizeY() end
            assert(w>0 and h>0,'Missing map atlas dimensions')
            model.paper_w,model.paper_h=w,h
            model.flat=assert(lib('Engine.KismetRenderingLibrary'):CreateRenderTarget2D(
                map.pawn,w,h,3,style(model,0,0,0,1),false,false))
            if model.resources then model.resources.PrintedPage=model.flat end
        end
        return model.flat,model.paper_w,model.paper_h
    end
    function m.print_sheet(model,c,w,h)
        local white=style(model,1,1,1,1)
        if model.curved then
            c:K2_DrawTexture(model.sheet,v2(model,0,0),v2(model,w,h),v2(model,0,0),v2(model,1,1),white,0,0,v2(model,0,0))
        else
            local backing=model.parchment or model.sheet
            c:K2_DrawTexture(backing,v2(model,0,0),v2(model,w,h),v2(model,150/3840,950/2160),
                v2(model,128/3840,128/2160),white,0,0,v2(model,0,0))
            local b=model.bounds
            local xs=b and {0,b[1]/3840,b[3]/3840,1} or {0,1}
            local ys=b and {0,b[2]/2160,b[4]/2160,1} or {0,1}
            for i=1,#xs-1 do
                for j=1,#ys-1 do
                    local u,v=xs[i],ys[j]
                    local x,y=m.coordinates(model,u,v)
                    local r,t=m.coordinates(model,xs[i+1],ys[j+1])
                    c:K2_DrawTexture(model.sheet,v2(model,x*w,y*h),v2(model,(r-x)*w,(t-y)*h),
                        v2(model,u,v),v2(model,xs[i+1]-u,ys[j+1]-v),white,2,0,v2(model,0,0))
                end
            end
        end
        if #model.labels==0 or model.label_error then return end
        local font=assert(api:find_uobject('Font /Engine/EngineFonts/Roboto.Roboto') or model.asset('Font','/Engine/EngineFonts/Roboto.Roboto'))
        local ink=style(model,.035,.017,.007,1)
        for _,label in ipairs(model.labels) do
            local x,y=m.coordinates(model,label.x,label.y)
            c:K2_DrawText(font,label.title,v2(model,x*w,y*h),v2(model,w/1536,h/864),white,0,ink,v2(model,1,1),true,true,true,ink)
        end
    end
    function m.bind_sheet(model)
        local key=model.lit and 'Diffuse' or 'SlateUI'
        model.mid:SetTextureParameterValue(key,model.flat)
        assert(model.mid:K2_GetTextureParameterValue(key)==model.flat)
    end
    local function labels(map,model)
        local render=lib('Engine.KismetRenderingLibrary')
        local rt,w,h=m.paper_canvas(map,model)
        local ctx=StructObject.new(cls('ScriptStruct /Script/Engine.DrawToRenderTargetContext'))
        local out={}
        render:BeginDrawCanvasToRenderTarget(map.pawn,rt,out,v2(model,0,0),ctx)
        local ok,err=pcall(function()
            m.print_sheet(model,out.result,w,h)
            m.overlay_ink(model,out.result,w,h)
            m.draw_palette(model,out.result,w,h)
        end)
        render:EndDrawCanvasToRenderTarget(map.pawn,ctx)
        if not ok then error(err) end
        m.bind_sheet(model);model.printed=true;model.with_labels=#model.labels>0
    end
    local function release_texture(model)
        -- Let Unreal retire texture resources after pending stereo draw commands.
        if live(model.resources) then model.resources.PrintedPage=nil end
        model.flat=nil
    end
    function m.close(map)
        local model=map and map.ink
        if not model then return end
        pcall(m.save_pencil,model)
        if model.replaced and live(map.paper) then
            map.paper:SetVisibility(true,false)
            map.paper:SetCastShadow(model.original_shadow)
        end
        discard_nodes(model,0)
        if live(model.resources) then
            model.resources:K2_DestroyComponent(model.owner)
            model.resources=nil
        end
        release_texture(model);map.ink=nil
    end
    function m.forget_world()m.pin_owner=nil;m.pins=nil end
    local function track(map,model)
        local pos=map.pawn:K2_GetActorLocation()
        local x=.5-(pos.X-116875.767614)/221575
        local y=.5-(pos.Y+104711.430568)/118775
        if model.regional then x,y=-1,-1 end
        model.position_source=model.regional and 'outside_chart' or 'mainmap_bounds'
        if model.regional and model.map_data and not model.pos_field then
            -- Build106 returns a 24-byte value (two centred UV doubles and heading).
            -- Its members are absent from reflection. Read only the returned value.
            local ok,u,v=pcall(function()
                local frame=model.map_data:GetNormalized2DPositionAndRotationFromActor(map.pawn,model.area_tag)
                return Paper.region_uv(frame)
            end)
            if ok and u and v then x,y=u,v;model.position_source='map_data' end
        elseif model.pos_field then
            local ok,p=pcall(function()
                return model.map_data:GetNormalized2DPositionAndRotationFromActor(map.pawn,model.area_tag)[model.pos_field]
            end)
            if ok and p and type(p.X)=='number' and type(p.Y)=='number' then
                if model.regional or (math.abs(p.X-x)<.18 and math.abs(p.Y-y)<.18) then x,y=p.X,p.Y;model.position_source='map_data' end
            else model.pos_field=nil end
        end
        local angle=(map.pawn:K2_GetActorRotation().Yaw-90)%360
        local visible=x>=0 and x<=1 and y>=0 and y<=1
        if model.x and model.visible==visible and math.abs(x-model.x)*1920<1 and
            math.abs(y-model.y)*1080<1 and math.abs((angle-model.angle+180)%360-180)<1 then return end
        if model.x then model.moves=(model.moves or 0)+1 end
        model.x,model.y,model.angle,model.visible=x,y,angle,visible
        if model.glyph then
            if visible then glyph_pose(model,model.glyph,x,y,.74,angle)
            else model.glyph:SetVisibility(false,false) end
        end
    end
    function m.update(map,now)
        local model=map.ink
        if now<(model.due or 0) then return end
        model.due=now+.10
        if model.resources and not live(model.resources) then error('Paper owner expired') end
        if model.face and (not live(model.face) or not live(model.mid)) then error('Paper surface expired') end
        if not model.face then
            phase(model,2,'resolve_texture_and_ink')
            if now<(model.art_due or 0) then return end
            model.art_due=now+2
            if model.document then model.sheet,model.source=model.document.Sheet,'inventory_document'
            else model.sheet,model.source=resolve(model,'T_Map_'..charts[model.id]) end
            if not model.sheet then return end
            if model.resources and not model.document then
                model.resources.Chart=model.sheet
            end
            local keep=#model.nodes
            local ready,node,mid,curved=pcall(surface,map,model,model.sheet,false)
            if not ready then discard_nodes(model,keep);error(node) end
            model.face,model.mid,model.curved=node,mid,curved
            if not curved and not model.document then
                model.bounds=bounds[charts[model.id]]
                model.parchment=charts[model.id]=='Overworld' and model.sheet or resolve(model,'T_Map_Overworld')
                if model.resources then model.resources.Parchment=model.parchment end
            end
            model.original_shadow=map.paper.CastShadow==true
            map.paper:SetVisibility(false,false)
            map.paper:SetCastShadow(false)
            model.replaced=true
            if model.resources then model.resources.FaceMaterial=mid end
            pcall(function()mid:SetVectorParameterValue('TintColorAndOpacity',style(model,.48,.42,.33,1))end)
            model.report=true
            if not model.document then
                model.pin=resolve(model,'T_MapPin_Default')
                model.arrow=resolve(model,'T_PlayerMapPosition')
                keep=#model.nodes
                local made,g=pcall(glyph,map,model,model.arrow)
                if made then model.glyph=g else discard_nodes(model,keep);model.glyph_error=tostring(g) end
                keep=#model.nodes
                local pinned,why=pcall(sync_pins,map,model)
                if not pinned then discard_nodes(model,keep);model.pin_nodes={};model.pin_error=tostring(why) end
            end
            do
                local before=#model.nodes
                local named,failure=pcall(labels,map,model)
                if not named then
                    discard_nodes(model,before);model.label_error=tostring(failure);release_texture(model)
                    if #model.labels>0 then
                        local retry=pcall(labels,map,model)
                        if retry then model.with_labels=false else release_texture(model) end
                    end
                end
            end
        end
        local language=i18n.language()
        if model.label_language~=language then
            model.label_language=language
            local changed=false
            for _,label in ipairs(model.labels) do
                local ok,title=pcall(function()return model.bridge:ReadPaperPlaceName(label.key) end)
                if ok and type(title)=='string' and title~='' and title~=label.title then
                    label.title=title;changed=true
                end
            end
            if changed and model.printed and not model.label_error then
                local ok,err=pcall(labels,map,model)
                if not ok then model.label_error=tostring(err);model.with_labels=false end
            end
        end
        if model.resources and now>=(model.check_binding or 0) then
            model.check_binding=now+1
            local key=model.lit and 'Diffuse' or 'SlateUI'
            if model.face:GetMaterial(0)~=model.mid then model.face:SetMaterial(0,model.mid) end
            if not live(model.flat) and model.printed then
                labels(map,model)
                model.ink_redraw=true
            elseif live(model.flat) and model.mid:K2_GetTextureParameterValue(key)~=model.flat then
                m.bind_sheet(model)
            end
        end
        if model.document then
            model.id=tostring(model.document:InkKey()):gsub('%z+$','')
            if map.new_spread then
                if model.stock_covers and model.closed_bound~=model.document.Closed then
                    for i,shell in ipairs(model.stock_covers) do
                        assert(model.document:FitStockCover(shell,i==2))
                        shell:SetVisibility(not (model.document.Closed and i==2),false)
                    end
                    model.closed_bound=model.document.Closed
                    model.face:SetVisibility(not model.closed_bound,false)
                end
                -- Keep the old spread lit in the hand until its replacement is
                -- ready. Only the painted image and its annotations need swapping.
                model.sheet=model.document.Sheet
                model.mask_ready=false;model.lines=nil;model.ink_generation=nil
                labels(map,model)
                model.report=true;map.new_spread=nil
            end
        end
        pcall(m.restore_pencil,map,model)
        -- Repaint from rooted assets. Sampling GPU pixels synchronously stalls
        -- the game thread. The cached ink adds one draw regardless of line count.
        if model.resources and model.printed then
            if not model.refresh_at then model.refresh_at=now+12
            elseif now>=model.refresh_at then
                model.refresh_at=now+12
                if model.lines and #model.lines>0 and (not live(model.ink_mask) or not live(model.ink_colors)) then
                    model.ink_redraw=true
                else
                    labels(map,model)
                end
            end
        end
        if model.document then
            if model.report then model.report=nil;return {stage='printed',sheet=model.id,source=model.source,lit=model.lit} end
            return
        end
        phase(model,3,'track_player_on_paper')
        track(map,model)
        if model.report or model.moves and not model.reported_motion then
            model.report=nil;model.reported_motion=model.moves
            return {stage='printed',method=model.with_labels and 'texture_with_names' or 'direct_texture',sheet=model.id,
                source=model.source,artwork=model.sheet:get_full_name(),material=model.lit and 'M_PropsMat.Diffuse' or 'Widget3DPassThrough.SlateUI',material_error=model.material_error,
                surface=model.curved and 'paper_contour' or 'flat_clear_of_paper',surface_error=model.surface_error,
                x=model.x,y=model.y,heading=model.angle,marker_moves=model.moves or 0,player_glyph=model.glyph~=nil,glyph_error=model.glyph_error,pin_error=model.pin_error,
                placed=#m.pins,pin_source=model.pin_source or 'placed_on_paper',position_source=model.position_source,
                camp_labels=model.with_labels and #model.labels or 0,label_error=model.label_error}
        end
    end
    function m.mark(map,finger)
        local model=map.ink
        if not model or not model.face or not model.map_data then return false end
        local tip=model.math:InverseTransformLocation(map.paper:K2_GetComponentToWorld(),finger)
        local uv=model.curved and model.bridge:PaperUVAt(tip.X,tip.Y)
        local x,y=uv and uv.X or (tip.X-left)/width,uv and uv.Y or (tip.Y-top)/height
        if x<0 or x>1 or y<0 or y>1 then return false end
        local z=uv and uv.Z or 1.90
        if tip.Z<z-.4 or tip.Z>z+2.5 then return false end
        x,y=m.coordinates(model,x,y,true)
        local ok,added=pcall(function()return model.map_data:AddMarkerToMap(model.area_tag,v2(model,x,y),model.marker_tag)end)
        if not (ok and added) then return false end
        m.pins[#m.pins+1]={x=x,y=y};read_marks(model)
        sync_pins(map,model);model.report=true
        return true
    end
    return m
end
return Paper
