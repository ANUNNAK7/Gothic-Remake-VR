"""Verify cooked morph lookup, sparse vertex order, signed axes and LOD rejection."""
from pathlib import Path
import struct
import sys

import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from stock_jaw_morph import read_jaw_delta

def metadata(vertices):
    return bytes(16)+struct.pack("<6I",1,1,vertices,vertices,0,0)

def batch(offset,n,base,minimum,bits):
    # One bit each for the index offset and XYZ. Include a tangent bit.
    flags=(n<<21)|(1<<20)|(1<<15)|(1<<10)|(1<<5)|1
    return struct.pack("<IIIiiiIiii",offset,flags,base,*minimum,bits,0,0,0)

packed=batch(80,1,0,(0,0,0),1)+batch(84,2,2,(-2,1,-1),1)
# Entry zero: index +0, XYZ 1,0,1. Entry one: index +1, XYZ 0,1,1.
packed+=struct.pack("<II",0,0b11010|(0b01101<<5))
mesh=struct.pack("<I",len(packed)//4)+packed
mesh+=(struct.pack("<I",2)+bytes(32))*2
mesh+=struct.pack("<3I",2,0,1)+struct.pack("<3I",2,1,1)+struct.pack("<Iff",2,.25,.02)
names=("Blink","jaw_open","SK_tiny")
exports=(metadata(1),metadata(2),mesh)
prefix=bytearray(68+8*len(names))
prefix.extend(b"".join(struct.pack(">H",len(n)) for n in names))
prefix.extend("".join(names).encode())
table=len(prefix)
offset=0
for index,blob in enumerate(exports):
    row=bytearray(72)
    struct.pack_into("<QQIIQQ",row,0,offset,len(blob),index,0,8,7 if index<2 else 9)
    prefix.extend(row)
    offset+=len(blob)
for i,value in ((1,len(prefix)),(8,table),(9,len(prefix)),(13,len(names))):
    struct.pack_into("<I",prefix,i*4,value)
package=bytes(prefix)+b"".join(exports)
out=read_jaw_delta(package,mesh,0,5)
expected=np.zeros((5,3),np.float32)
expected[2]=(-.25,.25,0)
expected[4]=(-.50,.50,0)
np.testing.assert_array_equal(out,expected)
assert read_jaw_delta(package,mesh,0,4) is None
assert read_jaw_delta(package,mesh,1,5) is None
assert read_jaw_delta(package,mesh[:-9],0,5) is None
print("Cooked jaw_open matches its metadata and LOD, keeps fixed vertices and signed local deltas")
