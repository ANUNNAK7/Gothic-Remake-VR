-- Snapshot from GothicVR 254, generated from all stable material paths in slot order.
-- UE dynamic material instance names are per-session and intentionally excluded.
local PROFILE="g1r-fire-mage-face-arms-lod0-v1:1d5ddc411289bab86c18f378b7b8214d66af808fabbfaca6c390f3f04a3addd5"
local materials={
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_NH_Torso_G21.MI_NH_Torso_G21", "Material /Game/Materials/Master/SkinG21/M_Base_Skin_G21.M_Base_Skin_G21"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_NH_Hair_V2.MI_NH_Hair_V2", "Material /Game/Materials/M_Hair_G1R.M_Hair_G1R"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Hair/Materials/Hair_Ties/MI_Hair_Ties.MI_Hair_Ties", "Material /Game/Materials/M_Base.M_Base"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Shared_Mat/Eyes/MI_NH_Eye.MI_NH_Eye", "Material /Game/Materials/NewEye/M_EyeRefractive_V2.M_EyeRefractive_V2"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Shared_Mat/Eyes/MI_EyeAO_01.MI_EyeAO_01", "Material /Game/Materials/M_Eye_AO.M_Eye_AO"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Shared_Mat/Eyes/MI_Eye_Meniscus_Trailer.MI_Eye_Meniscus_Trailer", "Material /Game/Materials/M_Eye_Meniscus_Trailer.M_Eye_Meniscus_Trailer"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_NH_Mouth.MI_NH_Mouth", "Material /Game/Materials/Master/SkinG21/M_Base_Skin_G21.M_Base_Skin_G21"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_NH_Head_G21.MI_NH_Head_G21", "Material /Game/Materials/Master/SkinG21/M_Base_Skin_G21.M_Base_Skin_G21"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_NH_Beard.MI_NH_Beard", "Material /Game/Materials/M_Hair_G1R.M_Hair_G1R"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Clothes/OC_FireMages/Materials/MI_FireMages.MI_FireMages", "Material /Game/Materials/M_Base_Creatures.M_Base_Creatures"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Clothes/OC_FireMages/Materials/MI_FireMages_Cloth01.MI_FireMages_Cloth01", "Material /Game/Materials/M_Base_Creatures.M_Base_Creatures"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Clothes/OC_FireMages/Materials/MI_FireMages_Cloth02.MI_FireMages_Cloth02", "Material /Game/Materials/M_Base_Creatures.M_Base_Creatures"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Clothes/OC_FireMages/Materials/MI_FireMages_Cloth03.MI_FireMages_Cloth03", "Material /Game/Materials/M_Base_Creatures.M_Base_Creatures"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Clothes/OC_FireMages/Materials/MI_Lods_FireMages.MI_Lods_FireMages", "Material /Game/Materials/M_Lods.M_Lods"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_Lods_NH_Torso_G21.MI_Lods_NH_Torso_G21", "Material /Game/Materials/Master/SkinG21/M_Base_Skin_G21.M_Base_Skin_G21"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/TierA/NH/Materials/MI_Lods_NH_Head_G21.MI_Lods_NH_Head_G21", "Material /Game/Materials/Master/SkinG21/M_Base_Skin_G21.M_Base_Skin_G21"},
    {"MaterialInstanceConstant /Game/Assets/Characters/Humans/Hair/Materials/HairLods/MI_HairLods_NH_UVs.MI_HairLods_NH_UVs", "Material /Game/Materials/M_Simple_Hair_LOD_4.M_Simple_Hair_LOD_4"},
}
local order={
    1,2,3,4,5,6,7,8,9,10,11,12,13,1,2,
    3,4,5,6,7,8,9,2,3,4,5,6,7,8,9,
    10,11,12,13,1,2,4,7,8,9,2,4,7,8,9,
    2,4,7,8,9,10,11,12,13,1,2,4,7,8,9,
    2,4,7,8,9,2,4,7,8,9,2,4,7,8,9,
    12,11,14,15,2,8,9,2,8,9,2,8,9,2,8,
    9,2,16,9,14,15,17,16,14,
}
-- Exact pairs above: refractive eye, eye AO, meniscus, mouth.
local candidate={[4]=true,[5]=true,[6]=true,[7]=true}
local roles={'left_hand','right_hand','left_sleeve','right_sleeve'}
local function matches_probe(m,p)
    assert(m and m.source and m.asset and m.world and m.pawn and m.body and m.head_shadow,'Неполная модель')
    assert(p and p.num_lods==6 and p.num_materials==#order and type(p.slots)=='table' and #p.slots==#order,'Незнакомая экипировка')
    for i,expected in ipairs(order) do
        local row=p.slots[i]
        local chain=row.chain
        local pair=materials[expected]
        assert(row.id==i-1 and type(chain)=='table' and #chain==3 and chain[2]==pair[1] and chain[3]==pair[2],'Изменился слот '..i)
    end
    return PROFILE
end

local function check_meshes(m,require_lod_zero)
    local used={[m.source]=true,[m.body]=true,[m.head_shadow]=true}
    assert(m.source.SkeletalMesh==m.asset and m.source:GetNumLODs()==6 and m.source:GetNumMaterials()==#order,'Изменился источник')
    for _,k in ipairs(roles) do
        local c=m[k]
        assert(c and not used[c] and c.SkeletalMesh==m.asset and c:GetNumLODs()==6 and c:GetNumMaterials()==#order,'Изменилась модель '..k)
        if require_lod_zero then assert(c:GetPredictedLODLevel()==0,'Для пробы нужен активный LOD 0 у '..k) end
        used[c]=true
    end
end

-- Cross-check the live component overrides on entry. Source material overrides
-- may differ from the Poseable copies even on the same generated mesh.
local function check_live_slots(m)
    local verified={}
    local function verify(c,i,id)
        local mat=assert(c:GetMaterial(i-1),'Пустой материал слота '..i)
        if verified[mat] then
            assert(verified[mat]==id,'Порядок материалов изменился')
            return
        end
        local name=mat:get_full_name()
        local parent=mat
        if name:match('^MaterialInstanceDynamic ') then
            parent=assert(mat.Parent,'У материала нет родителя')
            name=parent:get_full_name()
        end
        local pair=materials[id]
        assert(name==pair[1] and parent.Parent and parent.Parent:get_full_name()==pair[2],'Другая цепочка материала '..i)
        verified[mat]=id
    end
    for i,id in ipairs(order) do
        verify(m.source,i,id)
        for _,k in ipairs(roles) do verify(m[k],i,id) end
    end
end

local function write(row,visible)
    row.c:ShowMaterialSection(row.slot,-1,visible,0)
    assert(row.c:IsMaterialSectionShown(row.slot,0)==visible,'Маска LOD 0 не подтверждена')
end

local M={}
function M.new()
    local t={}
    local active
    function t.eligible(m,p)
        return pcall(matches_probe,m,p)
    end

    function t.restore(m)
        if not active then return true end
        if not m or not m.world or not m.pawn then return false,'Ожидание модели для восстановления' end
        if active.world~=m.world or active.pawn~=m.pawn then active=nil;return true end
        local failure
        for i=#active.changed,1,-1 do
            local row=active.changed[i]
            local ok,why=pcall(function()
                if m[row.key]==row.c and row.c.SkeletalMesh==active.asset then write(row,true) end
            end)
            if ok then table.remove(active.changed,i) else failure=tostring(why) end
        end
        if failure then return false,failure end
        active=nil
        return true
    end

    function t.valid(m,read_masks)
        if not active then return false,'Проба не активна' end
        return pcall(function()
            assert(m and m.world==active.world and m.asset==active.asset and m.source==active.source and m.pawn==active.pawn,'Сменился герой')
            for _,key in ipairs(roles) do
                assert(m[key]==active.parts[key] and m[key].SkeletalMesh==active.asset,'Сменилась копия '..key)
                if active.preview then assert(m[key]:GetPredictedLODLevel()==0,'LOD изменился') end
            end
            if read_masks then
                check_live_slots(m)
                for _,row in ipairs(active.all) do
                    assert(row.c:IsMaterialSectionShown(row.slot,0)==false,'Изменилась маска')
                end
            end
            return active.report
        end)
    end

    local function run(m,p,preview)
        local restored,why=t.restore(m)
        if not restored then return false,why end
        local ok,result=pcall(function()
            matches_probe(m,p)
            check_meshes(m,preview)
            check_live_slots(m)
            local report={profile=PROFILE,lod=0,parts=4,slots=26,verified_masks=0,changed_masks=0,already_hidden=0}
            active={world=m.world,pawn=m.pawn,asset=m.asset,source=m.source,parts={},changed={},all={},report=report,preview=preview}
            for _,key in ipairs(roles) do
                local c=m[key]
                active.parts[key]=c
                for i,id in ipairs(order) do
                    if candidate[id] then
                        local row={key=key,c=c,slot=i-1}
                        local was=c:IsMaterialSectionShown(row.slot,0)
                        assert(type(was)=='boolean','Нет исходной маски')
                        active.all[#active.all+1]=row
                        if was then
                            active.changed[#active.changed+1]=row
                            write(row,false)
                            report.changed_masks=report.changed_masks+1
                        else
                            report.already_hidden=report.already_hidden+1
                        end
                        report.verified_masks=report.verified_masks+1
                    end
                end
            end
            assert(report.verified_masks==104 and report.changed_masks>0,'Нет измеримого изменения масок')
            return report
        end)
        if ok then return true,result end
        local undone,err=t.restore(m)
        if not undone then return false,tostring(result)..' / '..tostring(err) end
        return false,tostring(result)
    end

    function t.preview(m,p)
        return run(m,p,true)
    end

    function t.apply_confirmed(m,p,stored_id)
        if stored_id~=PROFILE then return false,'Нет подтверждения для этой экипировки и LOD 0' end
        return run(m,p,false)
    end
    return t
end
return M


