"""Verify the official UEVR runtime and import only known local optional assets."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import tempfile
import urllib.request
import zipfile


UEVR_URL = "https://github.com/praydog/UEVR-nightly/releases/download/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d/uevr.zip"
UEVR_HASH = "4cd6932d1d01168178aef70499d40b101ea6f19868cf76099d8e0087ef8dc6d8"
UEVR_BYTES = 38_974_809
UEVR_FILES = ("revision.txt", "openvr_api.dll", "openxr_loader.dll", "UEVRBackend.dll",
              "UEVRPluginNullifier.dll", "UEVRInjector.exe", "UEVRInjector.dll.config", "LuaVR.dll")


def matches(path, digest):
    if not path.is_file():
        return False
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest() == digest


def official_archive(folder):
    if folder:
        supplied = folder / "uevr.zip"
        if supplied.exists():
            if not matches(supplied, UEVR_HASH):
                raise ValueError("The uevr.zip beside Setup.exe is not the verified UEVR nightly 01143 archive.")
            return supplied
    cache = Path(os.environ["LOCALAPPDATA"]) / "GothicVR/SetupCache"
    cache.mkdir(parents=True, exist_ok=True)
    target = cache / "UEVR-01143.zip"
    if matches(target, UEVR_HASH):
        return target
    print("Downloading verified UEVR nightly 01143 from praydog on GitHub (39 MB)…", flush=True)
    request = urllib.request.Request(UEVR_URL, headers={"User-Agent":"GothicVR-Setup/0.3.359"})
    with tempfile.TemporaryDirectory(dir=cache) as tmp:
        part = Path(tmp)/"uevr.zip"
        try:
            with urllib.request.urlopen(request, timeout=45) as src, part.open("xb") as dst:
                if not src.geturl().startswith("https://"):
                    raise ValueError("UEVR requires an HTTPS download.")
                while block := src.read(256 * 1024):
                    if dst.tell() + len(block) > UEVR_BYTES:
                        raise ValueError("The UEVR response exceeded the expected size.")
                    dst.write(block)
        except OSError as exc:
            raise RuntimeError("Could not download UEVR. Get nightly 01143 from praydog on GitHub, "
                               "place the original uevr.zip beside Setup.exe and retry.") from exc
        if part.stat().st_size != UEVR_BYTES or not matches(part, UEVR_HASH):
            raise ValueError("UEVR failed verification. Get the original uevr.zip from the release linked in Install.md.")
        os.replace(part, target)
    return target


def uevr_plan(app, stage, downloads, hashes):
    runtime = app/"UEVR"
    if all(matches(runtime / name, hashes[name]) for name in UEVR_FILES):
        return []
    archive = official_archive(downloads)
    plan = []
    with zipfile.ZipFile(archive) as original:
        for name in UEVR_FILES:
            source = stage/name
            with original.open(name) as src, source.open("xb") as dst:
                shutil.copyfileobj(src, dst)
            if not matches(source, hashes[name]):
                raise ValueError("Unexpected UEVR member: " + name)
            plan.append((runtime/name, source))
    return plan


def optional_plan(game, profile, source, stage, manifest):
    content = game/"G1R/Content"
    if source and (source/"G1R/Content").is_dir():
        source = source/"G1R/Content"
    plan = []
    available = {}
    found_source = False
    for group, files in manifest["groups"].items():
        target = content/group
        imported = source/group if source else None
        if source and group == "Paks/~mods" and not imported.is_dir():
            imported = source/"wind"
        supplied = imported is not None and imported.is_dir() and any((imported/n).is_file() for n in files)
        found_source |= supplied
        satisfied = set()
        staged = []
        if target.is_dir() or supplied:
            for name, digest in files.items():
                dst = target/name
                if matches(dst, digest):
                    satisfied.add(name)
                elif supplied and (imported/name).is_file():
                    copy = stage/"optional"/group/name
                    copy.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(imported/name, copy)
                    if not matches(copy, digest):
                        raise ValueError("Optional asset failed SHA-256: " + str(imported/name))
                    staged.append((dst, copy))
                    satisfied.add(name)
        # Container parts and their metadata are published as a group. A partial set
        # from a local source should not leave a half-installed Unreal container.
        if supplied and group in ("Paks/~mods", "GothicVRPreparedParts") and len(satisfied) != len(files):
            raise ValueError("Incomplete optional asset group: " + group + ". Finish preparation and retry.")
        plan.extend(staged)
        available[group] = satisfied
    if source and not found_source:
        raise ValueError("No matching optional assets in that folder. Select a prepared output or a Gothic game folder.")
    voices = [v for v in manifest["voices"] if v["file"] in available["GothicVRVoices"]]
    tracks = {n:manifest["groups"]["GothicVRLuteCache"][n] for n in sorted(available["GothicVRLuteCache"])}
    for filename, data in (("gothic_vr_understood.json", {"schema":1,"clips":voices}),
                           ("gothic_vr_lute_repertoire.json", {"schema":1,"tracks":tracks})):
        file = stage/filename
        file.write_text(json.dumps(data,ensure_ascii=False),encoding="utf-8")
        plan.append((profile/"data"/filename,file))
    complete = sum(len(names)==len(manifest["groups"][group]) for group,names in available.items())
    return plan, f"Optional asset groups complete: {complete} of {len(available)}."
