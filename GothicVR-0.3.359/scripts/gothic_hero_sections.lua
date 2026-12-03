-- Per-instance render masks for the isolated, full-skeleton arm replicas.
-- A render bone palette is conservative: it may contain unused bones. Keep
-- the entire material if any of its sections could be driven by the arm.
local M={}
local roles={
    {key='left_hand',root='hand_l'}, {key='right_hand',root='hand_r'},
    {key='left_sleeve',root='upperarm_l'}, {key='right_sleeve',root='upperarm_r'}
}
local active

local function integer(n,lo,hi)
    return type(n)=='number' and n%1==0 and n>=lo and n<=hi
end

local function make_plan(m,p)
    assert(m and m.asset and m.source and m.world and m.pawn,'Нет текущей модели')
    assert(p and p.proof=='render_bone_map' and p.asset_ref==m.asset,'Нет карты костей секций текущей модели')
    assert(integer(p.num_lods,1,16) and p.num_lods==#p.lods and p.num_lods==m.source:GetNumLODs(),'Неполные LOD')
    assert(integer(p.num_materials,1,512) and p.num_materials==m.source:GetNumMaterials(),'Число материалов изменилось')
    assert(p.material_space=='resolved_lod_slot','Нет разрешённых индексов материалов')
    local paths={}
    for _,row in ipairs(p.bones) do
        assert(type(row.name)=='string' and row.name~='' and paths[row.name]==nil,'Некорректная кость')
        local parents={}
        if row.parent and row.parent~='' then
            for ancestor in pairs(assert(paths[row.parent],'Неполная иерархия костей')) do parents[ancestor]=true end
        end
        parents[row.name]=true
        paths[row.name]=parents
    end
    local seen={[m.source]=true}
    if m.body then seen[m.body]=true end
    if m.head_shadow then seen[m.head_shadow]=true end
    local actions={}
    for _,role in ipairs(roles) do
        local c=m[role.key]
        assert(c and not seen[c] and c.SkeletalMesh==m.asset and paths[role.root],'Копия руки сменилась')
        seen[c]=true
        for i,lod in ipairs(p.lods) do
            assert(lod.id==i-1 and integer(lod.section_count,1,2048) and lod.section_count==#lod.sections,'Неполный набор секций')
            local keep,counts,any_arm={},{},false
            for j,s in ipairs(lod.sections) do
                assert(s.index==j-1 and integer(s.material,0,p.num_materials-1),'Некорректная секция')
                assert(integer(s.triangles,0,2^31-1) and type(s.bones)=='table','Неизвестная секция')
                local slot=s.material
                counts[slot]=(counts[slot] or 0)+s.triangles
                if #s.bones==0 then keep[slot]=true end
                for _,bone in ipairs(s.bones) do
                    local ancestors=assert(paths[bone],'Неизвестная кость в секции')
                    if ancestors[role.root] then
                        keep[slot]=true
                        if s.triangles>0 then any_arm=true end
                    end
                end
            end
            if any_arm then
                for slot=0,p.num_materials-1 do
                    if counts[slot] and counts[slot]>0 and not keep[slot] then
                        actions[#actions+1]={key=role.key,c=c,lod=lod.id,slot=slot,triangles=counts[slot]}
                    end
                end
            end
        end
    end
    assert(#actions>0,'Нет целиком изолированных материалов')
    return actions
end

function M.can_apply(m,p)
    local ok,actions=pcall(make_plan,m,p)
    if ok then return true,#actions end
    return false,tostring(actions)
end

local function show(row,value)
    -- Slot is resolved already. INDEX_NONE avoids applying LODMaterialMap twice.
    row.c:ShowMaterialSection(row.slot,-1,value,row.lod)
    assert(row.c:IsMaterialSectionShown(row.slot,row.lod)==value,'Маска материала не подтвердилась')
end

function M.restore(m)
    if not active then return true end
    if not m or m.world~=active.world or m.pawn~=active.pawn then active=nil;return true end
    local failed
    for i=#active.rows,1,-1 do
        local row=active.rows[i]
        -- Never invoke old component wrappers after replacement or travel.
        local ok,err=pcall(function()
            if m[row.key]==row.c and m.asset==active.asset and row.c.SkeletalMesh==m.asset then show(row,true) end
        end)
        if ok then table.remove(active.rows,i) else failed=tostring(err) end
    end
    if failed then return false,failed end
    active=nil
    return true
end

function M.apply(m,p)
    local ok,plan=pcall(make_plan,m,p)
    if not ok then return false,tostring(plan) end
    local restored,why=M.restore(m)
    if not restored then return false,why end
    active={world=m.world,pawn=m.pawn,asset=m.asset,rows={}}
    local report={masks=0,triangles_by_lod={}}
    ok,why=pcall(function()
        for _,row in ipairs(plan) do
            local before=row.c:IsMaterialSectionShown(row.slot,row.lod)
            assert(type(before)=='boolean','Нет исходной маски материала')
            if before then
                active.rows[#active.rows+1]=row
                show(row,false)
                report.masks=report.masks+1
                local i=row.lod+1
                report.triangles_by_lod[i]=(report.triangles_by_lod[i] or 0)+row.triangles
            end
        end
    end)
    if not ok then
        local rolled,reason=M.restore(m)
        return false,rolled and tostring(why) or tostring(why)..' / '..tostring(reason)
    end
    return true,report
end
return M
