-- Coordinates in the ink texture, independent of hand pose and paper scale.
local Quill=require('gothic_writing_quill')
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
function P.contact(lines,x,y,erase,last,color,pressure)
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
        lines[#lines+1]={a+(x-a)*(i-1)/steps,b+(y-b)*(i-1)/steps,a+(x-a)*i/steps,b+(y-b)*i/steps,color or 0,pressure or 0}
    end
    return lines,true,{x,y}
end
-- The two Y coordinates use only ten bits. Preserve all existing
-- color bits; pressure zero retains the original five-pixel opaque line.
function P.encode(lines,first)
    local data={}
    for i=first or 1,#lines do
        local l=lines[i]
        local c,p=l[5] or 0,l[6] or 0
        data[#data+1]=string.format('%03x%03x%03x%03x',math.floor(l[1]+.5)+(c%2)*2048,
            math.floor(l[2]+.5)+(math.floor(c/2)%2)*2048+(p%2)*1024,
            math.floor(l[3]+.5)+math.floor(c/4)*2048,math.floor(l[4]+.5)+math.floor(p/2)*1024)
    end
    return table.concat(data)
end
function P.decode(data)
    if type(data)~='string' then return end
    data=data:gsub('%z+$','')
    if #data>192000 or #data%12~=0 or data:find('[^0-9a-f]') then return end
    local lines={}
    for i=1,#data,12 do
        local l={}
        for n=0,3 do l[n+1]=tonumber(data:sub(i+n*3,i+n*3+2),16) end
        l[5]=math.floor(l[1]/2048)+2*math.floor(l[2]/2048)+4*math.floor(l[3]/2048)
        l[6]=math.floor(l[2]/1024)%2+2*math.floor(l[4]/1024)
        l[1],l[2],l[3],l[4]=l[1]%2048,l[2]%1024,l[3]%2048,l[4]%1024
        if l[5]>5 or l[1]>1536 or l[3]>1536 or l[2]>864 or l[4]>864 then return end
        lines[#lines+1]=l
    end
    return lines
end
function P.pressure(depth)
    -- The map's back is offset toward -Z. SurfaceZ-tip.Z increases as
    -- the point enters the printed front, unlike the easel's signed gap.
    return 1+math.floor(6*math.max(0,math.min(1,depth/.9))+.5)
end
function P.stroke_style(p)
    if not p or p==0 then return 5,1 end
    return 1.6+(p-1)*.9,.28+(p-1)*.12
end
function P.on_paper(depth,continuing)
    return depth<=(continuing and 1.5 or .9) and depth>=-(continuing and .65 or .45)
end
function P.install(m,api,live,vec,cls,lib,v2,style,surface,add_component)
    local folder='/Engine/BasicShapes/'
    local width,height=1536,864
    -- Each coordinate fits in three hex digits. Appending a stroke crosses the
    -- reflection boundary with just its new segments; erasing replaces the sheet.
    local function report(model,stage)
        if model.ink_status==stage then return end
        model.ink_status=stage
        if json then pcall(json.dump_file,'gothic_vr_ink_storage.json',
            {stage=stage,sheet=model.id,segments=model.lines and #model.lines,generation=model.ink_generation},0) end
    end
    local function save(model)
        if not model.dirty or not live(model.ink_store) then return end
        local first=model.append_from or 1
        local data=P.encode(model.lines,first)
        local append=model.append_from~=nil
        local committed
        if model.commit_ink then committed=model.commit_ink(model,model.ink_generation,append,data)
        else committed=model.ink_store:ChangeInkSheet(model.ink_generation,model.id,append,data) end
        if committed then
            model.dirty=false;model.append_from=nil;report(model,'committed')
        else report(model,'write_rejected') end
    end
    m.save_pencil=save
    function m.draw_palette(model,canvas,w,h)
        if not model.pen_brushes or (model.document and not model.document_palette) then return end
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
                local p=l[6] or 0
                local size,alpha=P.stroke_style(p)
                local length=math.sqrt(dx*dx+dy*dy)+(p==0 and 4 or size*.8)*sx
                model.ink_tints=model.ink_tints or {}
                local tint=model.ink_tints[p]
                if not tint then tint=style(model,1,1,1,alpha);model.ink_tints[p]=tint end
                local brush=mask and model.pen_black or model.pen_brushes[l[5] or 0]
                canvas:K2_DrawTexture(brush,v2(model,(ax+bx-length)/2,(ay+by-size*sy)/2),
                    v2(model,length,size*sy),v2(model,0,0),v2(model,1,1),tint,p==0 and 0 or 2,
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
            lines=P.decode(data)
            if not lines then report(model,'invalid_payload');return false end
        end
        model.ink_color=generation>=0 and (model.document and model.document:SelectedColor() or model.ink_store:ReadInkColor(model.id)) or 0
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
    function m.pencil(map,right,free,now)
        local model=map.ink
        if map.pen_toggle then
            map.pen_on=free and not map.pen_on;map.pen_toggle=nil
            pcall(json.dump_file,'gothic_vr_pencil.json',{stage=not free and 'right_hand_occupied' or map.pen_on and 'requested' or 'stowed'},0)
        end
        if not free then map.pen_on=false end
        if model.document and (model.document_palette==true)~=(map.pen_on==true) then
            model.document_palette=map.pen_on==true
            model.ink_redraw=true
        end
        if not map.pen_on then
            if model.pen_visible then
                for _,node in ipairs(model.pen_parts) do node:SetVisibility(false,false) end
                model.pen_visible=false;model.last_tip=nil;model.palette_contact=nil;save(model)
            end
            return
        end
        local nib,tail=Quill.update(model,right,vec,function()
            return add_component(map,model,'Class /Script/Engine.StaticMeshComponent')
        end)
        if not nib then model.last_tip=nil;return end
        local pose=map.paper:K2_GetComponentToWorld()
        local function uv(point,writing)
            local tip=model.math:InverseTransformLocation(pose,point)
            local sample=model.curved and model.bridge:PaperUVAt(tip.X,tip.Y)
            local u,v=sample and sample.X or (tip.X+13.5)/26.7,sample and sample.Y or (tip.Y+9)/18
            if u<0 or u>1 or v<0 or v>1 then return end
            local z=sample and sample.Z or 1.9
            local continuing=writing and model.last_tip~=nil
            local depth=z-tip.Z
            if not P.on_paper(depth,continuing) then return end
            local display_u,display_v=u,v
            if model.bounds then u,v=m.coordinates(model,u,v,true) end
            return u*width,v*height,display_u,display_v,depth
        end
        local x,y,display_u,display_v,depth=uv(nib,true)
        if x then
            local chosen=P.palette_at(display_u,display_v)
            if chosen~=nil then
                model.palette_contact=true;model.last_tip=nil;model.last_erase=nil
                local changed=false
                if m.load_pencil(map,model) and chosen~=(model.ink_color or 0) then
                    if model.document then changed=model.document:PickColor(model.ink_generation,chosen)
                    else changed=model.ink_store:ChangeInkColor(model.ink_generation,model.id,chosen) end
                end
                if changed then
                    model.ink_color=chosen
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
        if not x then x,y=uv(tail,false);erase=true end
        if not x then model.last_tip=nil;model.last_erase=nil;if model.dirty then save(model) end;return end
        if erase and model.last_erase and (x-model.last_erase[1])^2+(y-model.last_erase[2])^2<1 then return end
        model.last_erase=erase and {x,y} or nil
        if not m.load_pencil(map,model) then return end
        layer(map,model)
        local first=#model.lines+1
        local lines,changed,last=P.contact(model.lines,x,y,erase,model.last_tip,model.ink_color,not erase and P.pressure(depth) or nil)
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
