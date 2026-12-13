-- Mounted NH_Interact_AlchemyLab_Montage spawns SM_AlchemySpoon as
-- "fakeObject" at weapon_r. Its counterpart on the station is a separate
-- blueprint component. Station pot materials belong to the full table mesh.
local M={}
local spoon='/Game/Assets/Environment/General/Decoration/SM_AlchemySpoon'
local tables={SK_Alchemy_Table=true,SK_Alchemy_Table_Swamp=true,SK_XT_Alchemy_Table=true}
local handheld_pots={SM_OldMetalPot_01=true,SM_OldMetalPot_01_V2=true,SM_OldMetalPot_02=true,
    SM_OldMetalPot_03=true,SM_OldMetalPot_04=true,SM_GraniteMortar_01=true,SM_StoneMortar_01=true,
    SM_RustyMortar_01=true,SM_MarbleMortar_01=true,SM_MarbleMortar_02=true}
local function asset_path(asset)
    return asset:get_full_name():match(' (/Game/[^%.]+)%.')
end
function M.new(s,ctx)
    local live=s.live
    local self={hidden={},next_scan=0,borrowed=0,spoon_bone=0,last_hand_asset=nil}
    local hero,mesh,station=ctx.pawn,ctx.mesh,ctx.station
    local function release(c,entry)
        if not entry.changed or not live(c) then return end
        if entry.bone then
            if c:IsBoneHiddenByName('spoon') then c:UnHideBoneByName('spoon') end
        elseif c.bHiddenInGame then c:SetHiddenInGame(false,false) end
    end
    local function hide(c,bone)
        if c==s.tool or c==s.spoon_tool then return end
        local lease=self.hidden[c]
        if not lease then lease={bone=bone,changed=false};self.hidden[c]=lease end
        lease.seen=true
        if bone then
            if c:GetBoneIndex('spoon')>=0 and not c:IsBoneHiddenByName('spoon') then
                c:HideBoneByName('spoon',0);lease.changed=true;self.spoon_bone=1
            end
        elseif c.bHiddenInGame==false then
            c:SetHiddenInGame(true,false)
            if not lease.changed then self.borrowed=self.borrowed+1 end
            lease.changed=true
        end
    end
    local function is_hand_child(c)
        for _=1,8 do
            local parent=c.AttachParent or c:GetAttachParent()
            if not live(parent) then return false end
            if parent==mesh then
                local socket=c:GetAttachSocketName():to_string():lower()
                return socket=='weapon_r' or socket=='weapon_l' or socket=='hand_l' or socket=='hand_r'
            end
            c=parent
        end
        return false
    end
    local function inspect(c)
        if c==s.tool or c==s.spoon_tool or not c:is_a(s.static_class) then return end
        local asset=c.StaticMesh
        if not live(asset) then return end
        local path=asset_path(asset)
        if not path then return end
        local name=path:match('([^/]+)$')
        if path==spoon then
            if s.spoon_shown then hide(c,false) end
        elseif is_hand_child(c) then
            self.last_hand_asset=name
            if path=='/Game/Assets/Items/Misc/SM_ItMi_Alchemy_Flask' or
                path:match('^/Game/Assets/Environment/General/Decoration/') and handheld_pots[name] then hide(c,false) end
        end
    end
    function self:update(now)
        if now<self.next_scan then return end
        self.next_scan=now+.20
        if not live(hero) then return end
        for _,lease in pairs(self.hidden) do lease.seen=false end
        if s.spoon_shown and live(station) then
            -- Exact SCS property shared by the three human alchemy labs.
            local ok,c=pcall(function() return station.SM_AlchemySpoon end)
            if ok and live(c) and c:is_a(s.static_class) and live(c.StaticMesh) and asset_path(c.StaticMesh)==spoon then hide(c,false) end
        end
        local table_mesh=s.table_mesh
        if s.spoon_shown and live(table_mesh) and live(table_mesh.SkeletalMesh) then
            local path=asset_path(table_mesh.SkeletalMesh)
            if path and tables[path:match('([^/]+)$')] then hide(table_mesh,true) end
        end
        -- Includes separate actors attached to weapon_r and notify-created
        -- components owned by the pawn. No neighboring characters or scene scan.
        local seeds=hero:K2_GetComponentsByClass(s.static_class) or {}
        local seen={}
        local function one(c)
            if not live(c) or seen[c] then return end
            seen[c]=true
            local ok,err=pcall(inspect,c);if not ok then self.last_error=tostring(err) end
        end
        for _,c in ipairs(seeds) do one(c) end
        if live(mesh) then
            for i=0,math.min(64,mesh:GetNumChildrenComponents())-1 do
                local first=mesh:GetChildComponent(i)
                one(first)
                local ok,hand_child=pcall(is_hand_child,first)
                if live(first) and ok and hand_child then
                    for j=0,math.min(16,first:GetNumChildrenComponents())-1 do one(first:GetChildComponent(j)) end
                end
            end
        end
        for c,entry in pairs(self.hidden) do
            if not entry.seen then pcall(release,c,entry);self.hidden[c]=nil end
        end
    end
    function self:reset(world_valid)
        if world_valid~=false then
            for c,entry in pairs(self.hidden) do pcall(release,c,entry) end
        end
        self.hidden={};hero,mesh,station=nil,nil,nil
    end
    return self
end
return M

