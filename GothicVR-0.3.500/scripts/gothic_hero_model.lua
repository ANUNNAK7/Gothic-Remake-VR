-- Game-thread adapter for the five visible Poseable meshes. Persistent assets,
-- the native character, physics components and the hidden shadow head are read-only.
local M={}
local groups={hands={'left_hand','right_hand'},sleeves={'left_sleeve','right_sleeve'},body={'body'}}
groups.all={'body','left_hand','right_hand','left_sleeve','right_sleeve'}
local function try(fn)
    local ok,result=pcall(fn)
    if ok then return result end
end
local function fullname(value)
    return value and try(function() return value:get_full_name() end)
end
local function property(obj,key)
    return try(function()
        if obj:get_class():find_property(key) then return obj[key] end
    end)
end
local function has(obj,key)
    return obj and try(function() return obj:get_class():find_function(key)~=nil end) or false
end
local function name_of(n)
    return try(function() return n:to_string() end)
end
local function name_list(items,max)
    local names={}
    if items then
        for i,n in ipairs(items) do
            if i>max then break end
            names[i]=name_of(n) or '?'
        end
    end
    return names
end
local properties={'LODInfo','Materials','RenderData','LODRenderData','RenderSections','BoneMap','Skeleton','bAllowCPUAccess',
    'bRenderInMainPass','bRenderInDepthPass','bOwnerNoSee','CastShadow','bCastHiddenShadow'}
local methods={'GetNumLODs','GetNumMaterials','GetMaterialSlotNames','GetMaterialIndex','GetMaterial','GetSkinnedAsset',
    'GetSkeletalMeshAsset','ShowMaterialSection','IsMaterialSectionShown','GetSectionFromBone','GetSectionFromVertexIndex',
    'GetNumSections','GetSectionBoneMap','GetCPUSkinnedVertices','GetCPUSkinnedCachedFinalVertices','GetBoneIndex',
    'GetParentBone','GetLODInfo','GetNumVertices','GetSectionInfo','GetPredictedLODLevel','GetSectionCount',
    'SetRenderInMainPass','SetRenderInDepthPass'}
