-- Coordinates in the ink texture, independent of hand pose and paper scale.
local P={}
local pigments={{0,0,0},{1,0,0},{0,0,1},{0,1,0},{1,1,1},{1,1,0}}
-- Swatches lie inside the right edge, in displayed sheet UV coordinates.
local order={1,2,3,4,0,5}
local swatch_u,swatch_half_w,swatch_half_h=.935,.016,.022
local function swatch_v(row) return .47+(row-1)*.062 end
function P.palette_at(u,v)
    if math.abs(u-swatch_u)>swatch_half_w then return end
    for row,id in ipairs(order) do
        if math.abs(v-swatch_v(row))<=swatch_half_h then return id end
    end
end
function P.contact(lines,x,y,erase,last,color)
    if erase then
        local kept,changed=nil,false
        for i,l in ipairs(lines) do
            local dx,dy=l[3]-l[1],l[4]-l[2]
            local t=math.max(0,math.min(1,((x-l[1])*dx+(y-l[2])*dy)/math.max(.001,dx*dx+dy*dy)))
            if (l[1]+t*dx-x)^2+(l[2]+t*dy-y)^2<=48^2 then
                if not kept then kept={};table.move(lines,1,i-1,1,kept) end
                changed=true
            elseif kept then kept[#kept+1]=l end
        end
        return changed and kept or lines,changed,nil
    end
    if #lines>=16000 then return lines,false,nil end
    local a,b=last and last[1] or x,last and last[2] or y
    local dist=math.sqrt((x-a)^2+(y-b)^2)
    if last and dist<1.7 then return lines,false,last end
    if dist>110 then a,b=x,y;dist=0 end
    local steps=math.min(16000-#lines,math.max(1,math.ceil(dist/8)))
    for i=1,math.min(steps,16000-#lines) do
        lines[#lines+1]={a+(x-a)*(i-1)/steps,b+(y-b)*(i-1)/steps,a+(x-a)*i/steps,b+(y-b)*i/steps,color or 0}
    end
    return lines,true,{x,y}
end
function P.on_paper(depth,continuing)
    return depth<=(continuing and 1.5 or .9) and depth>=-(continuing and .65 or .45)
end
function P.install(m,api,live,vec,cls,lib,v2,style,surface,add_component)
    local folder='/Engine/BasicShapes/'
    local width,height=1536,864
    -- Each coordinate fits in three hex digits. Appending a stroke crosses the
    -- reflection boundary with just its new segments; erasing replaces the sheet.
    local function encode(lines,first)
        local data={}
        for i=first,#lines do
            local l=lines[i]
            local color=l[5] or 0
            data[#data+1]=string.format('%03x%03x%03x%03x',math.floor(l[1]+.5)+(color%2)*2048,
                math.floor(l[2]+.5)+(math.floor(color/2)%2)*2048,
                math.floor(l[3]+.5)+math.floor(color/4)*2048,math.floor(l[4]+.5))
        end
        return table.concat(data)
    end
    local function report(model,stage)
        if model.ink_status==stage then return end
        model.ink_status=stage
        if json then pcall(json.dump_file,'gothic_vr_ink_storage.json',
            {stage=stage,sheet=model.id,segments=model.lines and #model.lines,generation=model.ink_generation},0) end
    end
    local function save(model)
        if not model.dirty or not live(model.ink_store) then return end
        local first=model.append_from or 1
        if model.ink_store:ChangeInkSheet(model.ink_generation,model.id,model.append_from~=nil,encode(model.lines,first)) then
            model.dirty=false;model.append_from=nil;report(model,'committed')
        else report(model,'write_rejected') end
    end
    m.save_pencil=save
    function m.draw_palette(model,canvas,w,h)
        if not model.pen_brushes then return end
        local active=model.ink_color or 0
        local layout=model.palette_layout
        if not layout or layout.w~=w or layout.h~=h or layout.active~=active then
            layout={w=w,h=h,active=active,zero=v2(model,0,0),one=v2(model,1,1)}
            local function rect(id,y,rx,ry)
                layout[#layout+1]={id=id,pos=v2(model,(swatch_u-rx)*w,(y-ry)*h),
                    size=v2(model,2*rx*w,2*ry*h)}
            end
            for row,id in ipairs(order) do
                local y=swatch_v(row)
                rect(0,y,swatch_half_w,swatch_half_h)
                rect(4,y,.0145,.020)
                if id==active then
                    rect(id,y,.011,.015)
                    rect((id==0 or id==2) and 4 or 0,y,.0025,.0035)
                else
                    rect(id,y,.0135,.0186)
                end
            end
            model.palette_layout=layout
        end
        for _,r in ipairs(layout) do
            canvas:K2_DrawTexture(model.pen_brushes[r.id],r.pos,r.size,layout.zero,layout.one,
                model.pen_tint,0,0,layout.zero)
        end
    end
    local function draw_pass(map,model,rt,w,h,first,base,mask)
        local render=model.pen_render
        local sx,sy=w/width,h/height
        local out={}
        render:BeginDrawCanvasToRenderTarget(map.pawn,rt,out,v2(model,0,0),model.pen_ctx)
        local ok,err=pcall(function()
            local canvas=assert(out.result)
            if base then
                m.print_sheet(model,canvas,w,h)
                if m.overlay_ink(model,canvas,w,h) then m.draw_palette(model,canvas,w,h);return end
            end
            for i=first or 1,#model.lines do
                local l=model.lines[i]
                local ax,ay,bx,by=l[1]*sx,l[2]*sy,l[3]*sx,l[4]*sy
                if model.bounds then
                    ax,ay=m.coordinates(model,l[1]/width,l[2]/height)
                    bx,by=m.coordinates(model,l[3]/width,l[4]/height)
                    ax,ay,bx,by=ax*w,ay*h,bx*w,by*h
                end
                local dx,dy=bx-ax,by-ay
                local length=math.sqrt(dx*dx+dy*dy)+4*sx
                local brush=mask and model.pen_black or model.pen_brushes[l[5] or 0]
                canvas:K2_DrawTexture(brush,v2(model,(ax+bx-length)/2,(ay+by-5*sy)/2),
                    v2(model,length,5*sy),v2(model,0,0),v2(model,1,1),model.pen_tint,0,
                    math.deg(math.atan(dy,dx)),v2(model,.5,.5))
            end
            if base then m.draw_palette(model,canvas,w,h) end
        end)
        render:EndDrawCanvasToRenderTarget(map.pawn,model.pen_ctx)
        if not ok then error(err) end
    end
    function m.overlay_ink(model,canvas,w,h)
        if not model.mask_ready or not live(model.ink_mask) or not live(model.ink_colors) or not model.lines or #model.lines==0 then return false end
        canvas:K2_DrawTexture(model.ink_mask,v2(model,0,0),v2(model,w,h),v2(model,0,0),v2(model,1,1),
            model.pen_tint,4,0,v2(model,0,0))
        canvas:K2_DrawTexture(model.ink_colors,v2(model,0,0),v2(model,w,h),v2(model,0,0),v2(model,1,1),
            model.pen_tint,3,0,v2(model,0,0))
        return true
    end
    local function redraw(map,model,first)
        local rt,w,h=m.paper_canvas(map,model)
        if model.resources and (#model.lines>0 or live(model.ink_mask)) then
            local render=model.pen_render
            local mask_first=first
            if not live(model.ink_mask) then
                model.ink_mask=assert(render:CreateRenderTarget2D(map.pawn,width,height,3,model.pen_tint,false,false))
                model.resources.InkMask=model.ink_mask
                mask_first=nil
            end
            if not live(model.ink_colors) then
                model.ink_colors=assert(render:CreateRenderTarget2D(map.pawn,width,height,3,model.black_tint,false,false))
                model.resources.InkColors=model.ink_colors
                mask_first=nil
            end
            if not model.mask_ready then mask_first=nil end
            model.mask_ready=false
            if not mask_first then
                render:ClearRenderTarget2D(map.pawn,model.ink_mask,model.pen_tint)
                render:ClearRenderTarget2D(map.pawn,model.ink_colors,model.black_tint)
            end
            draw_pass(map,model,model.ink_mask,width,height,mask_first,false,true)
            draw_pass(map,model,model.ink_colors,width,height,mask_first,false,false)
            model.mask_ready=true
        end
        draw_pass(map,model,rt,w,h,first,not first)
        if not first then m.bind_sheet(model) end
    end
    local function color_nib(model,color)
        if not model.pen_parts or (model.nib_color or 0)==color then return end
        if not live(model.nib_material) then
            local parent=assert(model.asset('Material','/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial'))
            model.nib_material=assert(model.pen_parts[4]:CreateDynamicMaterialInstance(0,parent,'None'))
            model.nib_material:SetScalarParameterValue('Roughness',.90)
        end
        local rgb=pigments[color+1]
        model.nib_material:SetVectorParameterValue('Color',style(model,rgb[1],rgb[2],rgb[3],1))
        model.nib_color=color
    end
    function m.load_pencil(map,model)
        if not live(model.ink_store) then
            local storage=cls('ASClass /Script/Angelscript.GothicVRInkStorage')
            model.ink_store=lib('Engine.SubsystemBlueprintLibrary'):GetGameInstanceSubsystem(map.pawn,storage)
        end
        if not live(model.ink_store) then return false end
        local generation=model.ink_store:GetInkGeneration()
        if model.ink_generation==generation and model.lines then return generation>=0 end
        local lines={}
        if generation>=0 then
            local data=model.ink_store:ReadInkSheet(model.id)
            -- UEVR may include the FString terminator in the Lua string.
            -- Remove trailing NULs only; interior corruption must not be
            -- mistaken for an empty sheet and subsequently overwritten.
            if type(data)=='string' then data=data:gsub('%z+$','') end
            if type(data)~='string' or #data>192000 or #data%12~=0 or data:find('[^0-9a-f]') then
                report(model,'invalid_payload');return false
            end
            for i=1,#data,12 do
                local l={}
                for n=0,3 do l[n+1]=tonumber(data:sub(i+n*3,i+n*3+2),16) end
                local color=math.floor(l[1]/2048)+2*math.floor(l[2]/2048)+4*math.floor(l[3]/2048)
                for n=1,3 do l[n]=l[n]%2048 end
                l[5]=color
                if color>5 or l[1]>width or l[3]>width or l[2]>height or l[4]>height then
                    report(model,'invalid_coordinates');return false
                end
                lines[#lines+1]=l
            end
        end
        model.ink_color=generation>=0 and model.ink_store:ReadInkColor(model.id) or 0
        color_nib(model,model.ink_color)
        model.lines=lines;model.dirty=false;model.append_from=nil;model.mask_ready=false
        model.last_tip=nil;model.last_erase=nil;model.ink_generation=generation
        report(model,#lines>0 and 'restored' or 'clean')
        model.ink_redraw=model.pen_black~=nil or #lines>0
        return generation>=0
    end
    local function layer(map,model)
        if not live(model.pen_black) then
            model.pen_render=lib('Engine.KismetRenderingLibrary')
            model.black_tint=style(model,0,0,0,1)
            model.pen_tint=style(model,1,1,1,1)
            model.pen_ctx=StructObject.new(cls('ScriptStruct /Script/Engine.DrawToRenderTargetContext'))
            local brushes={}
            for i,rgb in ipairs(pigments) do
                local tint=style(model,rgb[1],rgb[2],rgb[3],1)
                local brush=assert(model.pen_render:CreateRenderTarget2D(map.pawn,4,4,3,tint,false,false))
                model.pen_render:ClearRenderTarget2D(map.pawn,brush,tint)
                brushes[i-1]=brush
                if model.resources then model.resources:KeepInkBrush(i-1,brush) end
            end
            model.pen_brushes=brushes;model.pen_black=brushes[0]
            if model.resources then model.resources.InkBrush=model.pen_black end
            model.ink_redraw=true
        end
        if model.ink_redraw then redraw(map,model);model.ink_redraw=false end
    end
    function m.restore_pencil(map,model)
        if not m.load_pencil(map,model) then return end
        if not model.pen_black or model.ink_redraw then
            local ok,err=pcall(layer,map,model)
            if not ok then report(model,'redraw_failed: '..tostring(err));return end
            if model.ink_status=='restored' then report(model,'shown') end
        end
    end
    local misc='/Game/Assets/Items/Misc/00_Materials/MI_ItMi_Smith_'
    local gold=misc..'Gold.MI_ItMi_Smith_Gold'
    -- Axial dimensions in cm. A light backing around the dark nib keeps its
    -- silhouette readable against both black ink and the pale paper.
    local pieces={
        {'Cylinder',-4,16,1.30,misc..'IronWood.MI_ItMi_Smith_IronWood'},
        {'Cone',5,2,1.55,nil,{.65,.46,.26}},
        {'Cylinder',-13.25,2.5,1.36,nil,{.50,.12,.08}},
        {'Cone',5.64,.72,.66,'/Game/Assets/Items/Material/00_Materials/MI_ItMi_Smith_Obsidian.MI_ItMi_Smith_Obsidian'},
        {'Cylinder',3.86,.28,1.49,gold},
        {'Cylinder',-11.84,.32,1.48,gold},
    }
    local function part(map,model,piece)
        local name=piece[1]
        local mesh=assert(model.asset('StaticMesh',folder..name..'.'..name))
        local node=add_component(map,model,'Class /Script/Engine.StaticMeshComponent')
        assert(node:SetStaticMesh(mesh))
        if piece[5] then
            node:SetMaterial(0,assert(model.asset('MaterialInstanceConstant',piece[5])))
        else
            local parent=assert(model.asset('Material','/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial'))
            local mat=assert(node:CreateDynamicMaterialInstance(0,parent,'None'))
            local rgb=piece[6]
            mat:SetVectorParameterValue('Color',style(model,rgb[1],rgb[2],rgb[3],1))
            mat:SetScalarParameterValue('Roughness',.90)
        end
        node:SetCastShadow(true)
        return node
    end
    function m.pencil(map,right,free,now)
        local model=map.ink
        if map.pen_toggle then
            map.pen_on=free and not map.pen_on;map.pen_toggle=nil
            pcall(json.dump_file,'gothic_vr_pencil.json',{stage=not free and 'right_hand_occupied' or map.pen_on and 'requested' or 'stowed'},0)
        end
        if not free then map.pen_on=false end
        if not map.pen_on then
            if model.pen_visible then
                for _,node in ipairs(model.pen_parts) do node:SetVisibility(false,false) end
                model.pen_visible=false;model.last_tip=nil;model.palette_contact=nil;save(model)
            end
            return
        end
        if not model.pen_parts then
            local before=#model.nodes
            local ok,parts=pcall(function()
                local nodes={}
                for i,piece in ipairs(pieces) do nodes[i]=part(map,model,piece) end
                return nodes
            end)
            if not ok then
                for i=#model.nodes,before+1,-1 do
                    pcall(function()model.nodes[i]:K2_DestroyComponent(model.owner)end);model.nodes[i]=nil
                end
                map.pen_on=false;error(parts)
            end
            model.pen_parts=parts
            for _,node in ipairs(parts) do node:K2_AttachToComponent(right.obj,right.wrist,1,1,1,false) end
        end
        color_nib(model,model.ink_color or 0)
        local hand=right.obj
        local a=hand:GetSocketLocation('index_03_r')
        local b=hand:GetSocketLocation('thumb_03_r')
        local w=hand:GetSocketLocation('thumb_01_r')
        local dx,dy,dz=(a.X+b.X)/2-w.X,(a.Y+b.Y)/2-w.Y,(a.Z+b.Z)/2-w.Z
        local len=math.sqrt(dx*dx+dy*dy+dz*dz)
        if len<1 then model.last_tip=nil;return end
        dx,dy,dz=dx/len,dy/len,dz/len
        -- Tilt in hand space so the eraser stays above the back of the
        -- hand even when the player rolls the wrist to write sideways.
        local knuckle=hand:GetSocketLocation('index_01_r')
        local little=hand:GetSocketLocation('pinky_01_r')
        local wrist=hand:GetSocketLocation(right.wrist)
        local fx,fy,fz=knuckle.X-wrist.X,knuckle.Y-wrist.Y,knuckle.Z-wrist.Z
        local sx,sy,sz=little.X-knuckle.X,little.Y-knuckle.Y,little.Z-knuckle.Z
        local nx,ny,nz=fy*sz-fz*sy,fz*sx-fx*sz,fx*sy-fy*sx
        local parallel=nx*dx+ny*dy+nz*dz
        nx,ny,nz=nx-parallel*dx,ny-parallel*dy,nz-parallel*dz
        local n=math.sqrt(nx*nx+ny*ny+nz*nz)
        local tx,ty,tz=(a.X+b.X)/2,(a.Y+b.Y)/2,(a.Z+b.Z)/2
        if n>.01 then
            nx,ny,nz=nx/n,ny/n,nz/n
            -- Pivot at the visible nib so the writing point stays where the
            -- player calibrated it. Bring the eraser towards the thumb side.
            tx=tx+6*(.80901699*dx-.58778525*nx)
            ty=ty+6*(.80901699*dy-.58778525*ny)
            tz=tz+6*(.80901699*dz-.58778525*nz)
            local lx,ly,lz=ny*dz-nz*dy,nz*dx-nx*dz,nx*dy-ny*dx
            if lx*sx+ly*sy+lz*sz<0 then lx,ly,lz=-lx,-ly,-lz end
            -- 38 degrees from the palm axis, 4 degrees across the hand.
            dx=.99756405*(.78801075*dx-.61566148*nx)+.06975647*lx
            dy=.99756405*(.78801075*dy-.61566148*ny)+.06975647*ly
            dz=.99756405*(.78801075*dz-.61566148*nz)+.06975647*lz
        else
            tx,ty,tz=tx+6*dx,ty+6*dy,tz+6*dz
        end
        local function at(d) return vec(tx+(d-6)*dx,ty+(d-6)*dy,tz+(d-6)*dz) end
        local rot=model.math:MakeRotFromZ(vec(dx,dy,dz))
        for i,node in ipairs(model.pen_parts) do
            local piece=pieces[i]
            local diameter=piece[4]/100
            local tr=model.math:MakeTransform(at(piece[2]),rot,vec(diameter,diameter,piece[3]/100))
            node:K2_SetWorldTransform(tr,false,model.hit,true)
            if not model.pen_visible then node:SetVisibility(true,false) end
        end
        if not model.pen_visible then pcall(json.dump_file,'gothic_vr_pencil.json',{stage='in_hand',parts=#model.pen_parts},0) end
        model.pen_visible=true
        local pose=map.paper:K2_GetComponentToWorld()
        local function uv(d)
            local tip=model.math:InverseTransformLocation(pose,at(d))
            local sample=model.curved and model.bridge:PaperUVAt(tip.X,tip.Y)
            local u,v=sample and sample.X or (tip.X+13.5)/26.7,sample and sample.Y or (tip.Y+9)/18
            if u<0 or u>1 or v<0 or v>1 then return end
            local z=sample and sample.Z or 1.9
            local continuing=d>0 and model.last_tip~=nil
            local depth=z-tip.Z
            if not P.on_paper(depth,continuing) then return end
            local display_u,display_v=u,v
            if model.bounds then u,v=m.coordinates(model,u,v,true) end
            return u*width,v*height,display_u,display_v
        end
        local x,y,display_u,display_v=uv(6)
        if x then
            local chosen=P.palette_at(display_u,display_v)
            if chosen~=nil then
                model.palette_contact=true;model.last_tip=nil;model.last_erase=nil
                if m.load_pencil(map,model) and chosen~=(model.ink_color or 0)
                    and model.ink_store:ChangeInkColor(model.ink_generation,model.id,chosen) then
                    model.ink_color=chosen
                    color_nib(model,chosen)
                    layer(map,model)
                    local rt,w,h=m.paper_canvas(map,model)
                    local out={}
                    model.pen_render:BeginDrawCanvasToRenderTarget(map.pawn,rt,out,v2(model,0,0),model.pen_ctx)
                    local ok,err=pcall(m.draw_palette,model,out.result,w,h)
                    model.pen_render:EndDrawCanvasToRenderTarget(map.pawn,model.pen_ctx)
                    if not ok then error(err) end
                end
                return
            end
            if model.palette_contact then return end
        else
            model.palette_contact=nil
        end
        local erase=false
        if not x then x,y=uv(-14.5);erase=true end
        if not x then model.last_tip=nil;model.last_erase=nil;if model.dirty then save(model) end;return end
        if erase and model.last_erase and (x-model.last_erase[1])^2+(y-model.last_erase[2])^2<1 then return end
        model.last_erase=erase and {x,y} or nil
        if not m.load_pencil(map,model) then return end
        layer(map,model)
        local first=#model.lines+1
        local lines,changed,last=P.contact(model.lines,x,y,erase,model.last_tip,model.ink_color)
        model.lines,model.last_tip=lines,last
        if changed then
            if not model.dirty then model.append_from=first end
            if erase then model.append_from=nil end
            model.dirty=true;save(model)
            model.ink_redraw=true
            if erase then redraw(map,model) else redraw(map,model,first) end
            model.ink_redraw=false
        end
    end
end
return P
