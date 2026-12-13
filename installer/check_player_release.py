"""Exercise the shipping setup and embedded interpreter in a disposable install."""
from pathlib import Path
import argparse
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

from build_player_release import ARCHIVE, CSC, DONOR, GUIDES, HERE, MOD, OUT, VERSION, asset_tools, player_files, notices
from check_release_launcher import check_launcher
from lupa.lua54 import LuaRuntime
from public_menu import public_lua


def audit_payload(pkg, manifest):
    media = {".gface",".gpart",".gjaw",".gcollar",".wav",".png",".bank",".pak",".ucas",".utoc",".mp3",".ogg",".gva",".uasset",".uexp"}
    blocked = {v for group in manifest["groups"].values() for v in group.values()}
    blocked.update(manifest["uevr"].values())
    from external_resources import UEVR_HASH
    blocked.add(UEVR_HASH)
    nested = []
    def inspect(name, data):
        assert Path(name).suffix.lower() not in media, name
        assert hashlib.sha256(data).hexdigest() not in blocked, name
        assert not data.startswith((b"GVA1", b"OggS", b"fLaC", b"\x89PNG\r\n\x1a\n")), name
        assert not (data.startswith(b"RIFF") and data[8:12]==b"WAVE"), name
        stream = io.BytesIO(data)
        if zipfile.is_zipfile(stream):
            with zipfile.ZipFile(stream) as archive:
                # zipimport.pyc carries an empty ZIP footer in a Python byte constant.
                if archive.infolist():
                    nested.append(name)
                for entry in archive.infolist():
                    if not entry.is_dir():
                        inspect(name+"/"+entry.filename,archive.read(entry))
    for path in pkg.rglob("*"):
        if path.is_file():
            inspect(path.relative_to(pkg).as_posix(),path.read_bytes())
    assert nested==["python/python312.zip"], nested


