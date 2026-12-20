"""Cloth experiments must not be loaded or polled while ordinary hand physics stays enabled."""
from pathlib import Path

base = Path(__file__).resolve().parents[1]
runtime = (base / 'native/GothicVRBridge/Script/GothicVRRuntime.as').read_text('utf-8-sig')
lua = (base / 'scripts/gothic_vr.lua').read_text('utf-8-sig')
for marker in ('GetVRHem', 'FVRGarmentContact', 'SubmitVRGarmentHand', 'Garments.Tick', 'BeginVRGarmentNeighbors'):
    assert marker not in runtime and marker not in lua, marker
for marker in ('pickup.garment_hand', 'h.hem_touch', 'held_hem', 'cloth_registry_tick'):
    assert marker not in lua, marker
assert not list((base / 'native').rglob('GothicVRGarment.as'))
assert not list((base / 'native').rglob('GothicVRSyraHem.as'))
assert 'function pickup.update_palm_box(' in lua and 'pickup.finger_contacts' in lua
