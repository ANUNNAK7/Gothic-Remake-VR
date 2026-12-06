"""Drive the normal blade solver, including a contact without a combat stance."""
from pathlib import Path
import runpy


fixture = runpy.run_path(str(Path(__file__).with_name("test_weapon_world_reload.py")))
fixture["lua"].execute("""
rig.bow_pose=false
pickup.suspend_blade()
equip()
local opponent_actor=opponent()
local sounds,pulses=0,0
pickup.runtime.QueueVRClashSound=function(_,npc,point)
    assert(npc==opponent_actor and point.X)
    sounds=sounds+1
    return true
end
vr.get_left_joystick_source=function() return 7 end
vr.get_right_joystick_source=function() return 8 end
vr.trigger_haptic_vibration=function(_,duration,_,amp,source)
    assert(duration>0 and amp>0 and source==7)
    pulses=pulses+1
end
cfg.weapon_left=true
contact.hand_motion={speed=2.5}
step()
assert(sounds==1 and pulses==1 and rig.wall_active and sent.b.X<32)
local touch=rig.clash_touch
step()
assert(sounds==1 and pulses==1 and touch==rig.clash_touch)
bodies={}
step()
assert(rig.wall_active and rig.stopped_weapon.visible and sent.a.X<5)
for i=1,10 do step() end
assert(not rig.wall_active and rig.weapon.visible and sent.a.X==5)
pickup.suspend_blade()
assert(not rig.clash_touch)
-- A Build106 guard can be confirmed even when the visual clash callback
-- missed the transient intersection. The receipt belongs to the weapon hand.
bodies={};pickup.runtime.WeaponGuardSignal=4;contact.clock=3
local received={}
vr.trigger_haptic_vibration=function(_,duration,_,amp,source)
    received[#received+1]={source,amp};assert(duration>.01)
end
cfg.weapon_left=false
step();assert(#received==0)
pickup.runtime.WeaponGuardSignal=5
step();step();assert(#received==1 and received[1][1]==8 and received[1][2]>.65)
rig.support_hold=true;contact.clock=3.4;pickup.runtime.WeaponGuardSignal=6
step();step();assert(#received==3 and received[2][1]==8 and received[3][1]==7)
assert(received[3][2]>0 and received[3][2]<received[2][2])
pickup.suspend_blade();step();assert(#received==3)
""")
print("PASS: left-hand clash sound and pulse once, checked rebound and return")
