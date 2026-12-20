"""Explicit wrist sharing: both hands, moving wrist, preserve all downstream reads."""
from pathlib import Path
from test_finger_frame_cost import hand_fixture

src=Path(__file__).resolve().parents[1]/'scripts/gothic_vr.lua'
for direct in (True,False):
    vm=hand_fixture(src,direct)
    vm.execute("""
    local tick,roots,children=0,0,0
    mesh.GetParentBone=function(_,b) if (b-1)%3==0 then return 'wrist' end return b-1 end
    mesh.GetSocketTransform=function(_,b)
        if b=='wrist' then roots=roots+1;return {z=tick*.03} end
        children=children+1;return {z=tick*.05+b*.01}
    end
    for i=1,40 do tick=i;run(1) end
    assert(roots==80 and children==800 and writes==1200)
    """)
print('PASS: same-frame wrist reuse without reusing any posed child or skipping writes')
