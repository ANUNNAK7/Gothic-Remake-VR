-- Stock Build106 writing feather. Coordinates are centimetres in SM_Writing_Feather_Anim.
local Q={}
Q.mesh='/Game/Assets/Environment/Doors_Puzzles/SM_Writing_Feather_Anim.SM_Writing_Feather_Anim'
function Q.hide(model)
    if model.pen_visible and model.pen_parts then model.pen_parts[1]:SetVisibility(false,false) end
    model.pen_visible=false
end
function Q.update(model,right,vec,add_node)
    local hand=right.obj
    local a=hand:GetSocketLocation('index_03_r')
    local b=hand:GetSocketLocation('thumb_03_r')
    local w=hand:GetSocketLocation('thumb_01_r')
    local dx,dy,dz=(a.X+b.X)/2-w.X,(a.Y+b.Y)/2-w.Y,(a.Z+b.Z)/2-w.Z
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len<1 then Q.hide(model);return end
    dx,dy,dz=dx/len,dy/len,dz/len
    -- Tilt in hand space so the eraser stays above the back of the
    -- hand even when the player rolls the wrist to write sideways.
    local knuckle=hand:GetSocketLocation('index_01_r')
    local little=hand:GetSocketLocation('pinky_01_r')
    local wrist=hand:GetSocketLocation(right.wrist)
    local fx,fy,fz=knuckle.X-wrist.X,knuckle.Y-wrist.Y,knuckle.Z-wrist.Z
    local sx,sy,sz=little.X-knuckle.X,little.Y-knuckle.Y,little.Z-knuckle.Z
    local nx,ny,nz=fy*sz-fz*sy,fz*sx-fx*sz,fx*sy-fy*sx
    local parallel=nx*dx+ny*dy+nz*dz
    nx,ny,nz=nx-parallel*dx,ny-parallel*dy,nz-parallel*dz
    local n=math.sqrt(nx*nx+ny*ny+nz*nz)
    local tx,ty,tz=(a.X+b.X)/2,(a.Y+b.Y)/2,(a.Z+b.Z)/2
    if n>.01 then
        nx,ny,nz=nx/n,ny/n,nz/n
        -- Pivot at the visible nib so the writing point stays where the
        -- player calibrated it. Bring the eraser towards the thumb side.
        tx=tx+6*(.80901699*dx-.58778525*nx)
        ty=ty+6*(.80901699*dy-.58778525*ny)
        tz=tz+6*(.80901699*dz-.58778525*nz)
        local lx,ly,lz=ny*dz-nz*dy,nz*dx-nx*dz,nx*dy-ny*dx
        if lx*sx+ly*sy+lz*sz<0 then lx,ly,lz=-lx,-ly,-lz end
        -- 38 degrees from the palm axis, 4 degrees across the hand.
        dx=.99756405*(.78801075*dx-.61566148*nx)+.06975647*lx
        dy=.99756405*(.78801075*dy-.61566148*ny)+.06975647*ly
        dz=.99756405*(.78801075*dz-.61566148*nz)+.06975647*lz
    else
        tx,ty,tz=tx+6*dx,ty+6*dy,tz+6*dz
    end

    local node=model.pen_parts and model.pen_parts[1]
    if not node then
        local mesh=assert(model.asset('StaticMesh',Q.mesh))
        node=assert(add_node())
        assert(node:SetStaticMesh(mesh));node:SetCastShadow(true)
        node:K2_AttachToComponent(hand,right.wrist,1,1,1,false)
        model.pen_parts={node}
    end
    local rot=model.math:MakeRotFromZX(vec(dx,dy,dz),vec(sx,sy,sz))
    local unit=vec(1,1,1)
    local zero=model.math:MakeTransform(vec(0,0,0),rot,unit)
    local nib_local=vec(.064,.057,15.6328125)
    local offset=model.math:TransformLocation(zero,nib_local)
    local world=model.math:MakeTransform(vec(tx-offset.X,ty-offset.Y,tz-offset.Z),rot,unit)
    node:K2_SetWorldTransform(world,false,model.hit,true)
    if not model.pen_visible then node:SetVisibility(true,false);model.pen_visible=true end
    local actual=node:K2_GetComponentToWorld()
    return model.math:TransformLocation(actual,nib_local),
           model.math:TransformLocation(actual,vec(.39892578,-.05728149,-20.125))
end
return Q
