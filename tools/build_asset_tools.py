"""Select the files needed to generate optional assets from a player's installation."""
from pathlib import Path

MEMBERS = (
    "Prepare-PlayerAssets.cmd", "Prepare-PlayerAssets.ps1", "prepare_player_assets.py",
    "prepare_hand_audio.py", "prepare_npc_parts.py", "prepare_creature_parts.py",
    "bake_cut_surface.py", "build_wind_guard.py", "gpart_storage.py",
    "creature_parts_355.json", "player_assets_359.json", "bake_proximal_skin.py",
    "prepare_close_parts.py", "project_close_edges.py", "prepare_loose_jaws.py",
    "stock_jaw_morph.py", "transfer_stock_jaw.py", "proximal_skin_sha256.json",
    "prepare_face_detail.py", "face_detail_sha256.json", "build_easel_override.py", "bake_oil_paint.py", "PaletteWood.png",
    "loose_jaws_sha256.json", "cut_reference.py", "cut_reference_371.json",
)


def player_asset_files(root, version):
    tools = Path(root) / ("GothicVR-" + version) / "tools"
    docs = Path(root) / "installer/github"
    files = {name: tools / name for name in MEMBERS}
    for lang in ("", ".ru", ".de", ".pl", ".es", ".fr", ".it", ".pt-BR", ".zh-CN", ".ja"):
        files["README" + lang + ".md"] = docs / ("AssetTools" + lang + ".md")
    files.update({name: docs / name for name in ("COPYING", "THIRD_PARTY.md")})
    for path in files.values():
        if not path.is_file():
            raise FileNotFoundError(path)
    return files
