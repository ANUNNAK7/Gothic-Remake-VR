-- Draw inside the same W_PauseMenu tree that UEVR presents to the headset.
local Pause={}
local i18n=require('gothic_i18n')
local function down(mask,bit)return math.floor(mask/bit)%2==1 end
function Pause.new(api,live,backend)
    local m={block=0,last=0}
    local classes={}
    local function cls(path)
        if not classes[path] then classes[path]=assert(api:find_uobject(path),path) end
        return classes[path]
    end
    local function obj(name)return cls('Class /Script/'..name)end
    local function cdo(name)return obj(name):get_class_default_object()end
    local function vec(x,y)
        local v=StructObject.new(cls('ScriptStruct /Script/CoreUObject.Vector2D'));v.X=x;v.Y=y;return v
    end
    local function rgba(r,g,b,a)
        local v=StructObject.new(cls('ScriptStruct /Script/CoreUObject.LinearColor'));v.R=r;v.G=g;v.B=b;v.A=a;return v
    end
    local function spawn(name)
        return assert(cdo('Engine.GameplayStatics'):SpawnObject(obj('UMG.'..name),m.root.WidgetTree))
    end
    local function place(canvas,widget,x,y,w,h)
        local slot=assert(canvas:AddChildToCanvas(widget))
        slot:SetPosition(vec(x,y));slot:SetSize(vec(w,h))
        return slot
    end
    local function art(parent,name,x,y,w,h,tone)
        local tex=m.text:MenuArt(name)
        if not live(tex) then return end
        local image=spawn('Image')
        image:SetVisibility(3)
        image:SetBrushFromTexture(tex,false)
        if tone then image:SetColorAndOpacity(tone) end
        return image,place(parent,image,x,y,w,h)
    end
    local function label(parent,key,x,y,w,h,size,tone,align)
        local text=spawn('TextBlock')
        m.text:StyleCaption(text,size,tone)
        if key then
            m.captions[key]=text
            m.text:SetSectionCaption(text,i18n.text('pause_'..key,m.lang))
        end
        local fit=spawn('ScaleBox')
        fit:SetVisibility(3)
        fit:SetStretch(2)
        fit:SetStretchDirection(1)
        local content=assert(fit:SetContent(text))
        content:SetHorizontalAlignment(align or 1)
        content:SetVerticalAlignment(2)
        place(parent,fit,x,y,w-6,h-2)
        return text
    end
    local function background(canvas,x,y,w,h,color)
        local sheet=spawn('Border')
        sheet:SetBrushColor(color)
        sheet:SetVisibility(3)
        return place(canvas,sheet,x,y,w,h)
    end
    local function hitbox(canvas,x,y,w,h)
        local button=spawn('Button')
        button:SetBackgroundColor(rgba(0,0,0,0))
        place(canvas,button,x,y,w,h)
        return button
    end
    function m.close(abandon)
        local layer=m.layer
        m.root=nil;m.host=nil;m.layer=nil;m.hint=nil;m.panel=nil;m.box=nil;m.status=nil
        m.layer_slot=nil;m.hint_slot=nil;m.panel_slot=nil;m.shade=nil;m.shade_slot=nil;m.text=nil
        m.rows=nil;m.queue={};m.selected=1;m.dir=0;m.open=false;m.ready=false;m.want_open=false;m.want_back=false
        m.captions=nil;m.lang=nil;m.rendered=nil;m.values=nil;m.entry=nil;m.pressed=nil
        m.geometry=nil;m.poll=0;m.clock=nil;m.row_focus=nil;m.focus_slot=nil;m.pointer=nil;m.keys=nil
        m.buttons=nil;m.measure=nil;m.note=nil;m.result=nil;m.tip=nil;m.done=nil;m.cancel=nil;m.mode=nil;m.previous=nil;m.view=nil
        if not abandon and live(layer) then pcall(function()layer:RemoveFromParent()end) end
    end
    local function mount(root,main)
        m.root=root;m.main=main
        local host=root.WidgetTree.RootWidget
        for i=1,12 do
            if host:is_a(obj('UMG.CanvasPanel')) or host:is_a(obj('UMG.Overlay')) then break end
            assert(host:GetChildrenCount()==1,'menu canvas not found')
            host=host:GetChildAt(0)
        end
        m.host=host
        m.lang=i18n.language();m.captions={}
        m.text=cls('ASClass /Script/Angelscript.GothicVRRecipeCards'):get_class_default_object()
        m.layer=spawn('CanvasPanel');m.layer:SetVisibility(4)
        if host:is_a(obj('UMG.CanvasPanel')) then
            m.layer_slot=assert(host:AddChildToCanvas(m.layer));m.layer_slot:SetZOrder(999)
        else
            local slot=assert(host:AddChildToOverlay(m.layer));slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
        end
        m.hint=spawn('CanvasPanel');m.hint:SetVisibility(4);m.hint:SetRenderTransformPivot(vec(0,0))
        m.hint_slot=place(m.layer,m.hint,0,0,392,66)
        art(m.hint,'back',10,4,372,58,rgba(1,1,1,.85))
        art(m.hint,'frame',0,0,392,66)
        label(m.hint,'hint',50,5,300,56,18,0,2)
        m.entry=hitbox(m.hint,8,2,376,62)
        m.shade=spawn('Border');m.shade:SetBrushColor(rgba(.004,.003,.002,.82))
        m.shade_slot=place(m.layer,m.shade,0,0,1,1);m.shade:SetVisibility(1)
        m.panel=spawn('CanvasPanel');m.panel:SetRenderTransformPivot(vec(0,0))
        m.panel_slot=place(m.layer,m.panel,0,0,888,750)
        if not art(m.panel,'back',0,0,888,750) then background(m.panel,0,0,888,750,rgba(.019,.013,.009,.97)) end
        label(m.panel,'title',38,11,818,54,30,1,2)
        art(m.panel,'line',42,65,804,19,rgba(.88,.52,.28,1))
        art(m.panel,'footer',32,684,824,54)
        m.view=spawn('CanvasPanel');place(m.panel,m.view,0,0,888,750)
        local controls=backend()
        -- Fit the list between the title separator and the footer. The pointer,
        -- text and focus frame use the same row bounds at every viewport scale.
        m.pitch=math.min(49,math.floor((684-88)/controls.count))
        local h=m.pitch-2
        m.row_focus=background(m.view,30,88,733,h,rgba(.18,.075,.028,.64))
        local _,slot=art(m.view,'focus',24,88,832,h)
        m.focus_slot=slot
        m.rows={};m.values={};m.rendered={};m.buttons={}
        for i=1,controls.count do
            local y=88+(i-1)*m.pitch
            m.rows[i]=label(m.view,nil,55,y,460,h,21,0)
            m.values[i]=label(m.view,nil,512,y,240,h,20,1,3)
            m.buttons[i]=hitbox(m.view,25,y,822,h)
        end
        m.keys=label(m.view,nil,55,684,590,54,18,2,1)
        m.measure=spawn('CanvasPanel');place(m.panel,m.measure,0,0,888,750)
        art(m.measure,'diamond',411,182,66,66)
        m.note=label(m.measure,nil,40,268,816,67,26,0,2)
        m.result=label(m.measure,nil,45,345,806,74,28,1,2)
        m.tip=label(m.measure,nil,45,449,806,52,19,2,2)
        label(m.panel,'back',669,687,138,47,18,1,3)
        m.cancel=hitbox(m.panel,646,684,193,51)
        m.measure:SetVisibility(1)
        m.panel:SetVisibility(1)
    end
    -- A button pressed in this panel belongs to it until physically released,
    -- even if the native pause was dismissed between two polls.
    function m.input(g,root)
        local bits=g.wButtons or 0
        local last=m.last;m.last=bits
        local pressed=m.ready and root==m.root and root~=nil
        local own=pressed and (m.open or m.want_open)
        if pressed and not own and down(bits,128) and not down(last,128) then
            m.want_open=true;own=true
        elseif own then
            local x,y=g.sThumbRX or 0,g.sThumbRY or 0
            if math.max(math.abs(g.sThumbLX or 0),math.abs(g.sThumbLY or 0))>math.max(math.abs(x),math.abs(y)) then x,y=g.sThumbLX or 0,g.sThumbLY or 0 end
            local dir=0
            if math.max(math.abs(x),math.abs(y))>17000 then
                if math.abs(x)>math.abs(y) then dir=x>0 and 4 or 3 else dir=y>0 and 1 or 2 end
            end
            if down(bits,8192) and not down(last,8192) or down(bits,32768) and not down(last,32768) then m.want_back=true;m.queue={}
            elseif not m.want_back and #m.queue<8 then
                if dir~=0 and dir~=m.dir then m.queue[#m.queue+1]=dir end
                if down(bits,4096) and not down(last,4096) then m.queue[#m.queue+1]=5 end
            end
            m.dir=dir
        end
        if not own and m.block==0 and not m.axes then return false end
        local function axis(field,limit)
            if own then m[field]=math.abs(g[field] or 0)>limit
            elseif m[field] and math.abs(g[field] or 0)<=limit then m[field]=false end
            if own or m[field] then g[field]=0 end
        end
        if own then m.block=bits;g.wButtons=0
        elseif m.block~=0 then
            local held=0
            local bit=1
            while bit<=m.block do
                if down(m.block,bit) and down(bits,bit) then held=held+bit end
                bit=bit*2
            end
            m.block=held;g.wButtons=bits-held
        end
        if own or m.axes then
            axis('sThumbLX',8500);axis('sThumbLY',8500);axis('sThumbRX',8500);axis('sThumbRY',8500)
            axis('bLeftTrigger',40);axis('bRightTrigger',40)
            m.axes=m.sThumbLX or m.sThumbLY or m.sThumbRX or m.sThumbRY or m.bLeftTrigger or m.bRightTrigger
        end
        return own
    end
    function m.failed(root)
        m.close();m.retry_root=root;m.retry_in=1
    end
    local function caption(widget,key,value)
        if m.rendered[key]~=value then m.text:SetSectionCaption(widget,value);m.rendered[key]=value end
    end
    local function show(open)
        m.open=open;m.want_open=false;m.want_back=false;m.dir=0
        m.hint:SetVisibility(open and 1 or 4)
        m.shade:SetVisibility(open and 0 or 1)
        m.panel:SetVisibility(open and 4 or 1)
        m.poll=0;m.selected=1;m.previous=nil
    end
    local function measuring(value)
        m.mode=value;m.poll=0
        m.view:SetVisibility(value and 1 or 4)
        m.measure:SetVisibility(value and 4 or 1)
        m.done=nil
    end
    function m.tick(root,dt,main)
        local now=os.clock()
        dt=math.max(dt or 0,m.clock and now-m.clock or 0)
        if m.retry_root~=root then m.retry_root=nil;m.retry_in=nil end
        if m.retry_in then
            m.retry_in=m.retry_in-dt
            if m.retry_in>0 then return end
            m.retry_in=nil;m.retry_root=nil
        end
        if m.root~=root then m.close() end
        if not live(root) then return end
        if not m.layer then mount(root,main) end
        m.clock=now
        m.poll=(m.poll or 0)-dt
        local controls=backend()
        local pointer
        if not m.open then
            if m.entry:IsPressed() then pointer='entry' end
        elseif not m.mode then
            for i,button in ipairs(m.buttons) do if button:IsPressed() then pointer=i;break end end
        end
        if m.open and m.cancel:IsPressed() then pointer='back' end
        if pointer and pointer~=m.pointer then
            if pointer=='entry' then m.want_open=true
            elseif pointer=='back' then m.want_back=true
            else
                if type(pointer)=='number' then m.selected=pointer end
                m.queue[#m.queue+1]=5
            end
        end
        m.pointer=pointer
        if m.want_open then show(true) end
        if m.want_back then
            m.want_back=false;m.queue={}
            if m.mode then measuring(false) else show(false) end
        end
        if m.mode then
            if m.done then
                m.done=m.done-dt
                if m.done<=0 or m.queue[1]==5 then measuring(false) end
            else
                local lang=i18n.language()
                local status,left,right=controls.meter:tick(dt)
                local names
                if status=='ready' then
                    controls.accept(left,right)
                    m.done=3
                    names=string.format('%s  %.1f   ·   %s  %.1f %s',i18n.text('vr_left',lang),left,i18n.text('vr_right',lang),right,i18n.text('cm',lang))
                end
                caption(m.note,'instruction',names or i18n.text('vr_wait',lang))
                caption(m.result,'result',status=='wait' and '' or i18n.text('vr_'..status,lang))
                caption(m.tip,'tip',i18n.text(m.done and 'vr_reach_note' or 'vr_auto',lang))
            end
            if #m.queue>0 then m.queue={} end
        end
        if m.poll>0 and #m.queue==0 then return end
        m.poll=.15
        local lang=i18n.language()
        if m.lang~=lang then
            m.lang=lang
            for key,widget in pairs(m.captions) do m.text:SetSectionCaption(widget,i18n.text('pause_'..key,lang)) end
        end
        local size=cdo('UMG.SlateBlueprintLibrary'):GetLocalSize(m.host:GetCachedGeometry())
        if size.X<=100 or size.Y<=80 then m.ready=false;return end
        if not m.geometry or m.geometry.X~=size.X or m.geometry.Y~=size.Y then
            local k=math.min(size.X*.9/888,size.Y*.92/750,1.5)
            local hk=math.min(size.X*.36/392,size.Y*.09/66,1.35)
            if m.layer_slot then m.layer_slot:SetSize(vec(size.X,size.Y)) end
            m.shade_slot:SetSize(vec(size.X,size.Y))
            m.panel_slot:SetPosition(vec((size.X-888*k)/2,(size.Y-750*k)/2))
            m.panel:SetRenderScale(vec(k,k))
            m.hint_slot:SetPosition(vec(size.X*.96-392*hk,main and size.Y*.075 or size.Y*.9-66*hk))
            m.hint:SetRenderScale(vec(hk,hk));m.geometry={X=size.X,Y=size.Y}
        end
        m.ready=true
        if not m.open or m.mode then return end
        for _,cmd in ipairs(m.queue) do
            local id=controls.order and controls.order[m.selected] or m.selected
            if cmd==1 then m.selected=math.max(1,m.selected-1)
            elseif cmd==2 then m.selected=math.min(controls.count,m.selected+1)
            elseif id==9 and cmd==5 then
                caption(m.note,'instruction',i18n.text('vr_wait',lang))
                caption(m.result,'result','')
                caption(m.tip,'tip',i18n.text('vr_auto',lang))
                controls.meter:start();measuring(true);break
            elseif cmd==5 or id<=5 or id>=8 and id~=9 then controls.change(id,cmd==3 and -1 or 1) end
        end
        if #m.queue>0 then m.queue={} end
        if m.previous~=m.selected then
            local y=88+(m.selected-1)*m.pitch
            m.row_focus:SetPosition(vec(30,y))
            if m.focus_slot then m.focus_slot:SetPosition(vec(24,y)) end
            m.previous=m.selected
        end
        caption(m.keys,'keys',controls.hint(controls.order and controls.order[m.selected] or m.selected,lang))
        for i,row in ipairs(m.rows) do
            local id=controls.order and controls.order[i] or i
            caption(row,i,controls.name(id,lang))
            caption(m.values[i],-i,controls.value(id,lang))
        end
    end
    return m
end
return Pause
