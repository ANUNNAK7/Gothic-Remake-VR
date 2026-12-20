"""Use the real weapon solver, hand sampling and damage request path."""
import runpy
from pathlib import Path

fixture = runpy.run_path(str(Path(__file__).with_name("test_weapon_world_reload.py")))
vm, src = fixture["lua"], fixture["source"]
vm.execute("""
local function v(x,y,z) return {x=x,y=y,z=z} end
local origin,tip=v(0,0,0),v(100,0,0)
local normal=v(0,-1,0)
local q={X=0,Y=0,Z=0,W=1}
local close=Core.blade_recoil(origin,tip,normal,0,1)
local far=Core.blade_recoil(origin,tip,normal,1,1)
assert(math.abs(far.z)>math.abs(close.z))
assert(not Core.recoil_quat(Core.blade_recoil(origin,tip,v(1,0,0),1,1),1,q))
for _,hz in ipairs({30,45,60,72,90,120,144}) do
    local last=-30
    for frame=0,math.ceil(.145*hz) do
        local f=math.max(0,1-frame/(hz*.145))
        local r=Core.recoil_quat(far,f*f*(3-2*f),q)
        local moved=Core.rotate_by_quat(r,tip)
        assert(moved.y>=last and moved.y<=0 and math.abs(Core.distance(origin,moved)-100)<1e-6)
        last=moved.y
    end
    assert(math.abs(last)<.00001)
    local s,m,x={},{},0
    local function move(speed,duration)
        for i=1,math.floor(duration*hz+.5) do
            x=x+speed/hz
            Core.hand_swing_step(s,m,v(x,0,0),1/hz,true,1.8)
        end
    end
    move(0,.1);move(3,.33)
    assert(s.number==1 and Core.swing_hit(s,'opponent'))
    move(-1.12,.2);move(3,.25)
    assert(s.number==2 and Core.swing_hit(s,'opponent') and not Core.swing_hit(s,'opponent'))
    move(3,.55)
    assert(s.number==2)
end
local blade={a=v(0,0,0),b=v(0,0,80),world_radius=2,old_a=v(30,0,0),old_b=v(30,0,80)}
assert(Core.guard_gap(blade,v(0,0,25),0)==28)
assert(Core.guard_gap(blade,v(0,0,25),.5)==13)
assert(Core.guard_gap(blade,v(0,0,25),1)==0)
assert(Core.guard_gap(blade,v(0,0,-18))==16)
-- Contact before the first full hand-speed sample. One reaction, no damage swing.
pickup.suspend_blade();rig.bow_pose=false;equip()
local npc=opponent()
local sounds=0
pickup.runtime.QueueVRClashSound=function()sounds=sounds+1;return true end
contact.hand_motion={speed=1.1}
step();step()
assert(sounds==1 and recoils==1 and last_recoil==0 and not contact.swing.active)
-- Guarding against an incoming strike must not also tell the NPC to counter.
pickup.suspend_blade();equip();npc=opponent()
pickup.runtime.ResolveVRBladeClash=function()return true end
contact.hand_motion={speed=1.7};step();assert(recoils==1)
pickup.suspend_blade()
""")
vm.execute(src[src.index("local direct_trial="):src.index("local function request_contact_attack(")] + """
dialogue_input={}
direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true
local actor={get_full_name=function()return 'Guard' end,is_a=function()return true end}
local calls=0
local hero={}
local tag,distance
local strings={Conv_StringToName=function(_,s) return s end}
uevr.api.find_uobject=function()return {get_class_default_object=function() return strings end} end
pickup.inventory_bridge=function()return {IsVRFinishingTarget=function()return false end}end
pickup.runtime={IsCorpse=function()return false end,QueueVRBladeMark=noop,
    QueueVRMeleeHit=function(_,h,a,hit,t,lodge,low,gap)
        assert(h==hero and a==actor)
        calls=calls+1;tag=t.TagName;distance=gap
        return true
    end}
pickup.prepare_blade_lodge=noop
rig.enemy_blades={[actor]={a={x=0,y=0,z=0},b={x=0,y=0,z=100},world_radius=2,tick=state.ticks}}
local function hit(n,time,speed,elapsed,edge,exact,swept,diagonal)
    contact.swing={number=n,active=true,peak_speed=7.3,travel=.6,elapsed=elapsed,
        direction={x=diagonal and .71 or 0,y=diagonal and -.71 or -1,z=0}}
    contact.hand_motion={speed=speed};contact.clock=time
    contact.motion={row={swing=n,direction=diagonal and 'не определено' or 'сверху вниз'},right={x=1,z=0}}
    local e={swing=n}
    local body={exact=exact,point={x=67,y=0,z=30},edge_time=.5}
    local from=swept and {};local to=swept and {}
    for i=1,4 do try_direct_trial(hero,actor,{},e,body,false,from,to,edge,from,to) end
    return e
end
-- Timing and speeds from the observed forearm contact on swing 47.
assert(hit(47,1,5.27,.64,11.55,true,true).direct_called and calls==1 and distance==65)
assert(hit(48,1.12,3,.12,4,true,true).damage_gate=='target_cooldown')
assert(hit(48,1.36,3,.12,4,true,true,true).direct_called and calls==2)
assert(tag=='Combat.Attack.Top')
assert(hit(49,2,1.05,.17,3.8,true,true).direct_called and calls==3)
assert(not hit(50,3,.7,.2,6,true,true).direct_called)
assert(not hit(51,4,3,.64,2,true,true).direct_called)
assert(not hit(52,5,3,.64,8,false,true).direct_called)
assert(not hit(53,6,3,.64,8,true,false).direct_called)
assert(not hit(54,7,3,1.72,8,true,true).direct_called)
contact.parried={[actor]=55}
assert(hit(55,8,2,.15,5,true,true).damage_gate=='weapon_clash' and calls==3)
""")
print("PASS: rebound, blade reach, crossing before a full swing, recovery at seven frequencies, visible cuts and clash priority")
