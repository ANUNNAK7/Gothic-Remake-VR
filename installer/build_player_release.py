"""Build the public Windows setup. UEVR and gameplay media are acquired separately."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import py_compile
import shutil
import subprocess
import sys
import tempfile
import zipfile

from lupa.lua54 import LuaRuntime
from public_menu import public_lua
from release_payload import extract_payload
from github.build_asset_tools import player_asset_files


HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
VERSION = "0.3.500"
MOD = ROOT / ("GothicVR-" + VERSION)
OUT = ROOT / ("GothicVR-" + VERSION + "-Public")
ARCHIVE = "GothicVR-" + VERSION + "-Setup-Win64.zip"
DONOR = next((p for p in (ROOT/ARCHIVE, OUT/ARCHIVE,
                         ROOT/"GothicVR-0.3.4-Public/GothicVR-0.3.4-Setup-Win64.zip",
                         ROOT/"GothicVR-0.3.374-Public/GothicVR-0.3.374-Setup-Win64.zip",
                         ROOT/"GothicVR-0.3.359-Public/GothicVR-0.3.359-Setup-Win64.zip",
                         ROOT/"GothicVR-0.3.330-Release/GothicVR-0.3.330-Win64.zip") if p.is_file()), ROOT/ARCHIVE)
DONOR_HASH = "570f70d86e00df0d35cf36e1bcdf3e941e15d270cc3fa8576706cb41ae7ead4a"
VENDOR_MANIFEST_HASH = "c8badc7f5ca7a76f8a5fd29dd78483b81bbbaf5ddcfe8e206dbda8f385bc9bf5"
OPTIONAL_MANIFEST_HASH = "54f37c0cfd79b20c2f3da225292c9134df70970ea28c5969f8261a996222ec7e"
PLUGIN_HASHES = {"GothicVRFingerInput.dll":"00b7d2dad6f1c204a6ee185765a236d4df949245e32a45d9783bbf9f3512eda3",
                 "GothicVRCursor.dll":"51bfbc5eb9a52a13cef5240771525ee68d898405d23a51e2a56e1868afc71d0e"}
OPENXR_PLUGIN_HASHES = {
    "GothicVRFingerInput.dll": "9198b6b4d1f10a09d92caed12038965b9022f2985fc030779febd5478459c076",
    "GothicVRControllerActions.dll": "4d5260de6926012374a5432ea2d031dff01fd7b944b016e64a64d696f7b102b1",
}
GUIDES = tuple(stem + suffix + ".md" for stem in ("README", "Install", "Controls")
               for suffix in ("", ".ru", ".de", ".pl", ".es", ".fr", ".it", ".pt-BR", ".zh-CN", ".ja"))

def asset_tools():
    return {"AssetTools/" + name: path for name, path in player_asset_files(ROOT, VERSION).items()}

def notices():
    names = ("DotNet-ThirdParty.txt", "DotNet.txt", "GORE-ThirdParty.md", "GORE.txt", "OpenVR.txt",
             "OpenXR.txt", "PyOpenVR.txt", "Python.txt", "UEVR-API-MIT.txt", "UEVR.txt")
    files = {"licenses/" + name: ROOT/"licenses"/name for name in names}
    files.update({name: HERE/"github"/name for name in ("COPYING", "THIRD_PARTY.md")})
    return files

def player_files():
    return {"Setup.exe", "GothicVR.exe", *GUIDES, *asset_tools(), *notices()}
CSC = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def controller_profile_files(mod, version, development_plugins=False):
    files = [mod/"plugins/GothicVRFingerInput.dll", HERE/"cursor/bin/GothicVRCursor.dll"]
    hashes = PLUGIN_HASHES
    if version not in ("0.3.330", "0.3.359"):
        files.append(mod/"plugins/GothicVRControllerActions.dll")
        hashes = {**PLUGIN_HASHES, **OPENXR_PLUGIN_HASHES}
        manifest = "openxr_layers/GothicVRControllerActions.json"
        data = (mod/manifest).read_bytes()
        layer = json.loads(data)["api_layer"]
        if layer["name"] != "XR_APILAYER_GOTHICVR_controller_actions" or layer["library_path"] != "../plugins/GothicVRControllerActions.dll":
            raise ValueError("The controller layer manifest does not point to the bundled plugin.")
        yield manifest, data
    for file in files:
        data = file.read_bytes()
        if not development_plugins and digest(data) != hashes[file.name]:
            raise ValueError("Restore the tested plugin or use --development-plugins: " + file.name)
        yield "plugins/" + file.name, data


def vendor_row(name):
    if name.startswith("defaults/"):
        return name != "defaults/config.txt"
    return name.startswith(("python/", "app/python/", "app/dotnet/", "app/monitor/lib/", "tools/")) or name == "retired.json"


def read_donor(work, archive):
    if not archive.is_file():
        raise FileNotFoundError("Pass the matching public setup ZIP with --donor " + ARCHIVE)
    with zipfile.ZipFile(archive) as release:
        setup = work / "PlayerDonor.exe"
        with release.open("Setup.exe") as src, setup.open("wb") as dst:
            shutil.copyfileobj(src, dst)
    destination = work / "donor-payload.zip"
    extract_payload(setup, destination)
    with zipfile.ZipFile(destination) as base:
        if base.read("release.txt").decode("ascii").strip() not in ("0.3.330", "0.3.359", "0.3.374", "0.3.4", VERSION):
            raise ValueError("Supply the 0.3.4 or matching GothicVR public setup ZIP as the build dependency donor.")
        if len(set(base.namelist())) != len(base.namelist()):
            raise ValueError("Duplicate entries in donor payload")
        rows = {r["file"]: r for r in json.loads(base.read("files.json")) if vendor_row(r["file"])}
        metadata = json.dumps(rows, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        if digest(metadata) != VENDOR_MANIFEST_HASH:
            raise ValueError("The vendor dependency list or checksums differ from the verified release.")
        payload = {}
        for name, row in rows.items():
            data = base.read(name)
            if digest(data) != row["sha256"]:
                raise ValueError("Invalid donor file: " + name)
            payload[name] = data
    return rows, payload


def optional_asset_manifest(version):
    raw = (HERE / "optional-assets.json").read_bytes().replace(b"\r\n", b"\n")
    if digest(raw) != OPTIONAL_MANIFEST_HASH:
        raise ValueError("Optional asset fingerprints differ from the tested release.")
    if version in ("0.3.330", "0.3.359", "0.3.374"):
        return raw
    manifest = json.loads(raw)
    del manifest["groups"]["GothicVRLuteCache"]
    manifest["remake_lute_catalog"] = 1
    return json.dumps(manifest, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def build(work, donor=DONOR, development_plugins=False):
    if sys.version_info[:2] != (3, 12):
        raise RuntimeError("The player build requires CPython 3.12.")
    rows, payload = read_donor(work, donor)

    def put(name, data, group=None, target=None):
        payload[name] = data
        row = {"file": name, "sha256": digest(data)}
        if group:
            row.update(group=group, target=target)
        rows[name] = row

    def runtime(group, target, data):
        put("runtime/" + group + "/" + target, data, group, target)

    def pyc(source):
        dest = work / (source.stem + ".pyc")
        py_compile.compile(str(source), str(dest), dfile=source.name, doraise=True,
                           invalidation_mode=py_compile.PycInvalidationMode.CHECKED_HASH)
        return dest.read_bytes()

    lua = LuaRuntime(encoding=None)
    compile_lua = lua.eval(b"function(s,n) local b=string.dump(assert(load(s,n,'t')),true); assert(load(b,n,'b')); return b end")
    scripts = {file.name: file for file in (MOD / "scripts").glob("*.lua")}
    scripts.setdefault("gothic_cursor_recovery.lua", HERE / "cursor/gothic_cursor_recovery.lua")
    for file in sorted(scripts.values()):
        if file.name == "gothic_hero_bench.lua":
            continue
        player = compile_lua(public_lua(file.name, file.read_bytes()), file.name.encode())
        runtime("profile", "scripts/" + file.name, player)

    bridge = MOD / "native/GothicVRBridge"
    for file in [bridge / "GothicMod.json", *sorted((bridge / "Script").glob("*.as")),
                 *sorted((bridge / "ScriptPatches").glob("*.patch"))]:
        runtime("game", "G1R/Mods/GothicVRBridge/" + file.relative_to(bridge).as_posix(), file.read_bytes())

    for target, data in controller_profile_files(MOD, VERSION, development_plugins):
        runtime("profile", target, data)
    if VERSION not in ("0.3.330", "0.3.359"):
        put("app/docs/licenses/OpenXR.txt", (MOD/"native/OpenXRControllerActions/sdk/LICENSE").read_bytes(),
            "app", "docs/licenses/OpenXR.txt")
    put("optional-assets.json", optional_asset_manifest(VERSION))
    put("external_resources.pyc", pyc(HERE / "external_resources.py"))
    for name, data in (("player_text.pyc", pyc(HERE / "player_text.py")),
                       ("player_languages.tsv", (HERE / "player_languages.tsv").read_bytes())):
        put(name, data)
        put("app/" + name, data, "app", name)

    runtime("profile", "tools/menu-mouse/mouse_bridge.pyc", pyc(MOD / "mouse_bridge.py"))
    runtime("profile", "tools/menu-mouse/runtime.version", VERSION.encode("ascii"))
    repair = work / "GothicVRCursorRepair.exe"
    subprocess.run([str(CSC), "/nologo", "/target:winexe", "/platform:x64", "/optimize+",
                    "/reference:System.Management.dll", "/reference:System.Web.Extensions.dll",
                    "/out:" + str(repair), str(HERE / "cursor/CursorRepair.cs")], check=True)
    runtime("profile", "tools/menu-mouse/" + repair.name, repair.read_bytes())
    put("defaults/config.txt", (HERE / "defaults/config.txt").read_bytes(), "profile", "config.txt")
    rows["defaults/config.txt"].update(default=True, native_stereo_fix=True)
    put("app/docs/licenses/OpenVR.txt", (MOD / "native/FingerInput/LICENSE-OpenVR.txt").read_bytes(),
        "app", "docs/licenses/OpenVR.txt")
    for name in ("COPYING", "THIRD_PARTY.md"):
        put("app/docs/" + name, (HERE / "github" / name).read_bytes(), "app", "docs/" + name)
    for name, path in notices().items():
        if name.startswith("licenses/"):
            put("app/docs/" + name, path.read_bytes(), "app", "docs/" + name)
    put("setup_core.pyc", pyc(HERE / "setup_core.py"))
    win_game = pyc(HERE / "win_game.py")
    put("win_game.pyc", win_game)
    put("app/win_game.pyc", win_game, "app", "win_game.pyc")
    put("app/play.pyc", pyc(HERE / "play.py"), "app", "play.pyc")
    put("app/monitor/telemetry.pyc", pyc(HERE / "telemetry.py"), "app", "monitor/telemetry.pyc")
    launcher = work / "GothicVR.exe"
    version_info = work / "Version.cs"
    version_info.write_text('[assembly:System.Reflection.AssemblyVersion("' + VERSION + '.0")]\n', encoding="ascii")
    subprocess.run([str(CSC), "/nologo", "/target:winexe", "/platform:x64", "/optimize+", "/codepage:65001",
                    "/reference:System.Windows.Forms.dll", "/out:" + str(launcher),
                    "/resource:"+str(HERE/"player_languages.tsv")+",GothicVR.Languages",
                    "/main:Launcher","/reference:System.Drawing.dll",str(HERE/"PlayerLanguage.cs"),
                    "/reference:System.Net.Http.dll", "/reference:System.Runtime.Serialization.dll",
                    str(HERE/"RuntimeChoice.cs"),str(HERE / "Launcher.cs"), str(HERE/"LauncherUpdates.cs"),
                    str(version_info)], check=True)
    put("app/GothicVR.exe", launcher.read_bytes(), "app", "GothicVR.exe")
    chooser = work / "GothicVRRuntime.exe"
    subprocess.run([str(CSC), "/nologo", "/target:winexe", "/platform:x64", "/optimize+", "/codepage:65001",
                    "/reference:System.Windows.Forms.dll", "/reference:System.Drawing.dll", "/out:"+str(chooser),
                    str(HERE/"RuntimeChoice.cs"),str(version_info)],check=True)
    put("app/GothicVRRuntime.exe",chooser.read_bytes(),"app",chooser.name)
    put("release.txt", VERSION.encode("ascii"))
    for name in GUIDES:
        put("docs/"+name, (HERE / "release-guides" / name).read_bytes(), "app", "docs/"+name)
    assert set(rows)==set(payload)
    payload["files.json"] = json.dumps(list(rows.values()), ensure_ascii=False).encode()
    private = {path.resolve().as_posix().casefold().rstrip("/") + "/"
               for path in (ROOT, work, Path.home()) if len(path.resolve().parts) > 1}
    for name, body in payload.items():
        lower = name.lower()
        if lower.endswith((".ps1",".py",".cpp",".cs",".pdb",".bak",".lnk",".as.disabled")):
            raise ValueError("Development file: " + name)
        if lower.startswith(("runtime/game/g1r/content/", "app/uevr/")) or lower.endswith(
            (".gface", ".gpart", ".gjaw", ".gcollar", ".wav", ".bank", ".gva", ".ogg", ".mp3", ".pak", ".utoc", ".ucas", ".png", ".uasset", ".uexp")
        ):
            raise ValueError("External runtime or game media in public setup: " + name)
        for enc,offset in (("utf-8",0),("utf-16le",0),("utf-16le",1)):
            text = body[offset:].decode(enc,errors="ignore").lower().replace("\\","/")
            if any(s in text for s in private):
                raise ValueError("Private build string in " + name)
    package = work / "payload.zip"
    with zipfile.ZipFile(package,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for name in sorted(payload):
            z.writestr(name, payload[name])
    setup = work / "Setup.exe"
    subprocess.run([str(CSC), "/nologo", "/target:winexe", "/platform:x64", "/optimize+", "/codepage:65001",
                    "/reference:System.Windows.Forms.dll", "/reference:System.Drawing.dll",
                    "/reference:System.IO.Compression.dll", "/resource:" + str(package) + ",GothicVR.Payload",
                    "/resource:"+str(HERE/"player_languages.tsv")+",GothicVR.Languages", "/main:ReleaseSetup",
                    "/out:" + str(setup),str(HERE/"RuntimeChoice.cs"),str(HERE/"PlayerLanguage.cs"),
                    str(HERE / "ReleaseSetup.cs"), str(version_info)], check=True)
    archive = work / ARCHIVE
    with zipfile.ZipFile(archive,"w",zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        z.write(setup,setup.name)
        z.write(launcher,launcher.name)
        for name in GUIDES:
            z.writestr(name,payload["docs/"+name])
        for name, path in sorted({**asset_tools(), **notices()}.items()):
            z.write(path, name)
    with zipfile.ZipFile(archive) as z:
        assert set(z.namelist())==player_files() and z.testzip() is None
    OUT.mkdir(exist_ok=True)
    for name in GUIDES:
        (OUT / name).write_bytes(payload["docs/"+name])
    os.replace(archive, OUT/ARCHIVE)
    print(ARCHIVE, (OUT/ARCHIVE).stat().st_size, digest((OUT/ARCHIVE).read_bytes()))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--donor", type=Path, default=DONOR, help="GothicVR 0.3.4 or matching public Setup Win64 ZIP")
    parser.add_argument("--development-plugins", action="store_true", help="Package locally rebuilt finger/cursor DLLs; gameplay assets and donor runtimes remain pinned")
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as tmp:
        build(Path(tmp), args.donor.resolve(), args.development_plugins)
