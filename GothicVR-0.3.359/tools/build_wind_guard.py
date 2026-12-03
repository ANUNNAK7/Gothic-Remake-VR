"""Build the UE 5.4.3 / Gothic 1.1.0a wind fix from a retoc 0.1.5 legacy export."""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path
import struct

NAME = "BP_Wind_Particles"
HEADER_HASH = "5cd6c1cc0d2cda666c34e5e44ae023adad89b5d85396ac1f7c007afa2d46aa36"
EXPORT_HASH = "f844fd6c6025730690fd0fdd13cfbd46093eeba1832c44bd6d385c30ba03a862"
GRAPH_OFFSET, GRAPH_SIZE = 773, 4906
PACKAGE_PATH = Path("G1R/Content/Assets/VFX/Particles/Wind")


def replace_graph(graph):
    # Only replace the call expression and the redundant pure array read after
    # it. All branch, event and latent entry offsets remain at their stock VM
    # positions. Field paths expand on disk and become 8-byte pointers in UE.
    native_call = graph[1900:1978]
    zone_box = graph[1922:1977]
    result_field = graph[1884:1900]
    redundant_get = graph[1978:2053]
    assert graph[1882:1884] == b"\x14\x00"  # LetBool, LocalVariable
    assert native_call[0] == 0x68 and native_call[-1] == 0x16
    assert zone_box[0] == 0x19 and graph[1767:1842] == redundant_get
    # Use the existing Zone.Box expression. Silently clear the object result
    # when a streamed-out override is absent. The outer guarded expression
    # clears the actual Boolean result when the box itself is absent.
    read_box = bytes([0x1A]) + zone_box[1:]
    # VM: context + local actor + skip + result field + instance property.
    box_vm = 1 + 9 + 4 + 8 + 9
    # CallMath, local point, Zone.Box, EndFunctionParms.
    invoke_vm = 9 + 9 + box_vm + 1
    guard = bytes([0x1A]) + read_box + struct.pack("<I", invoke_vm) + result_field
    # The removed array read is a context + object constant + skip + null
    # rvalue field, wrapping a call with three variables and EndFunctionParms.
    get_vm = 1 + 9 + 4 + 8 + 9 + 3 * 9 + 1
    guard_vm = 1 + box_vm + 4 + 8
    fill = bytes([0x0B]) * (get_vm - guard_vm)  # EX_Nothing
    new = bytearray(graph[:1900] + guard + native_call + fill + graph[2053:])
    delta = len(new) - len(graph)
    script_size, disk_size = struct.unpack_from("<II", graph, 1720)
    assert script_size == 2230 and disk_size == 3166
    assert graph[1728 + disk_size - 1] == 0x53
    struct.pack_into("<I", new, 1724, disk_size + delta)
    return new


def build(source, output):
    src = source / PACKAGE_PATH / NAME
    header = bytearray(src.with_suffix(".uasset").read_bytes())
    exports = src.with_suffix(".uexp").read_bytes()
    if sha256(header).hexdigest() != HEADER_HASH or sha256(exports).hexdigest() != EXPORT_HASH:
        raise ValueError("Unsupported BP_Wind_Particles export. Expected Gothic 1.1.0a / retoc 0.1.5.")
    graph = replace_graph(exports[GRAPH_OFFSET:GRAPH_OFFSET + GRAPH_SIZE])
    delta = len(graph) - GRAPH_SIZE
    table = 9355 - 2 * 96  # first FObjectExport's SerialSize
    # Keep absolute offsets of every subsequent export and the end of bulk data.
    for i in range(15):
        entry = table + i * 96
        length, offset = struct.unpack_from("<qq", header, entry)
        if offset == len(header) + GRAPH_OFFSET:
            assert length == GRAPH_SIZE
            struct.pack_into("<q", header, entry, length + delta)
        elif offset > len(header) + GRAPH_OFFSET:
            struct.pack_into("<q", header, entry + 8, offset + delta)
    end = struct.unpack_from("<q", header, 226)[0]
    assert end == len(header) + len(exports) - 4
    struct.pack_into("<q", header, 226, end + delta)
    dest = output / PACKAGE_PATH / NAME
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.with_suffix(".uasset").write_bytes(header)
    dest.with_suffix(".uexp").write_bytes(exports[:GRAPH_OFFSET] + graph + exports[GRAPH_OFFSET + GRAPH_SIZE:])


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.original.resolve() == args.output.resolve():
        parser.error("Use a separate staging directory for the output")
    build(args.original, args.output)
