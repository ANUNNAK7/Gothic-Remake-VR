"""Verify that the optional night correction runs and restores on the VR owner."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
lua = (root / "scripts/gothic_vr.lua").read_text("utf8")
native = root / "native/GothicVRBridge/Script"
runtime = (native / "GothicVRRuntime.as").read_text("utf8")
fires = (native / "GothicVRDistantFires.as").read_text("utf8")

assert "distant_fires=true" in lua and "'distant_fires'" in lua.split("pickup.settings_keys=", 1)[1].splitlines()[0]
assert "cfg.enabled and state.hmd_active==true and cfg.distant_fires" in lua
assert "pickup.runtime.VRDistantFireLights=use_fire_lights" in lua
assert "TickDistantFires();" in runtime.split("void Tick(float DeltaSeconds)", 1)[1]
assert "DistantFires.Reset()" in runtime.split("void EndPlay(EEndPlayReason", 1)[1].split("ReleaseLutePicker", 1)[0]
for setting in ("SetCastShadows", "ExecuteConsoleCommand", "SpawnActor"):
    assert setting not in fires
print("PASS: night lighting preference, heartbeat, game-tick ownership and cleanup wiring")
