import argparse
import ctypes
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import uuid
import wave
import winreg
import zipfile
from pathlib import Path

from win_game import processes
from player_text import text

PACKAGE = Path(__file__).resolve().parent
RELEASE = (PACKAGE / "release.txt").read_text("ascii").strip() if (PACKAGE / "release.txt").is_file() else "0.3.291"
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", RELEASE):
    raise ValueError("Invalid installer version.")
GAME_EXE = Path("G1R/Binaries/Win64/G1R-Win64-Shipping.exe")
BANK = Path("G1R/Content/FMOD/Desktop/Music.bank")
UEVR_HASH = "4cd6932d1d01168178aef70499d40b101ea6f19868cf76099d8e0087ef8dc6d8"
UEVR_FILES = ("revision.txt", "openvr_api.dll", "openxr_loader.dll", "UEVRBackend.dll",
              "UEVRPluginNullifier.dll", "UEVRInjector.exe", "UEVRInjector.dll.config", "LuaVR.dll")
STEMS = ("oldCampGomez_day_LUTE", "newCampTavern_LUTE", "oldCampRing_day_LUTE", "oldCampRing_night_LUTE")
# SHA-256 of the playable PCM exports from Build106's Music.bank. The tavern
# entry identifies the established edit with the silent ends removed.
REMAKE_LUTE_SHA256 = {
    "oldCampGomez_day_LUTE": "dc5331050e45983f79c2e9b1241d1e134000d1059d9cffe850cd0932368a9cda",
    "newCampTavern_LUTE": "4f2dd866c86d4f2237b7838f4f2efad08ae93566a93294dcd5869817d9b3064e",
    "oldCampRing_day_LUTE": "387a73911adf6dcfc9b4e06b528704e32d50de373c6810c284c1d81b3717f262",
    "oldCampRing_night_LUTE": "a64a6cac828be30a3877346268576bf5de59a2e3dccda8fc9a8ac2d2d98b3d21",
    "newCampRiceLord_day_LUTE": "0a4d41726a5001e87dd584554f27861884eb727ce6b7c60098d4c857d916bfc0",
}
CREATE_HIDDEN = subprocess.CREATE_NO_WINDOW


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def detect():
    roots = []
    for hive, key, value in [(winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
                             (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath")]:
        try:
            with winreg.OpenKey(hive, key) as handle:
                roots.append(Path(winreg.QueryValueEx(handle, value)[0]))
        except OSError:
            continue
    for root in list(roots):
        libraries = root / "steamapps/libraryfolders.vdf"
        if libraries.is_file():
            values = re.findall(r'"path"\s+"([^"]+)"', libraries.read_text("utf-8-sig", errors="replace"))
            roots.extend(Path(v.replace("\\\\", "\\")) for v in values)
    for root in roots:
        manifest = root / "steamapps/appmanifest_1297900.acf"
        name = "Gothic 1 Remake"
        if manifest.is_file():
            match = re.search(r'"installdir"\s+"([^"]+)"', manifest.read_text("utf-8-sig", errors="replace"))
            if match:
                name = match[1]
        game = root / "steamapps/common" / name
        if (game / GAME_EXE).is_file():
            return game


def known_folder(csidl):
    buf = ctypes.create_unicode_buffer(32768)
    result = ctypes.windll.shell32.SHGetFolderPathW(None, csidl, None, 0, buf)
    if result:
        raise OSError(text("windows_folder", hex(csidl)))
    return Path(buf.value)


def default_roots(game):
    local = known_folder(0x1C)
    return dict(game=game, profile=known_folder(0x1A) / "UnrealVRMod/G1R-Win64-Shipping",
                app=local / "GothicVR" / RELEASE, saved=local / "G1R/Saved",
                backups=local / "GothicVR/Backups", programs=known_folder(2), desktop=known_folder(0x10))


def extract_stem(bank, name, folder, tool=None):
    folder.mkdir(parents=True, exist_ok=True)
    if tool is None:
        tool = PACKAGE / "tools/gore.exe"
    result = subprocess.run([str(tool), "audio", "extract", "--bank", str(bank), "--sample", name,
                             "--out", str(folder)], capture_output=True, creationflags=CREATE_HIDDEN)
    if result.returncode:
        raise RuntimeError(text("bank",result.stderr.decode("utf-8", "replace")[-500:]))
    files = [p for p in folder.glob("*.wav") if re.fullmatch(r"(?:[0-9]+_)?" + name, p.stem)]
    if len(files) != 1:
        raise ValueError(text("track",name))
    with wave.open(str(files[0]), "rb") as src:
        if src.getnframes() < 48000 or src.getsampwidth() != 2:
            raise ValueError(text("wav",name))
    return files[0]


def lute_cache_plan(game, profile, stage, tool, remake_only=False):
    bank = game / BANK
    cache = game / "G1R/Content/GothicVRLuteCache"
    marker = profile / "data/gothic_vr_lute_cache.json"
    bank_hash = sha(bank).upper()
    try:
        previous = json.loads(marker.read_text("utf-8-sig"))
    except (OSError, ValueError):
        previous = None

    if remake_only:
        expected = REMAKE_LUTE_SHA256
    else:
        expected = dict.fromkeys(STEMS)
        if (isinstance(previous, dict) and previous.get("schema") == 2
                and previous.get("bank_sha256") == bank_hash and isinstance(previous.get("tracks"), list)):
            for row in previous["tracks"]:
                if (isinstance(row, dict) and isinstance(row.get("name"), str)
                        and row["name"] in expected and isinstance(row.get("sha256"), str)):
                    expected[row["name"]] = row["sha256"].lower()

    plan, tracks = [], []
    for name, fingerprint in expected.items():
        target = cache / (name + ".wav")
        if fingerprint and target.is_file() and sha(target) == fingerprint:
            digest = fingerprint
        else:
            src = extract_stem(bank, name, stage / "music", tool)
            digest = sha(src)
            if name == "newCampTavern_LUTE" and digest == "47121fc5b75756299c1d4ff3e3047acf9e5b27b7a5f8b4aef94a79d51be362e5":
                pcm = src.read_bytes()
                data = bytearray(pcm[:44]) + pcm[44+70080*4:44+5040000*4]
                data[4:8] = (len(data)-8).to_bytes(4, "little")
                data[40:44] = (len(data)-44).to_bytes(4, "little")
                src.write_bytes(data)
                digest = sha(src)
            if remake_only and digest != fingerprint:
                raise ValueError(text("damaged", target.name))
            plan.append((target, src))
        tracks.append(dict(name=name, sha256=digest.upper()))

    record = dict(schema=2, bank_sha256=bank_hash, tracks=tracks)
    if record != previous:
        src = stage / "lute.json"
        src.write_text(json.dumps(record), encoding="utf-8")
        plan.append((marker, src))
    return plan


def preview(game, output):
    from xardas_theme import render_preview
    if (PACKAGE / "compact.json").exists():
        from compact_dependencies import GORE_EXE_HASH, gore_path, matches
        tool = gore_path()
        if not matches(tool, GORE_EXE_HASH):
            raise RuntimeError("Setup music will start when its audio tool is ready.")
        render_preview(game, output, lambda bank, name, folder: extract_stem(bank, name, folder, tool))
    else:
        render_preview(game, output, extract_stem)


def enable_bridge(data):
    if data.startswith(b"\xff\xfe"):
        encoding = "utf-16"
    elif data.startswith(b"\xef\xbb\xbf"):
        encoding = "utf-8-sig"
    else:
        encoding = "latin1"  # Preserve even legacy ANSI comments byte-for-byte.
    text = data.decode(encoding)
    newline = "\r\n" if "\r\n" in text or not text else "\n"
    lines = text.splitlines(keepends=True)
    section = next((i for i,l in enumerate(lines) if l.strip().lower() == "[mods]"), None)
    if section is not None:
        found = False
        pattern = r"(?i)^([ \t]*GothicVRBridge[ \t]*=[ \t]*)[^;#\r\n ]*"
        for i in range(section + 1, len(lines)):
            if lines[i].lstrip().startswith("["):
                break
            if re.match(pattern, lines[i]):
                lines[i] = re.sub(pattern, r"\g<1>1", lines[i])
                found = True
        if not found:
            if not lines[section].endswith(("\r","\n")):
                lines[section] += newline
            lines.insert(section + 1, "GothicVRBridge=1" + newline)
        text = "".join(lines)
    else:
        text += (newline if text and not text.endswith("\n") else "") + "[Mods]" + newline + "GothicVRBridge=1" + newline
    return text.encode(encoding)


def configure_stereo(data):
    # UEVR's config is a flat key/value file. Preserve the encoding, comments,
    # ordering and every setting outside the three used for native stereo.
    bom, encoding = b"", "latin1"
    for prefix, codec in ((b"\xef\xbb\xbf", "utf-8"), (b"\xff\xfe", "utf-16-le"), (b"\xfe\xff", "utf-16-be")):
        if data.startswith(prefix):
            bom, encoding = prefix, codec
            break
    text = data[len(bom):].decode(encoding)
    newline = re.search(r"\r\n|\r|\n", text)
    newline = newline.group() if newline else "\r\n"
    lines = text.splitlines(keepends=True)
    settings = {"VR_RenderingMethod": "0", "VR_NativeStereoFix": "true", "VR_NativeStereoFixSamePass": "true"}
    seen = set()
    for i, line in enumerate(lines):
        match = re.match(r"^([ \t]*)(\w+)([ \t]*=[ \t]*)([^ \t\r\n;#]*)", line)
        if match and match[2] in settings:
            key = match[2]
            lines[i] = line[:match.start(4)] + settings[key] + line[match.end(4):]
            seen.add(key)
    missing = [key + "=" + value for key, value in settings.items() if key not in seen]
    if missing:
        if lines and not lines[-1].endswith(("\r", "\n")):
            lines.append(newline)
        lines.append(newline.join(missing) + newline)
    return bom + "".join(lines).encode(encoding)


def prepare_shortcut(stage, launcher, destination):
    # WScript resolves the desktop and Start menu links with the receiving user's paths.
    prepared = stage / ("shortcut-" + uuid.uuid4().hex + ".lnk")
    script = """
    $ErrorActionPreference='Stop'
    $shell = New-Object -ComObject WScript.Shell
    if (Test-Path -LiteralPath $env:GVR_LINK) {
        $old = $shell.CreateShortcut($env:GVR_LINK)
        if ($old.TargetPath -eq $env:GVR_PROGRAM -and !$old.Arguments -and
            $old.WorkingDirectory -eq (Split-Path -Parent $env:GVR_PROGRAM)) { exit 0 }
    }
    $link = $shell.CreateShortcut($env:GVR_NEWLINK)
    $link.TargetPath = $env:GVR_PROGRAM
    $link.WorkingDirectory = Split-Path -Parent $env:GVR_PROGRAM
    $link.Description = 'Gothic Remake VR ' + $env:GVR_RELEASE
    $link.Save()
    """
    env = dict(os.environ, GVR_PROGRAM=str(launcher), GVR_LINK=str(destination), GVR_NEWLINK=str(prepared),
               GVR_RELEASE=RELEASE)
    ps = Path(os.environ["WINDIR"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    subprocess.run([str(ps), "-NoProfile", "-NonInteractive", "-Command", script],
                   env=env, creationflags=CREATE_HIDDEN, check=True)
    return prepared if prepared.is_file() else None


class Changes:
    def __init__(self, backups):
        self.folder = backups / (time.strftime("%Y%m%d-%H%M%S-") + uuid.uuid4().hex[:8])
        self.rows = []

    def change(self, target, source=None):
        if source is not None and target.is_file() and sha(source) == sha(target):
            return
        self.folder.mkdir(parents=True, exist_ok=True)
        target.parent.mkdir(parents=True, exist_ok=True)
        old = self.folder / str(len(self.rows)) if target.exists() else None
        if old:
            shutil.copy2(target, old)
            if sha(old) != sha(target):
                raise OSError(text("backup",target))
        row = dict(path=str(target), old=old.name if old else None, new=sha(source) if source else None)
        self.rows.append(row)
        # Record the operation before publishing its file. Rewriting the whole
        # journal for each of the prepared meshes makes installation quadratic.
        with (self.folder / "changes.pending.jsonl").open("a", encoding="utf-8") as log:
            log.write(json.dumps(row, ensure_ascii=False) + "\n")
        if source is None:
            target.unlink()
        else:
            fd, part = tempfile.mkstemp(dir=target.parent, prefix=".gothicvr-", suffix=".tmp")
            os.close(fd)
            try:
                shutil.copyfile(source, part)
                if sha(Path(part)) != row["new"]:
                    raise OSError(text("checksum",target))
                os.replace(part, target)
            finally:
                Path(part).unlink(missing_ok=True)

    def journal(self):
        if not self.rows:
            return
        journal = self.folder / "changes.json"
        part = journal.with_suffix(".tmp")
        part.write_text(json.dumps(self.rows, ensure_ascii=False, indent=2), encoding="utf-8")
        part.replace(journal)
        (self.folder / "changes.pending.jsonl").unlink(missing_ok=True)

    def rollback(self):
        for row in reversed(self.rows):
            target = Path(row["path"])
            if row["old"]:
                shutil.copy2(self.folder / row["old"], target)
            elif target.is_file() and sha(target) == row["new"]:
                target.unlink()


def install(roots, desktop=False, resources=None, downloads=None):
    game = roots["game"]
    if not (game / GAME_EXE).is_file() or not (game / BANK).is_file():
        raise ValueError(text("wrong_game"))

    def require_closed():
        if any(path is None or path.resolve() == (game / GAME_EXE).resolve() for _, path in processes(GAME_EXE.name)):
            raise RuntimeError(text("close"))

    version = game / "G1R/Version/version.txt"
    if not version.is_file() or version.read_text("utf-16").strip() != "Build106_CL176207":
        raise ValueError(text("build"))
    require_closed()
    print(text("verify"), flush=True)
    entries = json.loads((PACKAGE / "files.json").read_text("utf-8"))
    changes = Changes(roots["backups"])
    with tempfile.TemporaryDirectory(prefix="GothicVR-setup-") as folder:
        stage = Path(folder)
        sources = {row["file"]: PACKAGE / row["file"] for row in entries}
        if (PACKAGE / "compact.json").is_file():
            from compact_dependencies import prepare
            sources.update(prepare(PACKAGE, stage, entries, game))
        for row in entries:
            if sha(sources[row["file"]]) != row["sha256"]:
                raise ValueError(text("damaged",row["file"]))
        archive = sources.get("tools/uevr.zip")
        if archive is not None and sha(archive) != UEVR_HASH:
            raise ValueError("The UEVR 01143 archive is damaged.")
        bootstrap = PACKAGE / "optional-assets.json"
        if archive is None and not bootstrap.is_file():
            bundled = {r.get("target") for r in entries if r.get("group")=="app"}
            if not all("UEVR/"+name in bundled for name in UEVR_FILES):
                raise ValueError("The bundled UEVR runtime is incomplete.")
        plan = []
        summary = ""
        remake_lutes = False
        if bootstrap.is_file():
            from external_resources import optional_plan, uevr_plan
            manifest = json.loads(bootstrap.read_bytes())
            remake_lutes = manifest.get("remake_lute_catalog") == 1
            plan.extend(uevr_plan(roots["app"], stage, downloads, manifest["uevr"]))
            additions, summary = optional_plan(game, roots["profile"], resources, stage, manifest)
            plan.extend(additions)
        for row in entries:
            if "group" in row:
                target = roots[row["group"]] / row["target"]
                source = sources[row["file"]]
                if row.get("native_stereo_fix") and row["group"] == "profile" and row["target"] == "config.txt":
                    original = target if target.exists() else source
                    source = stage / "uevr-config.txt"
                    source.write_bytes(configure_stereo(original.read_bytes()))
                elif row.get("default") and target.exists():
                    continue
                plan.append((target, source))
        for legacy in json.loads((PACKAGE / "retired.json").read_text("utf-8")):
            group = legacy.get("group", "game")
            if group not in ("game", "profile"):
                raise ValueError(text("legacy_target",group))
            active = roots[group] / legacy["target"]
            if active.is_file():
                if sha(active) not in legacy["hashes"]:
                    if group == "profile" and legacy.get("preserve_modified") is True:
                        continue
                    raise ValueError(text("legacy",active))
                plan.append((active, None))
        if archive is not None:
            print("Extracting UEVR…", flush=True)
            with zipfile.ZipFile(archive) as z:
                for name in UEVR_FILES:
                    src = stage / name
                    with z.open(name) as inp, src.open("wb") as out:
                        shutil.copyfileobj(inp, out)
                    plan.append((roots["app"] / "UEVR" / name, src))
        print(text("remake_lutes" if remake_lutes else "lutes"), flush=True)
        plan.extend(lute_cache_plan(game, roots["profile"], stage, sources.get("tools/gore.exe"), remake_lutes))
        font = roots["profile"] / "fonts/gothicvr-arial.ttf"
        if not font.exists():
            fonts = Path(os.environ["WINDIR"]) / "Fonts"
            local_font = next((f for f in [fonts / "arial.ttf", fonts / "segoeui.ttf"] if f.is_file()), None)
            if local_font:
                plan.append((font, local_font))
        ini = roots["saved"] / "Mods.ini"
        new_ini = stage / "Mods.ini"
        new_ini.write_bytes(enable_bridge(ini.read_bytes() if ini.exists() else b""))
        plan.append((ini, new_ini))
        cfg = stage / "installation.json"
        cfg.write_text(json.dumps(dict(game=str(game), language=os.environ.get("GOTHICVR_UI_LANGUAGE", "en")), ensure_ascii=False), encoding="utf-8")
        plan.append((roots["app"] / "installation.json", cfg))
        print(text("installing"), flush=True)
        require_closed()
        try:
            for dst, src in plan:
                changes.change(dst, src)
            for folder_key in (["programs", "desktop"] if desktop else ["programs"]):
                dst = roots[folder_key] / ("GothicVR " + RELEASE + ".lnk")
                prepared = prepare_shortcut(stage, roots["app"] / "GothicVR.exe", dst)
                if prepared:
                    changes.change(dst, prepared)
            chooser = roots["app"] / "GothicVRRuntime.exe"
            if chooser.is_file():
                dst = roots["programs"] / ("GothicVR " + RELEASE + " - VR runtime.lnk")
                prepared = prepare_shortcut(stage, chooser, dst)
                if prepared:
                    changes.change(dst, prepared)
            changes.journal()
        except BaseException:
            changes.rollback()
            raise
    if changes.rows:
        print(text("changed",len(changes.rows),changes.folder), flush=True)
    else:
        print(text("match"), flush=True)
    if summary:
        print(summary, flush=True)
    return changes


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("detect", "preview", "install"))
    parser.add_argument("game", nargs="?", type=Path)
    parser.add_argument("out", nargs="?", type=Path)
    parser.add_argument("--desktop", action="store_true")
    parser.add_argument("--resources", type=Path)
    parser.add_argument("--downloads", type=Path)
    args = parser.parse_args()
    try:
        if args.action == "detect":
            print(detect() or "")
        elif args.action == "preview":
            preview(args.game, args.out)
        else:
            install(default_roots(args.game.resolve()), args.desktop, args.resources, args.downloads)
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
