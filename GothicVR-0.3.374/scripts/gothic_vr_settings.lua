-- Shared player controls for the pause menu and LuaLoader. All values are read
-- from the owners used by gameplay and by the existing Optimizer.
local S={}
local i18n=require('gothic_i18n')
local t=i18n.text
local names={'graphics','height','turn','fire','fps','recenter','reset_cal'}
local profiles={false,'Optimizer','Optimizer + DLSS 58%','Optimizer + DLSS 50%'}
local function language(lang)
    if type(lang)=='boolean' then return lang and 'ru' or 'en' end
    return lang or i18n.language()
end
function S.new(cfg,perf,graphics,persist,recenter,refresh,eye_base,runtime_status)
    local drawing,dirty=false,false
    local function save()if drawing then dirty=true else persist() end end
    local self={count=7}
    local calibration={}
    for _,k in ipairs({'height','forward','body_turn_limit','hx','hy','hz','rhx','rhy','rhz','wx','wy','wz','rx','ry','rz'}) do
        calibration[k]=cfg[k]
    end
    function self.value(i,requested_language)
        local lang=language(requested_language)
        if i==1 then
            local api=graphics()
            if not api then return t('unavailable',lang) end
            local index,state=api.get()
            local name=index==1 and t('game_settings',lang) or profiles[index] or t('custom',lang)
            if state=='pending' then return name..' …' end
            if state=='error' then return name..' ('..t('error',lang)..')' end
            return name
        elseif i==2 then
            local base=eye_base()
            if base then return string.format('%.1f %s (%+.1f)',base+cfg.height,t('cm',lang),cfg.height) end
            return string.format('%+.1f %s',cfg.height,t('cm',lang))
        elseif i==3 then return string.format('%.0f°',cfg.body_turn_limit)
        elseif i==4 or i==5 then
            local on=(i==4 and cfg.distant_fires) or (i==5 and perf.enabled)
            return t(on and 'on' or 'off',lang)
        end
        return ''
    end
    function self.name(i,requested_language)
        local lang=language(requested_language)
        if i==2 and eye_base() then return t('standing',lang) end
        return t(names[i],lang)
    end
    function self.change(i,step)
        if i==1 then
            local api=graphics()
            if not cfg.enabled or not api then return end
            local current=api.get()
            api.select(((current or (step<0 and 1 or 0))-1+step)%#profiles+1)
        elseif i==2 then cfg.height=math.max(-150,math.min(200,cfg.height+step));save()
        elseif i==3 then cfg.body_turn_limit=math.max(35,math.min(85,cfg.body_turn_limit+step));save()
        elseif i==4 then cfg.distant_fires=not cfg.distant_fires;save()
        elseif i==5 then perf.enabled=not perf.enabled;cfg.public_show_fps=perf.enabled;save()
        elseif i==6 then recenter()
        elseif i==7 then
            for key,default in pairs(calibration) do cfg[key]=default end
            refresh();recenter();save()
        end
    end
    function self.draw(_,can_center)
        drawing=true
        local lang=i18n.language()
        imgui.text(t('pause_title',lang))
        local runtime=runtime_status and runtime_status(lang)
        if runtime then imgui.text(runtime) end
        local title=self.name(1,lang)
        imgui.text(title..'  '..self.value(1,lang))
        if imgui.button(t('prev',lang)) then self.change(1,-1) end
        if imgui.same_line then imgui.same_line()end
        if imgui.button(t('next',lang)) then self.change(1,1) end
        local base=eye_base()
        local changed,val
        if base then
            changed,val=imgui.slider_float(self.name(2,lang)..', '..t('cm',lang),base+cfg.height,base-150,base+200)
            if changed then cfg.height=val-base end
        else
            changed,val=imgui.slider_float(t('height',lang)..', '..t('cm',lang),cfg.height,-150,200)
            if changed then cfg.height=val end
        end
        if changed then save() end
        if imgui.button(t('lower',lang)) then self.change(2,-1)end
        if imgui.same_line then imgui.same_line()end
        if imgui.button(t('raise',lang)) then self.change(2,1)end
        changed,val=imgui.slider_float(t('turn_deg',lang),cfg.body_turn_limit,35,85)
        if changed then cfg.body_turn_limit=val;save()end
        for i=4,5 do
            local on=(i==4 and cfg.distant_fires) or (i==5 and perf.enabled)
            if imgui.checkbox(self.name(i,lang),on) then self.change(i,1) end
        end
        if can_center and imgui.button(self.name(6,lang)) then self.change(6,1) end
        if imgui.button(self.name(7,lang)) then self.change(7,1) end
        drawing=false
        if dirty then dirty=false;persist() end
    end
    return self
end
return S
