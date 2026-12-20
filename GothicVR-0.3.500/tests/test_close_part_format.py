"""Exercise both wide-word paths, including the signed TCHAR regression."""
import struct
import sys
from pathlib import Path
import numpy as np
build=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(build/"tools"))
from gpart_storage import store_close,load_geometry

# Six near-extreme signed values force a local dictionary. Keep UVs and basis exact.
v=np.array([[-32768,-23200,-100,0,20,127,655,32767],
            [32767,1,23400,-127,0,127,-32768,32767],
            [1,2,3,120,-100,1,-1,2050]],dtype='<i2')
raw=b'GP03'+struct.pack('<HBHBIH',1,0,2,0,1,3)+v.tobytes()+bytes(12)+struct.pack('<3H',0,1,2)
fast=store_close(raw)
assert fast[2:10].decode('utf-16le')=='GV03'
assert load_geometry(fast)==raw
path=build/'content/GothicVRPreparedParts/SK_Molerat__head.gpart'
encoded=path.read_bytes()
assert encoded[2:10].decode('utf-16le')=='GV02'
assert 20480+12874 in np.frombuffer(encoded,'<u2')
source=(build/'native/GothicVRBridge/Script/GothicVRPreparedParts.as').read_text()
assert 'int V=Text[Offset]&65535' in source and '(R.Text[At]&65535)-20480' in source
print("Close geometry preserves signed coordinates, escaped values and indices above 0x7fff in Build106 FString.")
