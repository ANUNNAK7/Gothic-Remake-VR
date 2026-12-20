-- Grip data is resolved once when an item enters a hand. Mesh names refer to
-- complete cooked assets. A shared mesh cannot disambiguate different items.
local Fit = {}

local soup_ids={
    itfo_soup=true,itfo_crawlersoup=true,itfo_mushroomstew=true,
    itfo_dragonsbreathstew=true,itfo_ottostew=true
}

function Fit.soup_bottom(id,path)
    id=(id or ''):lower()
    local mesh='sm_'..id
    return soup_ids[id] and path:lower():match('([^%s]+)$')=='/game/assets/items/food/'..mesh..'.'..mesh
end

function Fit.soup_fingers(radius)
    local delta=math.max(-.09,math.min(.09,(8-radius)*.024))
    return {thumb=.63+delta,index=.49+delta,middle=.55+delta,ring=.60+delta,pinky=.65+delta}
end

local function asset(path)
    local name=type(path)=='string' and path:match('([^%s]+)$')
    return name and name:lower()
end

function Fit.index(rows)
    local by_mesh={}
    for key,row in pairs(rows) do
        local name=type(row)=='table' and row.family and not (rows.protected and rows.protected[key]) and asset(row.mesh)
        if name and not (rows.blocked_meshes and rows.blocked_meshes[name]) then
            if by_mesh[name]~=nil then by_mesh[name]=false else by_mesh[name]=row end
        end
    end
    for mesh,id in pairs(rows.mesh_ids or {}) do
        local row=rows[id]
        if row and not rows.protected[id] and not rows.blocked_meshes[mesh] then
            by_mesh[mesh]=by_mesh[mesh]==nil and row or by_mesh[mesh]==row and row or false
        end
    end
    return {rows=rows,by_mesh=by_mesh,aliases=rows.aliases or {},protected=rows.protected or {}}
end

function Fit.resolve(index,id,class_name)
    if id then
        local key=id:lower()
        if index.protected[key] then return nil,key,true end
        return index.rows[key],key
    end
    local class=class_name:lower():match('([^%.%s]+)$')
    local key=class and (class:match('^bp_(.+)_visual_c$') or class:match('^bp_(.+)_world_c$'))
    if index.protected[class] or index.protected[key] or Fit.special(key) then return nil,key,true end
    local alias=index.aliases[class]
    if alias then
        alias=alias:lower()
        if index.protected[alias] then return nil,alias,true end
        return index.rows[alias],alias
    end
    return key and index.rows[key],key
end

function Fit.by_mesh(index,name)
    return index.by_mesh[asset(name)]
end

function Fit.same_mesh(a,b)
    return asset(a)==asset(b)
end

-- These have independent visual and gameplay owners, including native scroll
-- definitions whose names otherwise resemble food or potions.
function Fit.special(id,family)
    local key=(id or ''):lower()
    return family=='torch' or family=='weapon_handle' or family=='cigarette' or family=='bottle'
        or family=='rune' or family=='scroll' or key=='itmi_lute' or key:find('pencil',1,true)
        or key:find('torch',1,true) or key:match('^itmi_joint') or key:find('_scroll',1,true)
        or key:find('_rune',1,true) or key=='itwr_map_world' or key=='itwr_map_worldcomplete'
        or key=='itwr_map_world_complete' or key:match('^itmw_') or key:match('^itrw_')
end

