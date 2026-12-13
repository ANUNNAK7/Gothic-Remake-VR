from pathlib import Path

script = (Path(__file__).resolve().parents[1] /
          'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text(encoding='utf8')
search = script.split('bool FindReleasedStand(', 1)[1].split('void EndDowned(', 1)[0]
fan = search.split('FString Trials=', 1)[1]
assert 'ReleasedBlockNormal.Z' in search and 'Away=ReleasedBlockNormal' in search
for check in ('Radius<=80', 'HipFloor.Component,Ground', 'Ground.ImpactNormal.DotProduct',
              '!ReleasedPocketClear(T,Hip,Ground.ImpactPoint)', '!RecoveryFloorAt(T,Ground.ImpactPoint,At)',
              '!PalmPathClear(T,At+FVector(0,0,2),At,true)'):
    assert check in fan and fan.index(check) < fan.index('Dest=At;Clear=true')
assert 'Directions.Add(Side)' in fan and 'Directions.Add(-Side)' in fan
assert 'mid_floor' in fan and 'chest_path' in fan
print('PASS: bounded wall-side search requires connected support and free full capsule')
