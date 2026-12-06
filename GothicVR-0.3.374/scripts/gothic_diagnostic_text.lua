-- Convert diagnostic messages at presentation time. Gameplay and saved reports
-- retain the original messages, including engine errors and object paths.
local i18n=require('gothic_i18n')
local catalog=require('gothic_ui_strings')
local exact,formats={},{}
for key,row in pairs(catalog) do
    if key:sub(1,5)=='diag_' and key~='diag_detail' then
        local source=row.ru
        if source:find('%s',1,true) then
            local pattern=source:gsub('(%W)','%%%1'):gsub('%%%%s','(.-)')
            formats[#formats+1]={key=key,length=#source,pattern='^'..pattern..'$'}
        else
            exact[source]=key
        end
    end
end
-- Specific weapon-stage messages take precedence over the generic weapon prefix.
table.sort(formats,function(a,b)return a.length>b.length end)
for _,token in ipairs({'armed','recording','finished','left','right','up','down','front'}) do
    exact[token]='diag_'..token
end
for _,lang in ipairs({'en','ru','de','pl','es'}) do
    exact[i18n.text('overlay_damage_stopped',lang)]='overlay_damage_stopped'
end
local function translate(raw,lang)
    local key=exact[raw]
    if key then return i18n.text(key,lang) end
    for _,format in ipairs(formats) do
        local a,b,c,d=raw:match(format.pattern)
        if a then return string.format(i18n.text(format.key,lang),a,b,c,d) end
    end
    return string.format(i18n.text('diag_detail',lang),raw)
end

local M={}
function M.text(raw)
    if raw==nil or raw=='' then return raw end
    local lang=i18n.language()
    -- The camera line can append the independent native-magic status.
    local cut=raw:find('; ',1,true)
    if cut and exact[raw:sub(1,cut-1)] and exact[raw:sub(cut+2)] then
        return translate(raw:sub(1,cut-1),lang)..'; '..translate(raw:sub(cut+2),lang)
    end
    return translate(raw,lang)
end
return M
