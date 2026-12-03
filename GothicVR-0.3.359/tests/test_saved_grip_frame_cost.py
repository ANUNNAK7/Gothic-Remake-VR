"""Exercise copy_hand_pose with moving parents, a different item and a live spell.

Pass --baseline ../GothicVR-0.3.270 to count calls in the previous build too.
"""
import argparse
from pathlib import Path

from lupa import LuaRuntime


def simulate(root):
    source = (root / 'scripts/gothic_vr.lua').read_text(encoding='utf-8')
    lua = LuaRuntime()
    lua.globals().Core = lua.execute(source)
    start = source.index('local function copy_hand_pose(')
    lua.execute(source[start:source.index('local function update_right_hand(', start)] +
                '\napply=copy_hand_pose')
    return dict(lua.execute("""
        cfg={};state={};local frame=0
        local count={parent=0,convert=0,name=0,socket=0,write=0}
        local km={}
        function km:Quat_Rotator(q) count.convert=count.convert+1;return {angle=q.X} end
        function km:TransformRotation(p,r) return p.angle+r.angle end
        StructObject={new=function()return {}end}
        uevr={api={find_uobject=function()return {get_class_default_object=function()return km end}end}}
        local hand={finger_math=km,wrist=0,scale=1,fingers={}}
        rig={right_driver=hand};local a={side='r',fingers={}};local b={side='r',fingers={}}
        for i=1,15 do
            local key=tostring(i)
            local bone={i=i,to_string=function() count.name=count.name+1;return key end}
            hand.fingers[i]={bone=bone}
            a.fingers[key]={x=i*.01,y=0,z=0,w=1}
            if i%3~=0 then b.fingers[key]={x=-i*.02,y=0,z=0,w=1} end
        end
        local world={}
        local mesh={SetBoneScaleByName=function()end}
        function mesh:GetParentBone(bone) count.parent=count.parent+1;return bone.i-1 end
        function mesh:GetSocketTransform(parent,space)
            assert(space==0);count.socket=count.socket+1;return {angle=world[parent]}
        end
        function mesh:SetBoneRotationByName(bone,r,space)
            assert(space==0);count.write=count.write+1;world[bone.i]=r
        end
        local animated={GetSocketTransform=function(_,bone,space)
            assert(space==3);return {Rotation={X=frame*.1+bone.i*.03}}
        end}
        for tick=1,110 do
            frame=tick;state.magic_cast=tick>=101 and tick<=105
            rig.weapon_grip=tick<=100 and a or b
            local expected={}
            for i=0,15 do world[i]=tick+i*.4;expected[i]=world[i] end
            for i=1,15 do
                local angle
                if state.magic_cast then angle=tick*.1+i*.03
                elseif tick<=100 then angle=i*.01
                elseif i%3~=0 then angle=-i*.02 end
                if angle then expected[i]=expected[i-1]+angle end
            end
            apply(mesh,hand,animated)
            for i=1,15 do assert(math.abs(world[i]-expected[i])<1e-9) end
        end
        return count
    """))


root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--baseline', type=Path)
args = parser.parse_args()
current = simulate(root)
assert current == dict(parent=15, convert=100, name=30, socket=1625, write=1625), current
if args.baseline:
    previous = simulate(args.baseline)
    assert current['socket'] == previous['socket'] and current['write'] == previous['write']
    print('Baseline', previous)
print('PASS: all moving joint rotations match, including animated casts and partial grips.', current)