local function describe(obj)
    local info={name=fullname(obj),methods={},properties={}}
    for _,key in ipairs(methods) do if has(obj,key) then info.methods[#info.methods+1]=key end end
    for _,key in ipairs(properties) do
        if try(function() return obj:get_class():find_property(key)~=nil end) then info.properties[#info.properties+1]=key end
    end
    return info
end
local function inspect(model)
    local asset,source=model.asset,model.source
    local result={asset=describe(asset),source=describe(source),slots={},lod_info={},parts={},libraries={}}
    result.slot_names=try(function() return name_list(source:GetMaterialSlotNames(),256) end)
    result.num_lods=try(function() return source:GetNumLODs() end)
    result.num_materials=try(function() return source:GetNumMaterials() end)
    for i=0,math.min(result.num_materials or 0,256)-1 do
        local mat=try(function() return source:GetMaterial(i) end)
        local row={id=i,chain={},slot=result.slot_names and result.slot_names[i+1]}
        for _=1,5 do
            local n=fullname(mat)
            if not n then break end
            row.chain[#row.chain+1]=n
            mat=property(mat,'Parent')
        end
        result.slots[#result.slots+1]=row
    end
    local infos=property(asset,'LODInfo')
    if infos then
        for i,lod in ipairs(infos) do
            if i>16 then break end
            local row={id=i-1,material_map={},allow_cpu=try(function() return lod.bAllowCPUAccess end)}
            local indices=try(function() return lod.LODMaterialMap end)
            if indices then for k,index in ipairs(indices) do if k>512 then break end;row.material_map[k]=index end end
            result.lod_info[i]=row
        end
    end
    for _,k in ipairs({'body','left_hand','right_hand','left_sleeve','right_sleeve','head_shadow'}) do
        local c=model[k]
        if c then
            result.parts[k]={name=fullname(c),asset=fullname(c.SkeletalMesh),main=property(c,'bRenderInMainPass'),
                depth=property(c,'bRenderInDepthPass'),shadow=property(c,'CastShadow'),visible=property(c,'bVisible'),
                owner_no_see=property(c,'bOwnerNoSee'),hidden=property(c,'bHiddenInGame'),
                predicted_lod=try(function() return c:GetPredictedLODLevel() end)}
        end
    end
    for _,path in ipairs({'/Script/CustomizableObject.CustomizableSkeletalComponent','/Script/CustomizableObject.CustomizableObjectInstance',
        '/Script/GeometryScriptingCore.GeometryScriptLibrary_StaticMeshFunctions','/Script/SkeletalMeshEditor.SkeletalMeshEditorSubsystem'}) do
        local cls=try(function() return uevr.api:find_uobject('Class '..path) end)
        local api={}
        if cls then
            for _,fn in ipairs({'GetNumSections','GetSkeletalMesh','GetComponentMesh','GetInstance','GetSectionBoneMap','GetSectionCount',
                'GetLODMaterialSlot','CopyMeshFromSkeletalMesh','GetLODMaterialListFromSkeletalMesh'}) do
                if try(function() return cls:find_function(fn)~=nil end) then api[#api+1]=fn end
            end
        end
        result.libraries[path]={present=cls~=nil,methods=api}
    end
    return result
end

function M.new(get_model,context,view,sections,trial)
    local a={context=context,view=view}
    local snapshot,mode,probe,probed_asset,next_check
    local persistent,details,attempted,dirty,probed_source
    local approval_file='gothic_vr_hero_approved.json'
    local function read_approval()
        -- The player's approval is optional. UEVR logs a JSON error on each
        -- load_file of a missing file; keep live opt-in and revocation quiet.
        local file=io.open(approval_file,'rb')
        if not file then return end
        local raw=file:read('*a')
        file:close()
        if raw and raw~='' then return json.load_string(raw) end
    end
    local function current()
        local model=get_model()
        if not model or not model.asset then return nil end
        for _,key in ipairs(groups.all) do if not model[key] then return nil end end
        return model
    end
    function a.inspect()
        local model=current()
        if not model then return false,'Ожидание пяти VR-копий героя' end
        if probed_asset~=model.asset or probed_source~=model.source or not probe or dirty then
            local ok,report=pcall(inspect,model)
            if not ok then return false,tostring(report) end
            probe=report;probed_asset=model.asset;probed_source=model.source;dirty=false;attempted=nil
            if json then pcall(json.dump_file,'gothic_vr_hero_geometry.json',report,2) end
        end
        return true
    end
    function a.can_prune()
        local model=current()
        if not (model and a.inspect()) then return false end
        if trial and trial.eligible(model,probe) then return true end
        return sections and sections.can_apply(model,probe) or false
    end
    function a.details() return details end
    function a.material_changed(source)
        if source==probed_source then dirty=true end
    end
    local function restore_passes(model)
        if not snapshot then return true end
        if not model or model.pawn~=snapshot.pawn or model.world~=snapshot.world then
            snapshot=nil;mode=nil;return true
        end
        local failure
        for key,item in pairs(snapshot.parts) do
            if item.touched and item.c==model[key] then
                local ok,err=pcall(function()
                    local c=item.c
                    if c.bRenderInMainPass~=item.main then c:SetRenderInMainPass(item.main) end
                    if c.bRenderInDepthPass~=item.depth then c:SetRenderInDepthPass(item.depth) end
                    assert(c.bRenderInMainPass==item.main and c.bRenderInDepthPass==item.depth,'readback '..key)
                    item.touched=false
                end)
                if not ok then failure=tostring(err) end
            end
        end
        return not failure,failure
    end
    function a.restore()
        local model=get_model()
        local ok,why=restore_passes(model)
        if trial then
            local shown,reason=trial.restore(model)
            if not shown then return false,reason end
            persistent=nil;details=nil;attempted=nil
        end
        if sections then
            local shown,reason=sections.restore(model)
            if not shown then return false,reason end
        end
        if ok then mode=nil;snapshot=nil end
        return ok,why
    end
    function a.apply(wanted)
        local model=current()
        if not model then return false,'Ожидание VR-модели' end
        a.inspect()
        local ok,reason=pcall(function()
            if mode=='pruned' and details and trial then assert(trial.valid(model,true)) end
            if trial then assert(trial.restore(model));persistent=nil;details=nil;attempted=nil end
            if snapshot then
                assert(snapshot.world==model.world and snapshot.pawn==model.pawn and snapshot.asset==model.asset,'Смена модели')
                for key,row in pairs(snapshot.parts) do assert(row.c==model[key],'Замена '..key) end
                assert(restore_passes(model))
            else
                snapshot={world=model.world,pawn=model.pawn,asset=model.asset,parts={}}
                for _,key in ipairs(groups.all) do
                    local c=model[key]
                    local main,depth=c.bRenderInMainPass,c.bRenderInDepthPass
                    assert(type(main)=='boolean' and type(depth)=='boolean' and main,'Нет активного main pass '..key)
                    snapshot.parts[key]={c=c,main=main,depth=depth,shadow=c.CastShadow}
                end
            end
            if wanted~='pruned' and sections then assert(sections.restore(model)) end
            if wanted=='pruned' then
                if trial and trial.eligible(model,probe) then
                    local accepted,report=trial.preview(model,probe)
                    assert(accepted,report)
                    details=report
                else
                    assert(sections and sections.apply(model,probe),'Нет подтверждённых секций')
                end
            elseif wanted=='baseline' then
                -- The original material masks and render passes were restored above.
            else
                local keys=assert(groups[wanted],'Неизвестный режим')
                for _,key in ipairs(keys) do
                    local row=snapshot.parts[key]
                    row.touched=true
                    row.c:SetRenderInMainPass(false)
                    if row.depth then row.c:SetRenderInDepthPass(false) end
                end
            end
            mode=wanted
            assert(a.valid(wanted))
        end)
        if not ok then a.restore();return false,tostring(reason) end
        return true
    end
    function a.valid(wanted)
        local m=current()
        if mode~=wanted or not snapshot or not m or snapshot.world~=m.world or snapshot.pawn~=m.pawn or snapshot.asset~=m.asset then
            return false,'Сменился герой или режим рендера'
        end
        for key,row in pairs(snapshot.parts) do
            if m[key]~=row.c or row.c.bRenderInMainPass~=(row.main and not row.touched)
                or row.c.bRenderInDepthPass~=(row.depth and not row.touched) or row.c.CastShadow~=row.shadow then
                return false,'Режим компонента изменился: '..key
            end
        end
        if wanted=='pruned' and details and trial then return trial.valid(m,false) end
        return true
    end
    function a.tick(dt)
        if mode then return end
        next_check=(next_check or 0)-dt
        if next_check>0 then return end
        next_check=2
        local model=current()
        if persistent and (dirty or not model or not trial.valid(model,false)) then
            local ok=trial.restore(get_model())
            if not ok then return end
            persistent=nil;details=nil;attempted=nil
        end
        if not model or not (trial and json) then return end
        local allowed=try(read_approval)
        local id=type(allowed)=='table' and allowed.profile
        if persistent and id~=persistent then
            if not trial.restore(model) then return end
            persistent=nil;details=nil;attempted=nil
        end
        -- Full geometry inspection includes editor-only class lookups. Keep
        -- that work on the explicit benchmark or an approved profile.
        if not id or persistent or not a.inspect() or attempted==id then return end
        attempted=id
        local matches,fingerprint=trial.eligible(model,probe)
        if not matches or id~=fingerprint then return end
        local applied,report=trial.apply_confirmed(model,probe,id)
        if applied then persistent=id;details=report end
        pcall(json.dump_file,'gothic_vr_hero_applied.json',{applied=applied,profile=id,report=report},2)
    end
    return a
end
return M
