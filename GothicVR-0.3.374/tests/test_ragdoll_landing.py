"""Model the landing detector with no VR input, separating contact from ordinary rest."""
from pathlib import Path
from math import sqrt

source=(Path(__file__).resolve().parents[1]/'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf-8')
landing=source.split('void LandingTick()',1)[1].split('void WakeCorpseContact(',1)[0]
assert 'LandingTick();' in source.split('void Tick(float DeltaSeconds)',1)[1]
for bone in ('hand_l', 'foot_r', 'head', 'upperarm_l', 'thigh_r'):
    assert f'Candidates.Add(n"{bone}")' in landing
for token in ('SphereOverlapActors','Now+0.35f','LandingActors.Num()>=16','Now+2.0f','Held.Contains(T)',
              'Mesh.WakeRigidBody(B)','Mesh.SetPhysicsLinearVelocity(Step,true,B)'):
    assert token in landing
for forbidden in ('GetAllActors','WakeAllRigidBodies','RefreshDownedRecovery','Action_Ragdoll','SetPhysicalMaterial','SetCollision'):
    assert forbidden not in landing

def step(span, previous, speed, limb_speed, evidence, remembered, time_left, supported=True):
    residual=evidence>0 and time_left>0 and speed<12 and span>=previous-.15
    drive=remembered if residual else speed
    if min(span,previous)<=0 or span<15 or (not residual and span-previous<.5) or limb_speed>8 or drive<18:
        return 0,False
    evidence+=1
    return evidence,evidence>=2 and supported

assert step(37,35,42,0,0,42,.22)==(1,False)
assert step(39,37,43,1,1,43,.22)==(2,True)
assert step(37,37,0,0,1,42,.14)==(2,True)
assert not step(37,37,0,0,1,42,0)[1]
assert not step(37,37,0,0,0,42,.14)[1]
assert not step(36,37,0,0,1,42,.14)[1]
assert not step(39,37,43,1,1,43,.22,False)[1]
assert not step(39,37,43,15,1,43,.22)[1]
assert 'LoadedJoint=Was>3.0f && Link.Size()-Was>0.45f' in landing
assert 'LoadedJoint?JointMotion:' in landing
assert landing.count('T.IsActorBeingDestroyed()')==2
assert 'LandingActors[J].State==2 && Now>=LandingActors[J].Until' in landing
for axis in ('10,0,0','0,10,0'):
    for sign in ('+','-'):
        assert f'Point{sign}FVector({axis})' in landing
def joint_loaded(previous, now, outward):
    return previous>3 and now-previous>.45 and outward>18
assert joint_loaded(14,14.7,22) and joint_loaded(14.7,15.3,20)
assert not joint_loaded(14,14.1,0) and not joint_loaded(14,15,-22)
# Clamping the correction to the measured contact plane cannot increase
# penetration speed for a horizontal floor, vertical wall or sloping rubble.
for n in ((0,0,1),(1,0,0),(0,.6,.8)):
    for motion in ((20,0,-50),(0,45,-3),(-75,0,-20)):
        dot=sum(v*w for v,w in zip(motion,n))
        free=[v-min(dot,0)*w for v,w in zip(motion,n)]
        length=sqrt(sum(v*v for v in free))
        push=[v*min(1,40/max(1e-12,length)) for v in free]
        assert sum(v*w for v,w in zip(push,n))>=-1e-8
        assert sum(v*v for v in push)<=1600.00001
print('PASS: unassisted landing, recent torso arrest, honest rest, support, bounded sliding')
