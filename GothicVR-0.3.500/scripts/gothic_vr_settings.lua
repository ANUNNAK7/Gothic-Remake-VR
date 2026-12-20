-- Shared player controls for the pause menu and LuaLoader. All values are read
-- from the owners used by gameplay and by the existing Optimizer.
local S={}
local i18n=require('gothic_i18n')
local t=i18n.text
local min_turn,max_turn=30,85
local names={'graphics','height','turn','fire','vr_metrics','recenter','reset_cal','vr_mode','vr_measure','vr_left','vr_right','vr_floor',
    'vr_scheme','vr_roll_camera'}
local profiles={false,'Optimizer','Optimizer + DLSS 58%','Optimizer + DLSS 50%','VD / OFXR · 45 FPS'}
local function language(lang)
    if type(lang)=='boolean' then return lang and 'ru' or 'en' end
    return lang or i18n.language()
end
function S.new(cfg,perf,graphics,persist,recenter,refresh,eye_base,runtime_status,meter)
    local drawing,dirty=false,false
    local function save()if drawing then dirty=true else persist() end end
    local self={count=meter and #names or 7,meter=meter}
    if meter then self.order={8,2,12,9,10,11,13,14,1,5,4,3,6,7} end
    local calibration={body_turn_limit=min_turn}
    for _,k in ipairs({'height','forward','hx','hy','hz','rhx','rhy','rhz','wx','wy','wz','rx','ry','rz'}) do
        calibration[k]=cfg[k]
    end
    function self.accept(left,right)
        if not (left>=45 and left<=85 and right>=45 and right<=85) then return end
        cfg.arm_cm_l,cfg.arm_cm_r=left,right
        -- Allow a bent elbow and a little forward reach with either hand.
        if cfg.seated then cfg.seat_eye=math.min(80,math.floor(math.min(left,right)+8.5)) end
        recenter()
        save()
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
        elseif i==8 then return t(cfg.seated and 'vr_seated' or 'vr_standing',lang)
        elseif i==9 then return t('vr_start',lang)
        elseif i==10 or i==11 then
            local length=i==10 and cfg.arm_cm_l or cfg.arm_cm_r
            return length>0 and string.format('%.1f %s',length,t('cm',lang)) or t('vr_default',lang)
        elseif i==12 then return cfg.seated and string.format('%.0f %s',cfg.seat_eye,t('cm',lang)) or '—'
        elseif i==13 then return t(cfg.control_scheme==2 and 'vr_acrobatics' or 'vr_classic',lang)
        elseif i==14 then return cfg.control_scheme==2 and t(cfg.roll_camera and 'on' or 'off',lang) or '—'
        end
        return ''
    end
    function self.name(i,requested_language)
        local lang=language(requested_language)
        if i==2 and eye_base() then return t(cfg.seated and 'vr_eye_seated' or 'standing',lang) end
        return t(names[i],lang)
    end
    function self.hint(i,lang)
        if i==13 then return t(cfg.control_scheme==2 and 'vr_acrobatics_keys' or 'vr_classic_keys',lang) end
        if i==14 then return t(cfg.control_scheme==2 and 'vr_roll_hint' or 'vr_roll_requires',lang) end
        return t('pause_keys',lang)
    end
    function self.change(i,step)
        if i==1 then
            local api=graphics()
            if not cfg.enabled or not api then return end
            local current=api.get()
            api.select(((current or (step<0 and 1 or 0))-1+step)%#profiles+1)
        elseif i==2 then cfg.height=math.max(-150,math.min(200,cfg.height+step));save()
        elseif i==3 then cfg.body_turn_limit=math.max(min_turn,math.min(max_turn,cfg.body_turn_limit+step));save()
        elseif i==4 then cfg.distant_fires=not cfg.distant_fires;save()
        elseif i==5 then perf.enabled=not perf.enabled;cfg.public_show_fps=perf.enabled;save()
        elseif i==6 then recenter()
        elseif i==7 then
            for key,default in pairs(calibration) do cfg[key]=default end
            if meter then
                cfg.height,cfg.other_height=cfg.seated and -8 or 5,cfg.seated and 5 or -8
                cfg.seat_eye,cfg.arm_cm_l,cfg.arm_cm_r=66,0,0
            end
            refresh();recenter();save()
        elseif i==8 then
            cfg.height,cfg.other_height=cfg.other_height,cfg.height
            cfg.seated=not cfg.seated
            refresh();save()
        elseif i==10 or i==11 then
            local key=i==10 and 'arm_cm_l' or 'arm_cm_r'
            local old=cfg[key]
            cfg[key]=math.max(45,math.min(85,(old>0 and old or 60)+step*.5))
            save()
        elseif i==12 and cfg.seated then
            cfg.seat_eye=math.min(100,math.max(45,cfg.seat_eye+step));save()
        elseif i==13 then
            cfg.control_scheme=cfg.control_scheme==2 and 1 or 2
            save()
        elseif i==14 and cfg.control_scheme==2 then
            cfg.roll_camera=not cfg.roll_camera
            save()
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
        if meter then
            if imgui.button(self.name(13,lang)..'  '..self.value(13,lang)) then self.change(13,1) end
            if cfg.control_scheme==2 then
                if imgui.checkbox(self.name(14,lang),cfg.roll_camera==true) then self.change(14,1) end
                imgui.text(self.hint(13,lang))
            end
        end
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
        changed,val=imgui.slider_float(t('turn_deg',lang),cfg.body_turn_limit,min_turn,max_turn)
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
