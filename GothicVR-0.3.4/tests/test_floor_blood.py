"""Replay the arc against simple planes and check the Build106 material contracts."""
from pathlib import Path
import math
import os
import subprocess

root=Path(__file__).resolve().parents[1]
src=root/'native/GothicVRBridge/Script'
part=(src/'GothicVRSeveredPart.as').read_text('utf-8-sig')
palette=(src/'GothicVRBloodPalette.as').read_text('utf-8-sig')
section=part[part.index('    void StumpFloorDrop()'):part.index('    void PulseStump()')]
for contract in ('FloorDropsCreated>=3','NextFloorProbe=Now+1.25f','I<=6','T=0.13*I',
                 'Origin+V*T-FVector(0,0,490.0*T*T)','System::LineTraceSingleForObjects',
                 'EObjectTypeQuery::WorldStatic','Floor.bStartPenetrating','Floor.ImpactNormal.Z<0.42',
                 'Ground=DropSurface.Get()','DropSurface=nullptr','Drop.GetAttachParent()!=Ground',
                 'SetWorldScale3D(FVector(1.0))','Lib.FloorMarks.Num()>=24','SetFadeOut(60.0f,5.0f,false)'):
    assert contract in section,contract
assert section.index('System::SetTimer')<section.index('void LandStumpDrop()')<section.index('UDecalComponent::Create')
assert section.count('System::SetTimer')==1 and 'Flight,false' in section
assert 'void Tick(' not in section and 'SetReceivesDecals' not in section

def impact(height,strength,slope=0):
    speed=75+100*strength
    previous=height+3
    for i in range(1,7):
        t=.13*i
        gap=height+25*t-490*t*t-slope*speed*t
        if gap<=0:
            arrival=.13*(i-1+previous/(previous-gap))
            return arrival,speed*arrival
        previous=gap

for h in (8,25,120,190):
    t,dist=impact(h,1)
    assert 0<t<=.78 and abs(h+25*t-490*t*t)<3.1
    assert 0<impact(h,.35)[1]<dist
    assert impact(h,1,.3)[1]<dist
assert impact(450,1) is None

retoc=Path(os.environ.get('GOTHIC_RETOC','retoc.exe'))
utoc=Path(os.environ.get('GOTHIC_GAME_ROOT','.'))/'G1R/Content/Paks/G1R-Windows.utoc'
if retoc.is_file() and utoc.is_file():
    listing=subprocess.check_output([retoc,'list','--path',utoc]).decode('utf8')
    for material in ('MI_BloodSplatter_Decal_V2','MI_BloodDeadPool_Decal'):
        path='/Assets/Environment/General/Decals/00_Materials/'+material
        assert '/Game'+path+'.'+material in palette
        key,=[l.split()[1] for l in listing.splitlines() if l.endswith(path+'.uasset')]
        raw=subprocess.check_output([retoc,'get',utoc,key])
        assert b'FDeferredDecalPS' in raw and b'Albedo Tint' in raw
        if material=='MI_BloodDeadPool_Decal':
            for field in ('Starting Time','Use Game Time','Appearing Duration'):
                assert field.encode() in raw and f'n"{field}"' in palette
    print('PASS: Build106 splatter and pool decal shaders, animation and tint')
print('PASS: pulse budget, delayed placement, slope, distance, misses and owner lifetime')