-- Shape-derived grip for rows without an observed attachment transform. These
-- offsets are fractions of the mesh half-extents, never distances in world cm.
local roles={
    bar_stock={axis='long',aim='across',anchor='long',offset=-.33},
    jar={axis='z',aim='across',anchor='long',offset=-.15},
    tool={axis='long',aim='across',anchor='long',offset=-.58},
    cup={axis='z',aim='across',anchor='long',offset=-.18},
    bowl={axis='thin',aim='normal',anchor='wide',offset=-.74},
    book_paper={axis='thin',aim='normal',anchor='wide',offset=-.80},
    wide_food={axis='thin',aim='normal',anchor='wide',offset=-.38},
    herb={axis='long',aim='forward',anchor='long',offset=-.62},
    small_pinch={axis='long',aim='across',anchor='long',offset=-.24},
    long_food={axis='long',aim='across',anchor='long',offset=-.26},
    round_food={axis='long',aim='forward'},food={axis='long',aim='forward'},
    fold={axis='thin',aim='normal',anchor='long',offset=.82},
    bag={axis='long',aim='across',anchor='long',offset=.82},
    block={axis='thin',aim='normal',anchor='wide',offset=-.54},
    crate={axis='z',aim='normal',anchor='short_horizontal',offset=-.65},
    plank={axis='thin',aim='normal',anchor='wide',offset=-.78},
    bundle={axis='long',aim='forward',anchor='long',offset=-.12},
    key={axis='long',aim='forward',anchor='long',offset=-.72},
    disk={axis='thin',aim='normal',anchor='wide',offset=-.80},
    handle_cup={axis='z',aim='across',anchor='wide',offset=.88},
    trophy_claw={axis='long',aim='forward',anchor='long',offset=-.62},
    pelt={axis='thin',aim='normal',anchor='long',offset=.78},
    unclassified={axis='long',aim='across'}
}

function Fit.geometry(row,ext,scale)
    local family=row.family
    local role=roles[family] or roles.unclassified
    local size={x=ext.x*math.abs(scale.x),y=ext.y*math.abs(scale.y),z=ext.z*math.abs(scale.z)}
    local dims={'x','y','z'}
    table.sort(dims,function(a,b) return size[a]>size[b] or size[a]==size[b] and a<b end)
    local axes={long=dims[1],wide=dims[2],thin=dims[3],z='z',short_horizontal=size.x<size.y and 'x' or 'y'}
    local axis={x=0,y=0,z=0}
    axis[axes[role.axis]]=1
    local anchor={x=0,y=0,z=0}
    if role.anchor then anchor[axes[role.anchor]]=role.offset end
    -- A second non-collinear axis fixes roll. In particular, place the
    -- page's long edge and the bowl's gripped rim consistently in either hand.
    local secondary={x=0,y=0,z=0}
    secondary[role.axis=='thin' and dims[1] or (axes[role.axis]==dims[2] and dims[3] or dims[2])]=1
    local aim=row.aim or role.aim
    return row.axis or axis,aim,row.anchor or anchor,size,row.roll_axis or secondary,row.roll_aim or (aim=='forward' and 'across' or 'forward')
end

function Fit.orient(core,wrist,axis,primary,roll,secondary)
    local delta=core.turn_quat(core.rotate_by_quat(wrist,axis),primary)
    if not delta then return end
    local first=core.quat_mul(delta,wrist)
    local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
    local n=math.sqrt(dot(primary,primary))
    local p={x=primary.x/n,y=primary.y/n,z=primary.z/n}
    local function tangent(v)
        local d=dot(v,p)
        local x,y,z=v.x-d*p.x,v.y-d*p.y,v.z-d*p.z
        local length=math.sqrt(x*x+y*y+z*z)
        if length>.001 then return {x=x/length,y=y/length,z=z/length} end
    end
    local a,b=tangent(core.rotate_by_quat(first,roll)),tangent(secondary)
    if not a or not b then return first end
    local sine=p.x*(a.y*b.z-a.z*b.y)+p.y*(a.z*b.x-a.x*b.z)+p.z*(a.x*b.y-a.y*b.x)
    local half=math.atan(sine,dot(a,b))*.5
    local s=math.sin(half)
    return core.quat_mul({x=p.x*s,y=p.y*s,z=p.z*s,w=math.cos(half)},first)
end

-- Distance from an ellipsoidal cross-section to the near side along the
-- palm normal. The grip point may already be close to a rim or handle end.
function Fit.clearance(ext,normal,anchor)
    local d2,d1,origin=0,0,-1
    for _,k in ipairs({'x','y','z'}) do
        local dir=normal[k]/math.max(.05,ext[k])
        d2=d2+dir*dir;d1=d1+anchor[k]*dir;origin=origin+anchor[k]*anchor[k]
    end
    if d2<1e-9 then return .4 end
    local t=(d1+math.sqrt(math.max(0,d1*d1-d2*origin)))/d2
    return math.max(.3,t-.3)
end

function Fit.fingers(base,clearance)
    local scale=math.max(.5,math.min(1.18,1.1-.048*clearance))
    local result={}
    for finger,v in pairs(base) do result[finger]=math.min(.98,v*scale) end
    return result
end

return Fit
