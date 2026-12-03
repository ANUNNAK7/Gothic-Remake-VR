"""Package only authored conversion scripts, manifests, documentation and licenses."""
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1]
NAME = "GothicVR-0.3.359"
TOOLS = ROOT / NAME / "tools"
OUTPUT = ROOT / (NAME + "-Public") / (NAME + "-AssetTools.zip")
MEMBERS = (
    "Prepare-PlayerAssets.cmd", "Prepare-PlayerAssets.ps1", "prepare_player_assets.py",
    "prepare_hand_audio.py", "prepare_npc_parts.py", "prepare_creature_parts.py",
    "bake_cut_surface.py", "build_wind_guard.py", "gpart_storage.py",
    "creature_parts_355.json", "player_assets_359.json",
)


if __name__ == "__main__":
    files = {name: TOOLS / name for name in MEMBERS}
    files.update({"README.md": ROOT / "tools/asset-guides/README.md", "README.ru.md": ROOT / "tools/asset-guides/README.ru.md",
                  "COPYING": ROOT / "COPYING", "THIRD_PARTY.md": ROOT / "THIRD_PARTY.md"})
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name, file in sorted(files.items()):
            archive.write(file, name)
    with zipfile.ZipFile(OUTPUT) as archive:
        if archive.testzip() is not None or any(archive.read(name) != file.read_bytes() for name, file in files.items()):
            raise ValueError("AssetTools archive verification failed")
    print(OUTPUT)
