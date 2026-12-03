"""Exercise the production palm-contact submission and its conservative input fallbacks."""
from pathlib import Path

from lupa import LuaRuntime

source = (Path(__file__).resolve().parents[1] / "scripts/gothic_vr.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.globals().Core = lua.execute(source)
body_input = source[source.index("function pickup.body_input("):source.index("function pickup.pull(")]
start = source.index("        local push=false", source.index("function pickup.contact_hand("))
end = source.index("        contact.pressure=", start)
lua.execute("""
pickup={held_torch=function()return false end}
function live(x)return x~=nil end
function engine_vec(x,y,z)return {X=x,Y=y,Z=z} end
pickup.runtime={SubmitBody=function(_,hand,actor,bone,p,g,v,grip,n,serial,push)
    received={hand=hand,actor=actor,p=p,g=g,v=v,grip=grip,n=n,serial=serial,push=push}
end}
state={ticks=100,hmd_active=true,grip_l=false,grip_r=false,palm_input_tick=100,
       finger_trigger_l=0,finger_trigger_r=0}
menu_pointer={};rig={};h={}
touch={actor={},point={x=2,y=0,z=0},normal={x=0,y=0,z=1},body={}}
prior_goal={};pressure_goal={x=2,y=0,z=-1};velocity={x=0,y=0,z=-60};dt=.016
function points(side)
    local mirror=side=='r' and 1 or -1
    return {{x=0,y=0,z=0},{x=8,y=-3*mirror,z=0},{x=7,y=3*mirror,z=0}}
end
""" + body_input + "\nfunction submit(side)\n local palm_points=points(side)\n" + source[start:end] + "\nend")
lua.execute("""
for _,side in ipairs({'l','r'}) do
    local hand=side=='l' and 0 or 1
    submit(side);assert(received.push and received.hand==hand and received.v.Z==-60 and received.p.X==2)
    touch.persistent=true;velocity.z=0
    submit(side);assert(received.push)
    touch.persistent=nil;velocity.z=-60
    state['finger_trigger_'..side]=.8;submit(side);assert(not received.push)
    state['finger_trigger_'..side]=0;state['grip_'..side]=true;submit(side);assert(not received.push)
    state['grip_'..side]=false;state.palm_input_tick=80;submit(side);assert(not received.push)
    local curls={index=.1,middle=.1,ring=.1,pinky=.1,level='partial'}
    state.read_fingers=function()return curls end;submit(side);assert(received.push)
    curls.middle=.8;submit(side);assert(not received.push)
    -- Quest can report a curled skeletal index on light trigger touch. Match
    -- the index actually drawn by the right-hand controller pose.
    curls.middle=.1;curls.index=.58;curls.level='estimated';curls.trigger_touch=true;curls.trigger_pull=0
    submit(side);assert(received.push==(side=='r'))
    curls.index=.1;curls.level='partial'
    curls.middle=.1;touch.normal.z=-1;submit(side);assert(not received.push)
    touch.normal.z=1;state.read_fingers=nil;state.palm_input_tick=100
    for _,key in ipairs({'menu_def','climb','self_grab','npc','purse','crossbow_hold','colony_map'}) do
        h[key]={};submit(side);assert(not received.push,key);h[key]=nil
    end
    touch.body.nonhuman=true;submit(side);assert(not received.push);touch.body.nonhuman=nil
    touch.corpse=true;submit(side);assert(not received.push);touch.corpse=nil
    -- Same helper called by the finger and NPC grip paths, with their actual arity.
    pickup.body_input(side,touch,pressure_goal,velocity,false);assert(not received.push)
    pickup.body_input(side,touch,pressure_goal,velocity,true);assert(received.grip and not received.push)
end
pickup.body_input('weapon',touch,pressure_goal,velocity,false)
assert(received.hand==2 and not received.push)
""")
print("PASS: mirrored palm orientation, retained contact, fresh curls and controller fallback, occupied hands, grip, fingertip and weapon inputs")
