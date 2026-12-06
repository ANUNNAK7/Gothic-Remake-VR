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
    local function label(parent,key,x,y,w,h)
        local text=spawn('TextBlock')
        m.text:SetSectionCaption(text,key~='' and i18n.text('pause_'..key,m.lang) or '')
        if key~='' then m.captions[key]=text end
        local fit=spawn('ScaleBox')
        fit:SetVisibility(3) -- HitTestInvisible
        fit:SetStretch(2) -- ScaleToFit
        fit:SetStretchDirection(1) -- DownOnly
        local content=assert(fit:SetContent(text))
        content:SetHorizontalAlignment(1)
        content:SetVerticalAlignment(2)
        -- Slate re-measures hinted glyphs after applying the viewport DPI.
        place(parent,fit,x,y,w*.93,h-2)
        return text
    end
    local function background(canvas,x,y,w,h)
        local sheet=spawn('Border')
        sheet:SetBrushColor(rgba(.032,.025,.019,.98))
        return place(canvas,sheet,x,y,w,h)
    end
    function m.close()
        local layer=m.layer
        m.root=nil;m.host=nil;m.layer=nil;m.hint=nil;m.panel=nil;m.box=nil;m.status=nil
        m.layer_slot=nil;m.hint_slot=nil;m.panel_slot=nil;m.shade=nil;m.shade_slot=nil;m.text=nil
        m.rows=nil;m.queue={};m.selected=1;m.dir=0;m.open=false;m.ready=false;m.want_open=false;m.want_back=false
        m.captions=nil;m.lang=nil;m.rendered=nil
        m.geometry=nil;m.old_state=nil;m.old_status=nil;m.poll=0
        if live(layer) then pcall(function()layer:RemoveFromParent()end) end
    end
    local function mount(root)
        m.root=root
        local host=root.WidgetTree.RootWidget
        for i=1,12 do
            if host:is_a(obj('UMG.CanvasPanel')) or host:is_a(obj('UMG.Overlay')) then break end
            assert(host:GetChildrenCount()==1,'pause canvas not found')
            host=host:GetChildAt(0)
        end
        m.host=host
        m.lang=i18n.language();m.captions={}
        local bridge=cls('ASClass /Script/Angelscript.GothicVRRecipeCards')
        m.text=bridge:get_class_default_object()
        m.layer=spawn('CanvasPanel');m.layer:SetVisibility(3)
        if host:is_a(obj('UMG.CanvasPanel')) then
            m.layer_slot=assert(host:AddChildToCanvas(m.layer));m.layer_slot:SetZOrder(999)
        else
            m.layer_slot=nil
            local slot=assert(host:AddChildToOverlay(m.layer));slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
        end
        m.hint=spawn('CanvasPanel');m.hint:SetRenderTransformPivot(vec(0,0))
        m.hint_slot=place(m.layer,m.hint,0,0,520,60)
        background(m.hint,0,0,520,60);label(m.hint,'hint',18,10,490,45)
        m.shade=spawn('Border');m.shade:SetBrushColor(rgba(.018,.014,.012,.97))
        m.shade_slot=place(m.layer,m.shade,0,0,1,1);m.shade:SetVisibility(1)
        m.panel=spawn('CanvasPanel');m.panel:SetRenderTransformPivot(vec(0,0))
        m.panel_slot=place(m.layer,m.panel,0,0,780,550)
        background(m.panel,0,0,780,550)
        label(m.panel,'title',24,16,555,50)
        m.rows={};m.rendered={}
        for i=1,7 do m.rows[i]=label(m.panel,'',24,74+(i-1)*58,735,52) end
        label(m.panel,'keys',24,490,735,52)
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
            local dir=0
            if math.max(math.abs(x),math.abs(y))>17000 then
                if math.abs(x)>math.abs(y) then dir=x>0 and 4 or 3 else dir=y>0 and 1 or 2 end
            end
            if down(bits,8192) and not down(last,8192) then m.want_back=true;m.queue={}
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
    function m.tick(root,dt)
        if m.retry_root~=root then m.retry_root=nil;m.retry_in=nil end
        if m.retry_in then
            m.retry_in=m.retry_in-dt
            if m.retry_in>0 then return end
            m.retry_in=nil;m.retry_root=nil
        end
        if m.root~=root then m.close() end
        if not live(root) then return end
        if not m.layer then mount(root) end
        m.poll=(m.poll or 0)-dt
        if m.want_open then m.open=true;m.selected=1;m.dir=0;m.want_open=false;m.poll=0 end
        if m.want_back then m.open=false;m.want_back=false;m.queue={};m.poll=0 end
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
            local k=math.min(size.X*.86/780,size.Y*.86/550,1.4)
            local hk=math.min(size.X*.43/520,size.Y*.08/60,1.2)
            if m.layer_slot then m.layer_slot:SetSize(vec(size.X,size.Y)) end
            m.shade_slot:SetSize(vec(size.X,size.Y))
            m.panel_slot:SetPosition(vec((size.X-780*k)/2,(size.Y-550*k)/2))
            m.panel:SetRenderScale(vec(k,k))
            m.hint_slot:SetPosition(vec(size.X*.96-520*hk,size.Y*.92-60*hk))
            m.hint:SetRenderScale(vec(hk,hk));m.geometry={X=size.X,Y=size.Y}
        end
        m.ready=true
        m.layer:SetVisibility(m.open and 0 or 3);m.shade:SetVisibility(m.open and 0 or 1)
        m.hint:SetVisibility(m.open and 1 or 3);m.panel:SetVisibility(m.open and 3 or 1)
        if not m.open then return end
        local controls=backend()
        for _,cmd in ipairs(m.queue) do
            if cmd==1 then m.selected=math.max(1,m.selected-1)
            elseif cmd==2 then m.selected=math.min(controls.count,m.selected+1)
            elseif cmd==5 or m.selected<=5 then controls.change(m.selected,cmd==3 and -1 or 1) end
        end
        m.queue={}
        for i,row in ipairs(m.rows) do
            local str=(i==m.selected and '›  ' or '    ')..controls.name(i,lang)..'   '..controls.value(i,lang)
            if m.rendered[i]~=str then m.text:SetSectionCaption(row,str);m.rendered[i]=str end
        end
    end
    return m
end
return Pause
