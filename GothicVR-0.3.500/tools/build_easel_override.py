"""Build the optional private Build106 easel override from a local Steam copy."""
import argparse
import hashlib
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

TARGET = "zzz_GothicVREasels_P"
HEADER_CHUNK = "c2bab9dec225324200000006"
# Source file / published Build106 package ID / SHA-256 / SM_Easle transform.
CELLS = (
    ("7ZF36PK5S1H0GBGK3PI1SVARJ", "dd9505cb1bfac702",
     "731c0c8d68e00dc5c70901d37b4d7cce1b9f10d73b1a3307104be90e39c80b4a",
     (121783.24811699869, -115523.03411981439, -1509.842597963461)),
    ("1JMAPTC6TN0Z898Q4I0ERIC36", "04f2a4fd1178073a",
     "c88d8bd5d977da1fd03616e2cc967836117fc02e43f13a0e099ae97e65293764",
     (87319.2142203628, -147909.887408336, 7174.2265097171185)),
    ("EUFL11H9SXUTXGFL63JNK0ZGW", "89e4adbc4148855c",
     "05ff539dc4e4d2af934ad1c38ccf56f54bf49f774b8ecf804528292f9f4c7fc0",
     (125520.14524909225, -88673.81245618232, -4534.701996183087)),
)



# Only the two backing layers at the bridge and the upright board with four
# sheets attached to its face at the hermit site. All loose props stay in place.
ATTACHED = {
    # The framed sketch at the guarded bridge has a lid, two nails and six bamboo struts.
    "89e4adbc4148855c": (
        ((125519.52671059404, -88674.11563074315, -4535.3719727515045), (15.857061386108398, 23.748619079589844, 1.1391947269439697)),
        ((125517.75036902532, -88675.95706977113, -4533.164088383046), (50.97949981689453, 3.159809112548828, 2.8851938247680664)),
        ((125528.79131237663, -88689.38611582521, -4523.435929884794), (1.413726806640625, 1.39923095703125, 9.600296020507812)),
        ((125504.75524140366, -88661.6518985485, -4523.984833459944), (1.413726806640625, 1.39923095703125, 9.600296020507812)),
        ((125526.20662554914, -88669.3377449828, -4558.546342897806), (50.97949981689453, 3.159809112548828, 2.8851938247680664)),
        ((125512.47820797183, -88677.57037379479, -4589.857828787286), (68.40404510498047, 2.8229691982269287, 3.563251256942749)),
        ((125530.69049988304, -88664.27118610825, -4594.480115756082), (50.97949981689453, 3.159809112548828, 2.8851938247680664)),
        ((125529.22503860624, -88651.44781975845, -4617.8377663931915), (73.03655242919922, 3.1014466285705566, 3.2133803367614746)),
        ((125545.6652652658, -88670.75954969147, -4617.837766290163), (73.03655242919922, 3.1014466285705566, 3.2133803367614746)),
    ),
    "dd9505cb1bfac702": (
        ((121786.24724684049, -115533.03206449357, -1404.6984731921586), (115.0089340209961, 3.000013828277588, 74.99081420898438)),
        ((121785.53457865083, -115531.06871850418, -1396.9860719942092), (76.0721435546875, 170.8902587890625, 2.954986572265625)),
    ),
    "04f2a4fd1178073a": (
        ((87316.9263374341, -147919.57550518736, 7318.831526536626), (13.298199653625488, 20.940414428710938, 1.9364471435546875)),
        ((87332.59270690694, -147941.73550945052, 7319.937508161693), (10.782979011535645, 17.9472713470459, 1.0779730081558228)),
        ((87312.09919143055, -147914.42458924718, 7299.830850049935), (22.151365280151367, 17.305522918701172, 2.752469539642334)),
        ((87299.42553986372, -147894.97998586416, 7310.269282555691), (20.578168869018555, 32.46812438964844, 2.7450101375579834)),
        ((87319.93515099376, -147928.87053946246, 7282.780093098016), (46.69963836669922, 28.124095916748047, 3.487031936645508)),
    ),
}