def check(original, folder, donor=DONOR, uevr=None, assets=None, guides=None):
    guides = guides or (HERE/"release-guides")
    dist, pkg = folder / "downloads", folder / "setup-data"
    dist.mkdir()
    with zipfile.ZipFile(OUT/ARCHIVE) as release:
        assert set(release.namelist())==player_files() and release.testzip() is None
        for name,path in asset_tools().items():
            assert release.read(name)==path.read_bytes(), name
            if name=="AssetTools/PaletteWood.png":
                assert hashlib.sha256(path.read_bytes()).hexdigest()=="167349ed991b994af6e2c496dfa2bc105719ac1c60109799b9989b01a4082fb8"
            else:
                assert path.suffix in (".ps1",".cmd",".py",".json",".md") or path.name=="COPYING", name
        for name,path in notices().items():
            assert release.read(name)==path.read_bytes(), name
        assert release.read("COPYING").startswith(b"MIT License")
        assert release.read("AssetTools/COPYING")==release.read("COPYING")
        release.extractall(dist)
    # Execute the shipping Unpack method, without showing the GUI or loading a game.
    src = folder / "ExtractTest.cs"
    src.write_text("""
using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.Serialization;
using System.Windows.Forms;
class ExtractTest {
    [STAThread]
    static int Main(string[] args) {
        var asm=Assembly.LoadFrom(args[1]);
        var t=asm.GetType("ReleaseSetup",true);
        var obj=FormatterServices.GetUninitializedObject(t);
        var flags=BindingFlags.NonPublic | BindingFlags.Instance;
        if(args.Length==3) {
            if(asm.GetName().Version.ToString(3)!=args[2]) return 2;
            using(var form=(Form)Activator.CreateInstance(t)) {
                var picker = form.Controls.OfType<ComboBox>().Single();
                if(picker.Items.Count!=5 || form.Controls.OfType<CheckBox>().Any()) return 3;
                var installs = new[]{"Install","Установить","Installieren","Zainstaluj","Instalar"};
                var browses = new[]{"Browse…","Обзор…","Durchsuchen…","Przeglądaj…","Examinar…"};
                var plays = new[]{"Play in VR","Играть в VR","In VR spielen","Graj w VR","Jugar en RV"};
                for(int i=0;i<5;i++){
                    picker.SelectedIndex=i;
                    if(form.Controls.OfType<Button>().Count(b=>b.Text==browses[i])!=2) return 4;
                    if(form.AcceptButton!=form.Controls.OfType<Button>().Single(b=>b.Text==installs[i])) return 5;
                    foreach(Control c in form.Controls){
                        if(!form.ClientRectangle.Contains(c.Bounds)) return 6;
                        if(c is Label && TextRenderer.MeasureText(c.Text,c.Font,new Size(c.Width,0),
                                   TextFormatFlags.WordBreak).Height>c.Height) return 7;
                    }
                }
                t.GetField("installed",flags).SetValue(form,true);
                for(int i=0;i<5;i++){
                    picker.SelectedIndex=i;
                    if(((Button)form.AcceptButton).Text!=plays[i]) return 8;
                }
            }
        }
        t.GetField("scratch",flags).SetValue(obj,args[0]);
        try { t.GetMethod("Unpack",flags).Invoke(obj,null); return 0; }
        catch(TargetInvocationException e) { Console.Error.WriteLine(e.InnerException.Message); return 1; }
    }
}
""", encoding="utf-8")
    exe = dist / "ExtractTest.exe"
    subprocess.run([str(CSC),"/nologo","/codepage:65001","/reference:System.Windows.Forms.dll","/reference:System.Drawing.dll","/out:"+str(exe),str(src)],check=True)
    subprocess.run([str(exe),str(pkg),str(dist/"Setup.exe"),VERSION],check=True)
    assert not (pkg/"compact.json").exists()
    media = {".gface",".gpart",".gjaw",".gcollar",".wav",".png",".bank",".pak",".ucas",".utoc",".mp3",".ogg",".gva",".uasset",".uexp"}
    assert not any(p.suffix.lower() in media for p in pkg.rglob("*"))
    assert not (pkg/"app/UEVR").exists() and not (pkg/"runtime/game/G1R/Content").exists()
    assert not list(pkg.rglob("UEVRBackend.dll")) and not list(pkg.rglob("UEVRInjector.exe"))
    manifest = json.loads((pkg/"optional-assets.json").read_bytes())
    audit_payload(pkg,manifest)
    assert not list(pkg.glob("*.wav")) and not list(pkg.rglob("*chip*"))
    assert "Play 8-bit music".encode("utf-16le") not in (dist/"Setup.exe").read_bytes()
    assert (pkg/"release.txt").read_text() == VERSION
    env = dict(os.environ, LOCALAPPDATA=str(folder/"local"), APPDATA=str(folder/"roaming"), PYTHONUTF8="1",
               TEMP=str(folder/"temp"), TMP=str(folder/"temp"))
    Path(env["TEMP"]).mkdir()
    rollback_check = """from pathlib import Path
import json,sys,setup_core as s
root=Path(sys.argv[1])
original,new,payload=(root/n for n in ('existing.bin','added.bin','payload.bin'))
original.write_bytes(b'old')
payload.write_bytes(b'new')
change=s.Changes(root/'backups')
change.change(original,payload)
change.change(new,payload)
assert [json.loads(v) for v in (change.folder/'changes.pending.jsonl').read_text('utf-8').splitlines()]==change.rows
change.rollback()
assert original.read_bytes()==b'old' and not new.exists()
"""
    subprocess.run([str(pkg/"python/python.exe"),"-B","-c",rollback_check,env["TEMP"]],env=env,cwd=pkg,check=True)
    game=folder/"Игры и VR"/"Gothic 1 Remake"
    fake=game/"G1R/Binaries/Win64/G1R-Win64-Shipping.exe"
    fake.parent.mkdir(parents=True)
    fake.write_bytes(b"fixture only")
    for rel in ("G1R/Version/version.txt","G1R/Content/FMOD/Desktop/Music.bank"):
        target=game/rel
        target.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(original/rel,target)
    roots={k:folder/k for k in ("game","profile","app","saved","backups","programs","desktop")}
    roots["game"]=game
    roots["profile"]=Path(env["APPDATA"])/"UnrealVRMod/G1R-Win64-Shipping"
    roots["app"]=Path(env["LOCALAPPDATA"])/"GothicVR"/VERSION
    for root in roots.values():
        root.mkdir(parents=True, exist_ok=True)
    program="""from pathlib import Path
import json,sys,setup_core as s
r={k:Path(v) for k,v in json.loads(sys.argv[1]).items()}
options = {"downloads":Path(sys.argv[3]), "resources":Path(sys.argv[4]) if sys.argv[4] else None} if (s.PACKAGE/"optional-assets.json").exists() else {}
changed=s.install(r,desktop=True,**options)
assert bool(changed.rows)==(sys.argv[2]=='first')
"""
    def install(phase, package=pkg, paths=roots, source=None, expect=True, language="en"):
        args=json.dumps({k:str(v) for k,v in paths.items()},ensure_ascii=False)
        p=subprocess.run([str(package/"python/python.exe"),"-B","-c",program,args,phase,str(dist),str(source or "")],
                         env=dict(env,GOTHICVR_UI_LANGUAGE=language),cwd=package,check=expect is True,capture_output=expect is not True)
        if expect is not True: assert p.returncode and expect in p.stderr.decode("utf-8","replace"), p.stderr
    (dist/"uevr.zip").write_bytes(b"unexpected archive")
    for language, explanation in (("en","not the verified UEVR"),("ru","Для установки нужен проверенный архив"),
                                  ("de","entspricht nicht"),("pl","nie odpowiada"),("es","no coincide")):
        install("first",expect=explanation,language=language)
    assert not (roots["app"]/"installation.json").exists() and not (roots["saved"]/"Mods.ini").exists()
    (dist/"uevr.zip").unlink()
    if uevr: shutil.copyfile(uevr,dist/"uevr.zip")
    install("first")
    rows=json.loads((pkg/"files.json").read_bytes())
    for row in rows:
        if "group" in row:
            assert hashlib.sha256((roots[row["group"]]/row["target"]).read_bytes()).hexdigest()==row["sha256"]
    assert json.loads((game/"G1R/Mods/GothicVRBridge/GothicMod.json").read_bytes())["modVersion"]==VERSION
    assert (roots["saved"]/"Mods.ini").read_text().splitlines()==["[Mods]","GothicVRBridge=1"]
    assert {p.name for p in (game/"G1R/Mods").iterdir()}=={"GothicVRBridge"}
    from setup_core import REMAKE_LUTE_SHA256, STEMS
    remake_lutes = VERSION not in ("0.3.330", "0.3.359", "0.3.374")
    assert (manifest.get("remake_lute_catalog") == 1) == remake_lutes
    assert ("GothicVRLuteCache" not in manifest["groups"]) == remake_lutes
    stems = REMAKE_LUTE_SHA256 if remake_lutes else STEMS
    cache = game/"G1R/Content/GothicVRLuteCache"
    assert {p.stem for p in cache.glob("*.wav")} == set(stems)
    marker = json.loads((roots["profile"]/"data/gothic_vr_lute_cache.json").read_bytes())
    assert [row["name"] for row in marker["tracks"]] == list(stems)
    for track in marker["tracks"]:
        fingerprint = hashlib.sha256((cache/(track["name"]+".wav")).read_bytes()).hexdigest()
        assert fingerprint == track["sha256"].lower()
        if remake_lutes:
            assert fingerprint == REMAKE_LUTE_SHA256[track["name"]]
    parts = game/"G1R/Content/GothicVRPreparedParts"
    assert not parts.exists() and not (game/"G1R/Content/GothicVRHandAudio").exists()
    assert json.loads((roots["profile"]/"data/gothic_vr_understood.json").read_bytes())["clips"] == []
    extras = roots["profile"]/"data/gothic_vr_lute_repertoire.json"
    if remake_lutes:
        assert not extras.exists()
    else:
        assert json.loads(extras.read_bytes())["tracks"] == {}
    for f in (MOD/"native/GothicVRBridge/Script").glob("*.as"):
        assert (game/"G1R/Mods/GothicVRBridge/Script"/f.name).read_bytes()==f.read_bytes()
    scripts=list((roots["profile"]/"scripts").glob("*.lua"))
    expected_scripts = {p.name for p in (MOD/"scripts").glob("*.lua")} - {"gothic_hero_bench.lua"}
    assert {f.name for f in scripts}==expected_scripts|{"gothic_cursor_recovery.lua"}
    lua = LuaRuntime(encoding=None)
    bytecode = lua.eval(b"function(s,n) return string.dump(assert(load(s,n,'t')),true) end")
    for installed in scripts:
        source = MOD/"scripts"/installed.name
        if not source.exists() and installed.name=="gothic_cursor_recovery.lua": source=HERE/"cursor"/installed.name
        assert installed.read_bytes() == bytecode(public_lua(source.name,source.read_bytes()), source.name.encode()), installed.name
    assert (roots["profile"]/"tools/menu-mouse/runtime.version").read_text()==VERSION
    assert not list((game/"G1R/Content/Paks/~mods").glob("zzz_GothicVRWind_P.*"))
    assert not (game/"G1R/Content/wind").exists()
    assert (roots["app"]/"UEVR/UEVRBackend.dll").is_file()
    for name in manifest["uevr"]:
        if name.endswith(".pdb"): continue
        assert hashlib.sha256((roots["app"]/"UEVR"/name).read_bytes()).hexdigest()==manifest["uevr"][name]
    assert (roots["profile"]/"plugins/GothicVRFingerInput.dll").read_bytes() == (MOD/"plugins/GothicVRFingerInput.dll").read_bytes()
    for path in ("plugins/GothicVRControllerActions.dll","openxr_layers/GothicVRControllerActions.json"):
        assert (roots["profile"]/path).read_bytes() == (MOD/path).read_bytes()
    assert (roots["app"]/"docs/licenses/OpenVR.txt").read_bytes() == (MOD/"native/FingerInput/LICENSE-OpenVR.txt").read_bytes()
    for name in ("COPYING", "THIRD_PARTY.md"):
        assert (roots["app"]/"docs"/name).read_bytes() == (HERE/"github"/name).read_bytes()
    for name, path in notices().items():
        assert (roots["app"]/"docs"/name).read_bytes() == path.read_bytes(), name
    stereo = (roots["profile"]/"config.txt").read_text().splitlines()
    assert all(s in stereo for s in ("VR_NativeStereoFix=true", "VR_NativeStereoFixSamePass=true", "VR_RenderingMethod=0"))
    dotnet = roots["app"]/"dotnet"
    runtimes=subprocess.check_output([str(dotnet/"dotnet.exe"),"--list-runtimes"],
                    env=dict(env,DOTNET_MULTILEVEL_LOOKUP="0",DOTNET_ROOT=str(dotnet))).decode("utf-8","replace")
    assert "Microsoft.WindowsDesktop.App 6.0.36" in runtimes and "Microsoft.NETCore.App 6.0.36" in runtimes
    for k in ("desktop","programs"):
        assert (roots[k]/("GothicVR "+VERSION+".lnk")).is_file()
    if (roots["app"]/"GothicVRRuntime.exe").is_file():
        assert (roots["programs"]/("GothicVR "+VERSION+" - VR runtime.lnk")).is_file()
    for name in GUIDES:
        assert (roots["app"]/"docs"/name).read_bytes()==(OUT/name).read_bytes()==(guides/name).read_bytes()==(dist/name).read_bytes()
        assert VERSION in (dist/name).read_text("utf-8").splitlines()[0]
        for link in re.findall(r'\]\(([^)]+)\)', (dist/name).read_text("utf-8")):
            if link.startswith(("https://","#")): continue
            assert (dist/link).is_file() and (roots["app"]/"docs"/link).is_file(), (name, link)
    launcher=dist/"GothicVR.exe"
    assert launcher.read_bytes()==(roots["app"]/"GothicVR.exe").read_bytes()
    # Exercise the actual outer EXE's routing without starting Steam or a headset.
    src.write_text("""
using System;
using System.Diagnostics;
using System.Reflection;
class LauncherCheck {
    static int Main(string[] a) {
        var assembly=Assembly.LoadFrom(a[0]);
        var resolve=assembly.GetType("Launcher").GetMethod("Resolve",BindingFlags.Static|BindingFlags.NonPublic);
        var target=(ProcessStartInfo)resolve.Invoke(null,new object[]{a[1],a[2]});
        return (target.FileName==a[3] && target.WorkingDirectory==a[4]) ? 0 : 1;
    }
}
""", encoding="utf-8")
    check_exe=dist/"LauncherCheck.exe"
    subprocess.run([str(CSC),"/nologo","/out:"+str(check_exe),str(src)],check=True)
    local=Path(env["LOCALAPPDATA"])
    for here,local_path,target,cwd in (
            (dist,folder/"empty",dist/"Setup.exe",dist),
            (dist,local,roots["app"]/"python/pythonw.exe",roots["app"]),
            (roots["app"],folder/"empty",roots["app"]/"python/pythonw.exe",roots["app"])):
        subprocess.run([str(check_exe),str(launcher),str(here),str(local_path),str(target),str(cwd)],check=True)
    check_launcher(roots)
    config=roots["profile"]/"data/gothic_vr_player_settings.json"
    config.write_text('{"version":1,"height":37}',encoding="utf-8")
    install("repeat")
    assert json.loads(config.read_text())["height"]==37
    wrong = folder/"wrong assets"/"wind"
    wrong.mkdir(parents=True)
    (wrong/"zzz_GothicVRWind_P.pak").write_bytes(b"damaged")
    install("first",source=wrong.parent,expect="Optional asset failed SHA-256")
    assert not (game/"G1R/Content/Paks/~mods").exists()
    if assets:
        install("first",source=assets)
        content = assets/"G1R/Content" if (assets/"G1R/Content").is_dir() else assets
        for group, files in manifest["groups"].items():
            path = content/group
            if group=="Paks/~mods" and not path.is_dir(): path=content/"wind"
            if group=="GothicVREasels" and not path.is_dir(): path=content/"Paks/~mods"
            destination = "Paks/~mods" if group=="GothicVREasels" else group
            for name, digest in files.items():
                if (path/name).is_file():
                    assert hashlib.sha256((game/"G1R/Content"/destination/name).read_bytes()).hexdigest()==digest
        install("repeat")
    # Upgrade an actual previous public install and protect the player's preferences.
    old_dist=folder/"old-dist"
    previous=folder/"previous-setup"
    with zipfile.ZipFile(donor) as z:
        z.extract("Setup.exe",old_dist)
    from release_payload import extract_payload
    decoded = folder/"release-to-verify.zip"
    extract_payload(old_dist/"Setup.exe", decoded)
    from build_player_release import VENDOR_MANIFEST_HASH, digest, vendor_row
    with zipfile.ZipFile(decoded) as original_setup:
        trusted = {r["file"]:r for r in json.loads(original_setup.read("files.json")) if vendor_row(r["file"])}
        assert digest(json.dumps(trusted,sort_keys=True,ensure_ascii=False,separators=(",",":")).encode()) == VENDOR_MANIFEST_HASH
        old_version = original_setup.read("release.txt").decode("ascii")
        assert old_version in ("0.3.330", "0.3.359", "0.3.374", VERSION)
    if old_version == VERSION:
        previous=pkg
    else:
        old_hash={"0.3.374":"4141d3ddc8f94923ff62b85b1e0e36016d04d540f7cf7d5c50e0c0be8d461119",
                  "0.3.330":"570f70d86e00df0d35cf36e1bcdf3e941e15d270cc3fa8576706cb41ae7ead4a",
                  "0.3.359":"96c5234b2f40a3e2ed5b0ef4a7ecaa6eb430553bfa352c658562adb512c9bb01"}
        with donor.open("rb") as stream:
            assert hashlib.file_digest(stream,"sha256").hexdigest()==old_hash[old_version], "Unverified previous setup"
        subprocess.run([str(exe),str(previous),str(old_dist/"Setup.exe")],check=True)
    upgraded={k:folder/"upgrade"/k for k in roots}
    for path in upgraded.values():
        path.mkdir(parents=True,exist_ok=True)
    for rel in ("G1R/Binaries/Win64/G1R-Win64-Shipping.exe","G1R/Version/version.txt","G1R/Content/FMOD/Desktop/Music.bank"):
        target=upgraded["game"]/rel
        target.parent.mkdir(exist_ok=True,parents=True)
        shutil.copyfile(game/rel,target)
    apps=upgraded["app"]
    upgraded["app"]=apps/old_version
    install("first",previous,upgraded)
    profile=upgraded["profile"]
    assert not (profile/"scripts/gothic_hero_bench.lua").exists()
    calibration=profile/"data/gothic_vr_player_settings.json"
    calibration.write_bytes(b'{"version":1,"height":37,"body_turn_limit":72}')
    scale=profile/"data/gothic_vr_manual_scale.json"
    scale.write_bytes(b'{"enabled":true,"scale":50}')
    custom=profile/"bindings_oculus_touch.json"
    binding=json.loads(custom.read_bytes())
    binding["description"]="User binding"
    custom.write_text(json.dumps(binding,ensure_ascii=False),encoding="utf-8")
    camera=profile/"cameras.txt"
    camera.write_bytes(camera.read_bytes()+b"\r\n")
    mods=upgraded["saved"]/"Mods.ini"
    mods.write_bytes(mods.read_bytes()+b"ExistingPlayerMod=1\r\n")
    save=upgraded["saved"]/"SaveGames/PlayerSlot.sav"
    save.parent.mkdir(parents=True,exist_ok=True)
    save.write_bytes(b"existing player save")
    runtime_choice=profile/"data/gothic_vr_runtime.txt"
    runtime_choice.write_text("openxr",encoding="ascii")
    protected={f:f.read_bytes() for f in (calibration,scale,custom,camera,mods,save,runtime_choice)}
    cfg=profile/"config.txt"
    before=cfg.read_bytes()+b"\r\n; local preference\r\n"
    cfg.write_bytes(before)
    upgraded["app"]=apps/VERSION
    install("first" if old_version != VERSION else "repeat",pkg,upgraded)
    assert cfg.read_bytes()==before.replace(b"VR_NativeStereoFix=false",b"VR_NativeStereoFix=true")
    assert not (profile/"scripts/gothic_hero_bench.lua").exists()
    assert all(f.read_bytes()==body for f,body in protected.items())
    assert (upgraded["app"]/"docs/COPYING").read_bytes()==notices()["COPYING"].read_bytes()
    assert (upgraded["app"]/"GothicVR.exe").read_bytes()==launcher.read_bytes()
    assert (profile/"plugins/GothicVRFingerInput.dll").read_bytes()==(MOD/"plugins/GothicVRFingerInput.dll").read_bytes()
    install("repeat",pkg,upgraded)
    print(f"PASS: thin shipping EXE, official UEVR integrity, clean install with {len(stems)} tracks from the game, customized {old_version} upgrade and repeat installs, {len(scripts)} compiled Lua modules, corrupt asset rejection, optional local import tested={bool(assets)}, silent Setup, both runtimes, XInput readiness, five languages and preserved calibration, bindings and scale.")


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path)
    parser.add_argument("--donor", type=Path, default=DONOR)
    parser.add_argument("--uevr",type=Path,help="Official nightly 01143 ZIP for offline QA")
    parser.add_argument("--assets",type=Path,help="Optional prepared assets to exercise verified import")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=OUT) as tmp:
        check(args.game.resolve(), Path(tmp), args.donor.resolve(), args.uevr, args.assets)
