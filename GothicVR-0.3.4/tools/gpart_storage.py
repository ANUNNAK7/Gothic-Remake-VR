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


def store_close(raw):
    """Fixed-width UTF-16 fields, with a small dictionary for out-of-range values."""
    import struct
    if raw[:4] not in (b"GP02",b"GP03"):return encode_geometry(raw)
    count,lod=struct.unpack_from("<HB",raw,4)
    numbers=[np.array([count,lod])]
    off=7
    for _ in range(count):
        slot,cap,tri,n=struct.unpack_from("<HBIH",raw,off);off+=9
        numbers.append(np.array([slot,cap,tri,n]))
        for fmt,size in (("<i2",8*n),("i1",4*n),("<u2",3*tri)):
            v=np.frombuffer(raw,fmt,size,off);numbers.append(v)
            off+=v.nbytes
    if off!=len(raw):raise ValueError("incomplete part")
    values=np.concatenate(numbers).astype(np.int32)
    mapped=values+20480
    rare=(mapped<256)|(mapped>=0xd800)
    words,idx=np.unique(values[rare],return_inverse=True)
    if len(words)>7000:return encode_geometry(raw)
    mapped[rare]=0xe000+idx
    sign=np.where(words<0,-words*2-1,words*2)
    dictionary=np.column_stack(((sign&511)+256,(sign>>9)+256)).astype("<u2")
    header=("GV"+raw[2:4].decode()).encode("utf-16le")
    return b"\xff\xfe"+header+struct.pack("<H",256+len(words))+dictionary.tobytes()+mapped.astype("<u2").tobytes()


def unpack_close(data):
    import struct
    words=np.frombuffer(data,"<u2",offset=10).astype(np.int32)
    count=words[0]-256
    if not 0<=count<=7000:raise ValueError("dictionary length")
    entries=words[1:1+count*2].reshape(-1,2)-256
    zigzag=entries[:,0]+(entries[:,1]<<9)
    dictionary=np.where(zigzag&1,-(zigzag//2)-1,zigzag//2)
    words=words[1+2*count:];values=words-20480
    rare=words>=0xe000
    if np.any(rare):values[rare]=dictionary[words[rare]-0xe000]
    count,lod=map(int,values[:2]);off=2
    output=[b"GP"+data[6:10].decode("utf-16le").encode(),struct.pack("<HB",count,lod)]
    for _ in range(count):
        slot,cap,tri,n=map(int,values[off:off+4]);off+=4
        output.append(struct.pack("<HBIH",slot,cap,tri,n))
        for fmt,size in (("<i2",8*n),("i1",4*n),("<u2",3*tri)):
            output.append(values[off:off+size].astype(fmt).tobytes());off+=size
    if off!=len(values):raise ValueError("corrupt close geometry")
    return b"".join(output)
def load_geometry(data):
    if not data.startswith(b"\xff\xfe"):
        return bytes.fromhex(data.decode("ascii"))
    header = data[2:10].decode("utf-16le")
    if header in ('GV02','GV03'):return unpack_close(data)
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

