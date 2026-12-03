-- Shared player controls for the pause menu and LuaLoader. All values are read
-- from the owners used by gameplay and by the existing Optimizer.
local S={}
local names={
    en={'Graphics profile','Eye height offset','Body turn threshold','Distant fire lighting','Show FPS','Recenter view','Reset calibration'},
    ru={'Профиль графики','Поправка высоты глаз','Угол доворота корпуса','Дальний свет огней','Показывать FPS','Центрировать вид','Сбросить калибровку'}
}
local profiles={
    en={'Game settings','Optimizer','Optimizer + DLSS 58%','Optimizer + DLSS 50%'},
    ru={'Настройки игры','Optimizer','Optimizer + DLSS 58%','Optimizer + DLSS 50%'}
}
function S.new(cfg,perf,graphics,persist,recenter,refresh,eye_base)
    local drawing,dirty=false,false
    local function save()if drawing then dirty=true else persist() end end
    local self={count=7}
    local calibration={}
    for _,k in ipairs({'height','forward','body_turn_limit','hx','hy','hz','rhx','rhy','rhz','wx','wy','wz','rx','ry','rz'}) do
        calibration[k]=cfg[k]
    end
    function self.value(i,ru)
        local lang=ru and 'ru' or 'en'
        if i==1 then
            local api=graphics()
            if not api then return ru and 'Недоступен' or 'Unavailable' end
            local index,state=api.get()
            local name=profiles[lang][index] or (ru and 'Индивидуальный' or 'Custom')
            if state=='pending' then return name..' …' end
            if state=='error' then return name..(ru and ' (ошибка)' or ' (error)') end
            return name
        elseif i==2 then
            local base=eye_base()
            if base then return string.format('%.1f %s (%+.1f)',base+cfg.height,ru and 'см' or 'cm',cfg.height) end
            return string.format('%+.1f %s',cfg.height,ru and 'см' or 'cm')
        elseif i==3 then return string.format('%.0f°',cfg.body_turn_limit)
        elseif i==4 or i==5 then
            local on=(i==4 and cfg.distant_fires) or (i==5 and perf.enabled)
            return on and (ru and 'Вкл.' or 'On') or (ru and 'Выкл.' or 'Off')
        end
        return ''
    end
    function self.name(i,ru)
        if i==2 and eye_base() then return ru and 'Уровень глаз стоя в игре' or 'Standing eye level in game' end
        return names[ru and 'ru' or 'en'][i]
    end
    function self.change(i,step)
        if i==1 then
            local api=graphics()
            if not cfg.enabled or not api then return end
            local current=api.get()
            api.select(((current or (step<0 and 1 or 0))-1+step)%#profiles.en+1)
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
    function self.draw(ru,can_center)
        drawing=true
        imgui.text(ru and 'Настройки VR' or 'VR Settings')
        local title=self.name(1,ru)
        imgui.text(title..'  '..self.value(1,ru))
        if imgui.button(ru and 'Предыдущий профиль' or 'Previous profile') then self.change(1,-1) end
        if imgui.same_line then imgui.same_line()end
        if imgui.button(ru and 'Следующий профиль' or 'Next profile') then self.change(1,1) end
        local base=eye_base()
        local changed,val
        if base then
            changed,val=imgui.slider_float(self.name(2,ru)..(ru and ', см' or ', cm'),base+cfg.height,base-150,base+200)
            if changed then cfg.height=val-base end
        else
            changed,val=imgui.slider_float(ru and 'Поправка высоты глаз, см' or 'Eye height offset, cm',cfg.height,-150,200)
            if changed then cfg.height=val end
        end
        if changed then save() end
        if imgui.button(ru and 'Ниже на 1 см' or 'Lower 1 cm') then self.change(2,-1)end
        if imgui.same_line then imgui.same_line()end
        if imgui.button(ru and 'Выше на 1 см' or 'Raise 1 cm') then self.change(2,1)end
        changed,val=imgui.slider_float(ru and 'Доворот корпуса при повороте головы, градусы' or 'Head turn before body follows, degrees',cfg.body_turn_limit,35,85)
        if changed then cfg.body_turn_limit=val;save()end
        for i=4,5 do
            local on=(i==4 and cfg.distant_fires) or (i==5 and perf.enabled)
            if imgui.checkbox(self.name(i,ru),on) then self.change(i,1) end
        end
        if can_center and imgui.button(self.name(6,ru)) then self.change(6,1) end
        if imgui.button(self.name(7,ru)) then self.change(7,1) end
        drawing=false
        if dirty then dirty=false;persist() end
    end
    return self
end
return S
