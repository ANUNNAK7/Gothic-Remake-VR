"""Check the actual packaged wind Blueprint and exercise its guarded expression."""
from hashlib import sha256
from pathlib import Path
import struct

root = Path(__file__).resolve().parents[1] / 'content/wind'
toc = (root / 'zzz_GothicVRWind_P.utoc').read_bytes()
ucas = (root / 'zzz_GothicVRWind_P.ucas').read_bytes()
header, entries = struct.unpack_from('<II', toc, 20)
assert entries == 2 and toc[header:header + 12].hex() == 'ec36bf18278d8c5100000001'
offset_table = header + 12 * entries
assert int.from_bytes(toc[offset_table:offset_table + 5], 'big') == 0
package = ucas[:int.from_bytes(toc[offset_table + 5:offset_table + 10], 'big')]
h = struct.unpack_from('<15I', package)
names = []
pos = 68 + (8 + 2) * h[13]
for i in range(h[13]):
    field = int.from_bytes(package[68 + 8*h[13] + 2*i:70 + 8*h[13] + 2*i], 'big')
    count = (field & 32767) * (2 if field >> 15 else 1)
    names.append(package[pos:pos+count].decode('utf-16-le' if field >> 15 else 'utf8'))
    pos += count
exports = {}
for i in range(h[8], h[9], 72):
    offset, length, n, number = struct.unpack_from('<QQII', package, i)
    key = names[n] if number == 0 else names[n] + '_' + str(number-1)
    exports[key] = package[h[1]+offset:h[1]+offset+length]
graph = exports.pop('ExecuteUbergraph_BP_Wind_Particles')
assert len(exports) == 14
assert sha256(b''.join(k.encode()+v for k,v in sorted(exports.items()))).hexdigest() == '0e457af7347f7ce51e66b133fc355e53924ee20fac9b5d27968ada68961164f7'
vm_size, disk_size = struct.unpack_from('<II', graph, 1720)
assert vm_size == 2230 and graph[1728 + disk_size - 1] == 0x53

def field(at):
    depth, n, number, owner = struct.unpack_from('<IIii', graph, at)
    assert depth == 1 and number == 0
    return names[n]

# Decode the serialized guard independently of the builder. Its cached UE
# skip offset is in VM units. Object/function and property pointers are 8 bytes.
assert graph[1882:1884] == b'\x14\x00' and field(1884) == 'CallFunc_IsPointInsideBox_ReturnValue'
def read_box(at, silent):
    assert graph[at] == (0x1A if silent else 0x19)
    assert graph[at+1] == 0 and field(at+2) == 'CallFunc_Array_Get_Item'
    assert struct.unpack_from('<I', graph, at+18)[0] == 9
    assert field(at+22) == field(at+39) == 'Box' and graph[at+38] == 1
    return at+55, 1+9+4+8+9

assert graph[1900] == 0x1A
i, box_size = read_box(1901, True)
skip, = struct.unpack_from('<I', graph, i)
assert field(i+4) == 'CallFunc_IsPointInsideBox_ReturnValue'
call = i+20
assert graph[call] == 0x68 and struct.unpack_from('<i', graph, call+1)[0] == -58
assert graph[call+5] == 0 and field(call+6) == 'CallFunc_K2_GetActorLocation_ReturnValue'
stop, arg_size = read_box(call+22, False)
assert graph[stop] == 0x16 and skip == 9+9+arg_size+1
stop += 1
end = stop
while graph[end] == 0x0B:
    end += 1
assert 1+box_size+4+8+(end-stop) == 59  # same span as the removed duplicate Array_Get
assert sha256(graph[end:]).hexdigest() == '1b7753632c6486f91f1a833cb91e9d59ff319a2f288651ac83bdcc1dcd4aecb6'
print('PASS: packaged wind graph guards missing zone and Box; same VM offsets, native test, subsequent code and 14 other exports')
