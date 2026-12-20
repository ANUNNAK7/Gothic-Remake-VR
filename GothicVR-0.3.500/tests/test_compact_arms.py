from pathlib import Path
from lupa import LuaRuntime

text = (Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua').read_text(encoding='utf-8')
for side, preview, function in [('l','arm_preview','update_arm_model'),('r','right_arm_preview','update_right_arm_model')]:
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.globals().Core=lua.execute(text)
    lua.execute('''
        cfg={compact_arms=true,arm_model=true,right_arm_model=true}
        state={ticks=100}; destroyed=0; scales={}; copies=0
        function engine_vec(x,y,z) return {X=x,Y=y,Z=z} end
        function diagnostic_vec(v) return {x=v.X,y=v.Y,z=v.Z} end
        function live(v) return v~=nil end
        function destroy_visual(v) assert(v~=body);destroyed=destroyed+1 end
        function bone_named(_,name) return name end
        body={}
        function body:K2_GetComponentScale() return engine_vec(1,1,1) end
        function body:SetBoneTransformByName(b,t,space) assert(space==0);scales[b]=t.Scale3D end
        function body:SetBoneScaleByName(b,v,space) scales[b]=v end
        function body:CopyPoseFromSkeletalComponent() error('Must not overwrite body/other arm pose') end
        function body:SetBoneLocationByName() end
        function body:SetBoneRotationByName() end
        function body:SetHiddenInGame() end
        function body:SetVisibility() end
        stable_body={ready=true,obj=body}
        source={}
        sockets=0;transforms=0
        local function position(b)
            if b:find('upperarm') then return engine_vec(0,0,0) end
            if b:find('lowerarm') then return engine_vec(30,0,0) end
            if b:find('index') then return engine_vec(63,3,0) end
            if b:find('pinky') then return engine_vec(62,-4,0) end
            return engine_vec(55,0,0)
        end
        function source:GetSocketLocation(b) sockets=sockets+1;return position(b) end
        function source:GetSocketTransform(b) transforms=transforms+1;return {Translation=position(b),Rotation={X=0,Y=0,Z=0,W=1},Scale3D=engine_vec(1,1,1)} end
        km={}
        function km:InverseTransformLocation(t,v)
            return engine_vec(v.X-t.Translation.X,v.Y-t.Translation.Y,v.Z-t.Translation.Z)
        end
        function km:Quat_Rotator(q) return q end
        uevr={api={find_uobject=function() return {get_class_default_object=function() return km end} end}}
    ''')
    lua.execute(text[text.index('function Core.apply_arm_pose('):text.index('function Core.arm_markers(')])
    lua.execute(f"{preview}={{model={{}},bones={{upperarm_{side}='upperarm_{side}',lowerarm_{side}='lowerarm_{side}',hand_{side}='hand_{side}'}}}}")
    start=text.index('local function '+function+'(')
    end=text.index('\nlocal function ',start+1)
    fn=lua.execute(text[start:end]+f'\nreturn {function}')
    v=lambda x,y,z: lua.table_from(dict(x=x,y=y,z=z))
    solution=lua.table_from(dict(elbow=v(30,0,0),wrist=v(55,0,0),stretch=1))
    fn(None,lua.globals().source,v(0,0,0),solution)
    assert lua.globals().destroyed==1
    assert lua.globals().sockets==3 and lua.globals().transforms==3
    assert abs(lua.globals().scales['upperarm_'+side].X-1)<1e-6
    assert abs(lua.globals().scales['lowerarm_'+side].Y-1.16)<1e-6
    assert abs(lua.globals().scales['hand_'+side].X-.16)<1e-6
    assert abs(lua.globals().scales['hand_'+side].Y-.42)<1e-6
    assert abs(lua.globals().scales['hand_'+side].Z-.30)<1e-6
    fn(None,lua.globals().source,v(0,0,0),solution)
    assert lua.globals().destroyed==1
    assert lua.globals().sockets==4 and lua.globals().transforms==5
print('PASS: shared arms destroy only old copies, keep body pose, use full-size bone scales; both sides.')
