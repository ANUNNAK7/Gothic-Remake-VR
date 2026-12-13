"""File ABI and backwards compatibility of big-part storage."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from gpart_storage import LARGE_HEX_BYTES,encode_geometry,load_geometry

for kind in (b"GP01",b"GP02",b"GP03"):
    for n in (260,LARGE_HEX_BYTES//2-1,LARGE_HEX_BYTES//2,LARGE_HEX_BYTES//2+1):
        raw=kind+(bytes(range(256))*((n+255)//256))[:n-4]
        stored=encode_geometry(raw)
        assert load_geometry(stored)==raw
        assert load_geometry(raw.hex().encode("ascii"))==raw
        large=n*2>=LARGE_HEX_BYTES
        assert stored.startswith(b"\xff\xfe")==large
        assert len(stored)==2*n+(2 if large else 0)

bad=bytearray(encode_geometry(b"GP02"+bytes(LARGE_HEX_BYTES//2)))
for damage in (bad[:-1], bad[:10]+b"\x00\x00"+bad[12:], b"\xff\xfe"+"GU99".encode("utf-16le")):
    try:load_geometry(damage)
    except ValueError:pass
    else:raise AssertionError("invalid packed asset accepted")
print("GPart GP01-03 round trip, 256 byte values, threshold, corrupt/truncated headers and payload passed")
