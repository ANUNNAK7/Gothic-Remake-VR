from pathlib import Path
from lupa import LuaRuntime
root=Path(__file__).resolve().parents[1]
c=LuaRuntime().execute((root/'scripts/gothic_vr.lua').read_text(encoding='utf-8'))
assert c.magic_cast_pose('/Game/AnimLibrary/Humanoid/Man/Items/RuneScrolls/Cast/Anims/Fire/Firebolt/Montage')
assert not c.magic_cast_pose('/Game/AnimLibrary/Humanoid/Man/Items/RuneScrolls/Cast/Anims/Equip/Equip_Montage')
for pose in ('KnockDown','InteractiveObjects/Bench/Sit','Sprint',''):
    assert not c.magic_cast_pose(pose)
print('PASS: magic pose detection, ordinary interaction/camera poses preserved')
