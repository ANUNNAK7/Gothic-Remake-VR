"""Export an allowlisted GitHub source tree and corresponding source ZIP."""
import argparse
from pathlib import Path
import shutil
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
VERSION = "0.3.500"
MOD = ROOT / ("GothicVR-" + VERSION)
TEMPLATES = HERE / "github"
RELEASE = ROOT / (MOD.name + "-Public")


def source_files():
    files = {}

    def add(source, destination):
        key = Path(destination).as_posix()
        if key in files or not source.is_file():
            raise ValueError(f"Missing file or duplicate source entry: {source}")
        files[key] = source

    for path in sorted((ROOT / "licenses").glob("*")):
        add(path, path.relative_to(ROOT))
    for name in ("README.md", "README.ru.md", "README.de.md", "README.pl.md", "README.es.md", "README.fr.md", "README.it.md", "README.pt-BR.md", "README.zh-CN.md", "README.ja.md",
                 "DEVELOPMENT.md", "COPYING", "THIRD_PARTY.md", "requirements-dev.txt"):
        add(TEMPLATES / name, name)
    add(TEMPLATES / "source.gitignore", ".gitignore")
    for name in ("prepare_checkout.py", "check.py"):
        add(TEMPLATES / name, Path("tools") / name)
    for suffix in ("", ".ru", ".de", ".pl", ".es", ".fr", ".it", ".pt-BR", ".zh-CN", ".ja"):
        add(TEMPLATES / ("AssetTools" + suffix + ".md"), Path("tools/asset-guides") / ("README" + suffix + ".md"))
    for name in ("COPYING", "THIRD_PARTY.md"):
        add(TEMPLATES / name, Path("tools/asset-guides") / name)
    add(TEMPLATES / "build_asset_tools.py", "tools/build_asset_tools.py")
    for pattern in ("scripts/*.lua", "native/GothicVRBridge/*.json", "native/GothicVRBridge/Script/*.as",
                    "native/GothicVRBridge/ScriptPatches/*.patch*", "native/FingerInput/API.h", "native/FingerInput/openvr_capi.h",
                    "native/FingerInput/LICENSE-OpenVR.txt", "native/FingerInput/fingers.cpp", "native/FingerInput/build.ps1",
                    "native/FingerInput/controller_actions.hpp", "native/FingerInput/test_controller.*",
                    "native/OpenXRControllerActions/*.cpp", "native/OpenXRControllerActions/build.ps1",
                    "native/OpenXRControllerActions/sdk/*.h", "native/OpenXRControllerActions/sdk/LICENSE",
                    "native/OpenXRControllerActions/tests/*.cpp", "native/OpenXRControllerActions/tests/*.ps1",
                    "native/OpenXRControllerActions/tests/README.md",
                    "openxr_layers/GothicVRControllerActions.json",
                    "tests/test_*.py", "tests/foreign_world_grip.lua", "tests/fixtures/*.json", "tests/RuntimeChoiceUI.cs", "tests/trajectory*.json", "tests/outfit_meshes.json", "tools/*.py", "tools/*.json", "tools/PaletteWood.png", "tools/Prepare-PlayerAssets.cmd", "tools/Prepare-PlayerAssets.ps1", "mouse_bridge.py"):
        for path in MOD.glob(pattern):
            add(path, path.relative_to(ROOT))
    for name in ("export_source.py", "PlayerLanguage.cs", "player_text.py", "player_languages.tsv", "build_player_release.py", "check_player_release.py", "check_release_launcher.py",
                 "Launcher.cs", "LauncherUpdates.cs", "ReleaseSetup.cs", "RuntimeChoice.cs", "public_menu.py", "public_menu.lua", "public_menu_i18n.lua", "test_public_menu.py",
                 "play.py", "win_game.py", "setup_core.py", "telemetry.py", "release_payload.py", "external_resources.py", "optional-assets.json",
                 "cursor/build.ps1", "cursor/cursor_plugin.c", "cursor/CursorRepair.cs", "cursor/gothic_cursor_recovery.lua",
                 "github/COPYING", "github/requirements-dev.txt", "github/source.gitignore", "github/prepare_checkout.py", "github/check.py", "github/build_asset_tools.py"):
        add(HERE / name, Path("installer") / name)
    for pattern in ("defaults/*.txt", "defaults/*.json", "defaults/data/*.json", "release-guides/*.md", "github/*.md"):
        for path in HERE.glob(pattern):
            add(path, path.relative_to(ROOT))
    return files


def export(tree, archive):
    files = source_files()
    if tree.exists():
        existing = {p.relative_to(tree).as_posix() for p in tree.rglob("*") if p.is_file()}
        if existing != set(files) or any((tree / key).read_bytes() != src.read_bytes() for key, src in files.items()):
            raise FileExistsError(f"Export already exists and differs: {tree}. Choose a new --tree.")
    else:
        tree.mkdir(parents=True)
        for key, original in files.items():
            dest = tree / key
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(original, dest)
    archive.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=archive.parent) as temporary:
        candidate = Path(temporary) / archive.name
        with zipfile.ZipFile(candidate, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as bundle:
            for name in sorted(files):
                # Fixed ZIP metadata keeps the archive reproducible after extraction.
                entry = zipfile.ZipInfo(name)
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                bundle.writestr(entry, (tree / name).read_bytes(), compress_type=zipfile.ZIP_DEFLATED,
                                compresslevel=9)
        with zipfile.ZipFile(candidate) as bundle:
            if bundle.testzip() is not None or any(bundle.read(name) != path.read_bytes() for name, path in files.items()):
                raise ValueError("Source archive verification failed")
        candidate.replace(archive)
    print(f"{len(files)} source and documentation files in {archive.name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tree", type=Path, default=ROOT / (MOD.name + "-GitHub-Public"))
    parser.add_argument("--archive", type=Path, default=RELEASE / (MOD.name + "-Source.zip"))
    args = parser.parse_args()
    export(args.tree, args.archive)
