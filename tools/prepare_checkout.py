"""Restore a development checkout's binary inputs from its matching player release."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "installer"))
from release_payload import extract_payload

VERSION = "0.3.374"
MOD = Path("GothicVR-" + VERSION)
FILES = {
    "app/GothicVRRuntime.exe": MOD / "tools/GothicVRRuntime.exe",
    "runtime/profile/plugins/GothicVRFingerInput.dll": MOD / "plugins/GothicVRFingerInput.dll",
    "runtime/profile/plugins/GothicVRCursor.dll": Path("installer/cursor/bin/GothicVRCursor.dll"),
}
if tuple(map(int, VERSION.split("."))) >= (0, 3, 370):
    FILES["runtime/profile/plugins/GothicVRControllerActions.dll"] = MOD / "plugins/GothicVRControllerActions.dll"


def restore(archive, expected_hash, scratch):
    with archive.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != expected_hash.lower():
        raise ValueError(f"Player archive SHA-256 mismatch: {actual}")
    with zipfile.ZipFile(archive) as outer:
        setup = scratch / "Setup.exe"
        with outer.open("Setup.exe") as src, setup.open("xb") as dst:
            shutil.copyfileobj(src, dst)
    payload = scratch / "payload.zip"
    extract_payload(setup, payload)
    destinations = set()
    pending = []
    with zipfile.ZipFile(payload) as package:
        if package.read("release.txt").decode("ascii").strip() != VERSION:
            raise ValueError(f"This checkout needs the {VERSION} player ZIP.")
        for row in json.loads(package.read("files.json")):
            name = row["file"]
            relative = FILES.get(name)
            if relative is None:
                continue
            destination = (ROOT / relative).resolve()
            if not destination.is_relative_to(ROOT) or destination in destinations:
                raise ValueError(f"Unexpected asset destination: {relative}")
            destinations.add(destination)
            expected = row["sha256"]
            if destination.exists():
                with destination.open("rb") as existing:
                    if hashlib.file_digest(existing, "sha256").hexdigest() != expected:
                        raise ValueError(f"Locally modified file: {relative}")
                continue
            pending.append((name, destination, expected))
        if not all((ROOT / path).resolve() in destinations for path in FILES.values()):
            raise ValueError("Missing versioned resources in player payload.")
        for name, destination, expected in pending:
            data = package.read(name)
            if hashlib.sha256(data).hexdigest() != expected:
                raise ValueError(f"Resource checksum mismatch: {name}")
            destination.parent.mkdir(exist_ok=True, parents=True)
            with destination.open("xb") as stream:
                stream.write(data)
    print(f"Restored {len(pending)} files; {len(destinations)} matching resources in checkout.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("player", type=Path)
    parser.add_argument("--sha256", required=True, help="published player ZIP SHA-256")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as working:
        restore(args.player, args.sha256, Path(working))