def relocate(blob, position, expected_bounds):
    marker = struct.pack("<ddd", *position)
    # On origin-centred props the same coordinates also occur in the bounds.
    # Only the transform is followed by this mesh's authored local extents.
    positions = []
    pos = blob.find(marker)
    while pos >= 0:
        if pos + 168 <= len(blob):
            extents = struct.unpack_from("<ddd", blob, pos + 144)
            if all(abs(a-b) < 0.001 for a,b in zip(extents, expected_bounds)):
                positions.append(pos)
        pos = blob.find(marker, pos + 1)
    if len(positions) != 1:
        raise ValueError("Expected one authored placement")
    pos = positions[0]
    patched = bytearray(blob)
    for offset in (pos + 16, pos + 80):
        z, = struct.unpack_from("<d", patched, offset)
        struct.pack_into("<d", patched, offset, z - 5000.0)
    return patched


def package_store(original, template, ids):
    """Keep the stock package imports and shader maps with their original ordinals."""
    total, = struct.unpack_from("<I", original, 16)
    start = 24 + total * 8
    indices = {original[20+i*8:28+i*8]: i for i in range(total)}
    count, = struct.unpack_from("<I", template, 16)
    order = [template[20+i*8:28+i*8] for i in range(count)]
    if len(ids) != count or set(order) != set(ids):
        raise ValueError("Unexpected override package order")
    size_pos = 20 + count*8
    old_size, = struct.unpack_from("<I", template, size_pos)
    entries = bytearray(count*16)
    lists = bytearray()
    for i, package in enumerate(order):
        stock = start + indices[package]*16
        for field, stride in ((0,8),(8,20)):
            n, rel = struct.unpack_from("<II", original, stock+field)
            if not n:
                continue
            dst = i*16+field
            struct.pack_into("<II", entries, dst, n, len(entries)+len(lists)-dst)
            begin = stock+field+rel
            lists.extend(original[begin:begin+n*stride])
    return template[:size_pos] + struct.pack("<I", len(entries)+len(lists)) + entries + lists + template[size_pos+4+old_size:]


def build(retoc, game, out):
    paks = game / "G1R/Content/Paks"
    if out.resolve().is_relative_to(game.resolve()):
        raise ValueError("Choose an output directory outside the installed game")
    def get(chunk):
        return subprocess.check_output([retoc, "get", paks/"G1R-Windows.utoc", chunk])
    out.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        stage = Path(tmp)
        converted = stage/"template"
        converted.mkdir()
        # retoc emits the stock-format companion pak and package-store skeleton.
        chunks = {}
        for name, package, digest, location in CELLS:
            raw = get(package+"00000001")
            if hashlib.sha256(raw).hexdigest() != digest:
                raise ValueError(f"Unrecognized Build106 package {name}; output preserved")
            main_bounds = (7.55859375, 10.5625, 0.7396697998046875) if package == "89e4adbc4148855c" else (32.566246, 34.651085, 114.276062)
            patched = relocate(raw, location, main_bounds)
            for pos, bounds in ATTACHED[package]:
                patched = relocate(patched, pos, bounds)
            chunks[package+"00000001"] = patched
            subprocess.run([retoc, "to-legacy", "--version", "UE5_4", "--no-shaders", "--no-script-objects",
                            "-f", name, paks, stage/"legacy"], check=True)
        toc = converted/(TARGET+".utoc")
        subprocess.run([retoc, "to-zen", "--version", "UE5_4", stage/"legacy", toc], check=True)
        raw_dir = stage/"raw"
        subprocess.run([retoc, "unpack-raw", toc, raw_dir], check=True)
        for key, data in chunks.items():
            (raw_dir/"chunks"/key).write_bytes(data)
        header, = (raw_dir/"chunks").glob("*06")
        header.write_bytes(package_store(get(HEADER_CHUNK), header.read_bytes(), [bytes.fromhex(c[1]) for c in CELLS]))
        final = stage/(TARGET+".utoc")
        subprocess.run([retoc, "pack-raw", raw_dir, final], check=True)
        # Reopen the result and compare the complete patched packages.
        for key, data in chunks.items():
            if subprocess.check_output([retoc, "get", final, key]) != data:
                raise ValueError("IoStore output verification failed")
        shutil.copyfile(converted/(TARGET+".pak"), stage/(TARGET+".pak"))
        for ext in (".pak", ".ucas", ".utoc"):
            (stage/(TARGET+ext)).replace(out/(TARGET+ext))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("retoc", "game", "out"):
        parser.add_argument("--"+key, type=Path, required=True)
    args = parser.parse_args()
    build(args.retoc, args.game, args.out)
