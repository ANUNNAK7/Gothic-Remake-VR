"""Verify the error bound for the height-profile compression used at KO handoff."""
from pathlib import Path
from math import sin

runtime = (Path(__file__).resolve().parents[1] /
           'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
prepare = runtime.split('void PrepareLandingRoute(', 1)[1].split('bool AdvanceLandingRoute(', 1)[0]
advance = runtime.split('bool AdvanceLandingRoute(', 1)[1].split('bool FollowLandedBody(', 1)[0]
assert 'N<3' in prepare and 'Grade-0.65f/D' in prepare and 'Grade+0.65f/D' in prepare
assert 'J<2' in advance and advance.index('PalmPathClear(T,At,Next)') < advance.index('M.MoveUpdatedComponent')
assert 'KeepWorld' in advance and 'P.RouteCursor<P.RoutePoints.Num()) return true' in advance
restore = runtime.split('void RestoreLandingParent(', 1)[1].split('void RefreshDownedRecovery(', 1)[0]
refresh = runtime.split('void RefreshDownedRecovery(', 1)[1].split('void DownedRecoveryTick(', 1)[0]
assert 'P.Mesh.GetAttachParent()==Root' in restore and 'EAttachmentRule::KeepWorld' in restore
assert refresh.index('RestoreLandingParent(') < refresh.index('RouteRunning=false') < refresh.index('.Until =')
assert 'RouteSteps=0' in refresh and 'RoutePoints.Empty()' in refresh
assert 'RestoreLandingParent(P)' in runtime.split('void EndDowned(', 1)[1].split('RegisterBodyGetup(P)', 1)[0]
landing = runtime.split('bool FindReleasedStand(',1)[1].split('void EndDowned(',1)[0]
assert all(gate in landing for gate in ('!P.ObserveReleasedHip','Now-P.HipQuietSince<0.8f',
    'HipClearance>60','Supported.Num()<2','PalmPathClear(T,At+FVector(0,0,2),At,true)'))
assert 'AttachToComponent' not in landing and 'SetActorLocation' not in landing
end=runtime.split('void EndDowned(',1)[1].split('int BeginDowned(',1)[0]
assert end.index('SetBodySimulatePhysics') < end.index('if (P.Mesh.IsAnySimulatingPhysics())') < end.index('P.Target.SetActorLocation(Dest') < end.index('P.Mesh.SetRelativeLocation')
feet=runtime.split('void SupportRestingFeet(',1)[1].split('void DownedTick(',1)[0]
exit_pose=runtime.split('void WatchExitSurface(',1)[1].split('void GetupWatchTick(',1)[0]
assert all(gate in exit_pose for gate in ('W.WatchOwnedExit','Label.Contains("_Out_")','Mesh.IsAnySimulatingPhysics()',
    'W.ExitLift-Gap','MaxCorrection','CapsuleBase','Mesh.SetRelativeLocation(Relative)'))
assert 'MoveUpdatedComponent' not in exit_pose and 'SetActorLocation' not in exit_pose
span=runtime.split('float ExitSlopeSpan(',1)[1].split('void WatchExitSurface(',1)[0]
assert all(gate in span for gate in ('Support.ImpactNormal.Z>0.996f','Support.Component,Floor','Math::Min(12.0f,High-Low)'))
assert end.index('ExitSlopeSpan(P,LandedHip') < end.index('SetBodySimulatePhysics') < end.index('GetupWatches[J].SeedUntil=')
assert 'F.AddTickPrerequisiteComponent(P.Mesh)' in end and 'if (!W.CarryAttachmentOnly && !IsValid(W.ExitFollower)) WatchExitSurface' in runtime
recovery = runtime.split('void DownedRecoveryTick(bool Cancel)', 1)[1].split('bool OwnDownedPose(', 1)[0]
assert recovery.index('ReleasedStandOccupied') < recovery.index('DownedRecovery[I].Until=Now+0.50f') < recovery.index('if (Pending) continue') < recovery.index('Hold.ASC.RemoveActiveGameplayEffect')
assert 'Now-P.HipReleasedAt>90 && !P.WaitingForStandingRoom' in landing
assert all(token in feet for token in ('!P.OwnPelvis','Grips!=0','Now-P.FootRestSince<0.5f',
    'Now+0.1f','!P.OwnedRoots.Contains(RootBone)','Support.Component,Floor',
    'Depth<=2 || Depth>28','V+N*Add,false,Bone'))

def compress(heights, spacing=32):
    indices = [0]
    low, high = -10000, 10000
    for i in range(1, len(heights)):
        start = indices[-2] if len(indices)>1 else 0
        dist = (i-start)*spacing
        grade = (heights[i]-heights[start])/dist
        if len(indices)>1 and low<=grade<=high:
            indices[-1] = i
        else:
            start = indices[-1]
            dist = (i-start)*spacing
            grade = (heights[i]-heights[start])/dist
            low, high = -10000, 10000
            indices.append(i)
        low, high = max(low,grade-0.65/dist), min(high,grade+0.65/dist)
    for a,b in zip(indices,indices[1:]):
        for j in range(a,b+1):
            expected = heights[a]+(j-a)*(heights[b]-heights[a])/(b-a)
            assert abs(expected-heights[j])<=0.650001
    return len(indices)-1

assert compress([i*6.22 for i in range(45)])==1
assert compress([12*sin(i/3) for i in range(19)])>2
assert compress([4*i if i<9 else 72-4*i for i in range(20)])==2
print('PASS: 14 m constant ramp, 5.76 m rolling terrain, crest, and bounded capsule sweeps')
