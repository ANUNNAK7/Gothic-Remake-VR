"""Losslessly encode Build106 baked geometry without parsing its mesh sections."""
import argparse
from pathlib import Path
from tempfile import NamedTemporaryFile

import numpy as np


# Digger03's head was the smallest part measured with both representations.
# The threshold is expressed in bytes of the original ASCII file.
LARGE_HEX_BYTES = 149030


def store_large(raw):
    if raw[:4] not in (b"GP01", b"GP02", b"GP03"):
        raise ValueError("unrecognized geometry format")
    words = np.frombuffer(raw, dtype=np.uint8, offset=4).astype("<u2")
    words += 256
    header = ("GU" + raw[2:4].decode("ascii")).encode("utf-16le")
    return b"\xff\xfe" + header + words.tobytes()


def load_geometry(data):
    if not data.startswith(b"\xff\xfe"):
        return bytes.fromhex(data.decode("ascii"))
    header = data[2:10].decode("utf-16le")
    if header not in ("GU01", "GU02", "GU03"):
        raise ValueError("unrecognized packed geometry")
    words = np.frombuffer(data, dtype="<u2", offset=10)
    if np.any((words < 256) | (words > 511)):
        raise ValueError("corrupt packed geometry")
    return ("GP" + header[2:]).encode("ascii") + (words - 256).astype("u1").tobytes()


def encode_geometry(raw):
    if 2 * len(raw) >= LARGE_HEX_BYTES:
        return store_large(raw)
    return raw.hex().encode("ascii")


def convert_directory(baseline, candidate):
    """Update unchanged legacy assets; preserve conflicting author edits."""
    if baseline.resolve() == candidate.resolve():
        raise ValueError("baseline and output must be distinct")
    rows = []
    for src in sorted(baseline.glob("*.gpart")):
        if src.stat().st_size < LARGE_HEX_BYTES:
            continue
        dst = candidate / src.name
        before = src.read_bytes()
        raw = load_geometry(before)
        after = encode_geometry(raw)
        current = dst.read_bytes()
        if current != after and current != before:
            raise ValueError(f"{dst} differs from both known formats")
        if load_geometry(after) != raw:
            raise ValueError(f"{dst} failed the byte comparison")
        if current != after:
            with NamedTemporaryFile(dir=dst.parent, delete=False, suffix=".packing.tmp") as stream:
                staging = Path(stream.name)
                stream.write(after)
            try:
                staging.replace(dst)
            finally:
                staging.unlink(missing_ok=True)
        rows.append(src.name)
    return rows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    args = parser.parse_args()
    print(f"{len(convert_directory(args.baseline, args.candidate))} large assets verified")
