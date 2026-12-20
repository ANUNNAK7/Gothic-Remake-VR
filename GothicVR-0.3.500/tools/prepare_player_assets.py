"""Build GothicVR assets from a local Build106 installation into a separate directory."""
import argparse
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))  # The Windows embeddable distribution uses an isolated module path.
import bake_proximal_skin
import bake_cut_surface
import build_wind_guard
import prepare_creature_parts
import prepare_npc_parts

PARTS = "GothicVRPreparedParts"


def group_digest(folder, model, count):
    paths = sorted(folder.glob(model + "__*.gpart"))
    if len(paths) != count:
        return None
    digest = hashlib.sha256()
    for path in paths:
        digest.update(path.name.encode() + b"\0" + hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def verified(path, expected):
    return path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest() == expected


def build_model(job):
    model, spec, record, retoc, utoc, destination, collar_hash = job
    key, kind, count, checksum = spec
    folder = Path(destination)
    collar_file=folder / "Collars" / (model + ".gcollar")
    if group_digest(folder, model, count)==checksum and (not collar_hash or verified(collar_file,collar_hash)):
        return "cached"
    # Each worker stages only its own model. Interrupted installs resume by hash.
    with tempfile.TemporaryDirectory(dir=folder, prefix=".model-") as tmp:
        temp = Path(tmp)
        if kind == "human":
            prepare_npc_parts.TARGET = temp
            prepare_npc_parts.process((model, key, retoc, utoc, {}))
        else:
            prepare_creature_parts.TARGET = temp
            row = prepare_creature_parts.bake((record, retoc, utoc))
            if len(row["files"]) != count:
                raise RuntimeError(f"{model}: expected {count} parts, got {len(row['files'])}: {row.get('error', row['unavailable'])}")
        if collar_hash:
            (temp/"Collars").mkdir()
            bake_proximal_skin.build_job((model,key,retoc,utoc,temp/"Collars"))
        from prepare_close_parts import bake
        bake((model,spec,retoc,utoc,temp,temp,False))
        from gpart_storage import store_close,load_geometry
        for path in temp.glob("*.gpart"):
            path.write_bytes(store_close(load_geometry(path.read_bytes())))
        if collar_hash and not verified(temp/"Collars"/collar_file.name,collar_hash):
            raise RuntimeError(f"{model}: rebuilt close-up retained skin does not match the verified geometry")
        if group_digest(temp, model, count) != checksum:
            raise RuntimeError(f"{model}: model bytes differ from GothicVR 0.3.500; existing output preserved")
        generated = {p.name for p in temp.iterdir()}
        extras = [p for p in folder.glob(model + "__*.gpart") if p.name not in generated]
        if extras:
            raise RuntimeError(f"Unexpected pre-existing part {extras[0]}; choose a fresh output folder")
        if collar_hash:
            collar_file.parent.mkdir(exist_ok=True)
            (temp/"Collars"/collar_file.name).replace(collar_file)
        for path in temp.glob("*.gpart"):
            path.replace(folder / path.name)
    return "built"


def ancillary(game, output, retoc, gore, hashes):
    remaining = [name for name, digest in hashes.items() if not verified(output / name, digest)]
    if not remaining:
        return
    with tempfile.TemporaryDirectory(dir=output, prefix=".build-") as tmp:
        temp = Path(tmp)
        if any(name.startswith(PARTS + "/") for name in remaining):
            (temp / PARTS).mkdir()
            from cut_reference import measure
            reference=measure(retoc,game/"G1R/Content/Paks/G1R-Windows.utoc")
            bake_cut_surface.main(temp / PARTS,reference)
        if any(name.startswith("wind/") for name in remaining):
            subprocess.run([retoc, "to-legacy", "--no-shaders", "--no-script-objects", "--version", "UE5_4",
                            "-f", "BP_Wind_Particles", game / "G1R/Content/Paks", temp / "legacy"], check=True)
            build_wind_guard.build(temp / "legacy", temp / "patched")
            subprocess.run([gore, "texture", "pack", "--game", game, "--mod-dir", temp / "patched",
                            "--name", "zzz_GothicVRWind_P", "--out", temp / "wind"], check=True)
        if any(name.startswith("GothicVREasels/") for name in remaining):
            from build_easel_override import build
            build(retoc, game, temp / "GothicVREasels")
        if any(name.startswith("GothicVRPainting/") for name in remaining):
            from bake_oil_paint import bake
            bake(temp / "GothicVRPainting")
        for name in remaining:
            if not verified(temp / name, hashes[name]):
                raise RuntimeError(f"Different content for {name}; original output preserved")
        for name in remaining:
            (output / name).parent.mkdir(exist_ok=True)
            (temp / name).replace(output / name)


def build_faces(folder, models, retoc, utoc, workers):
    from prepare_face_detail import generate
    hashes = json.loads((HERE / "face_detail_sha256.json").read_bytes())
    faces = folder / "Faces"
    faces.mkdir(exist_ok=True)
    pending = [Path(name).stem for name, digest in hashes.items() if not verified(faces/name, digest)]
    if not pending:
        return
    with tempfile.TemporaryDirectory(dir=folder, prefix=".faces-") as tmp:
        jobs = [(key, models[key][0], retoc, utoc, Path(tmp), folder) for key in pending]
        with concurrent.futures.ProcessPoolExecutor(workers) as pool:
            for i, result in enumerate(pool.map(generate, jobs), 1):
                name = result[0] + ".gface"
                built = Path(tmp) / name
                if not verified(built, hashes[name]):
                    raise RuntimeError(f"Different Build106 face for {result[0]}. Existing output preserved.")
                built.replace(faces / name)
                print(f"[{i}/{len(pending)}] {name}: built", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("game", "output", "retoc", "gore"):
        parser.add_argument("--" + key, type=Path, required=True)
    parser.add_argument("--workers", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("--model", action="append", help="Developer verification: bake only the named model (repeatable)")
    args = parser.parse_args()
    game, output = args.game.resolve(), args.output.resolve()
    retoc, gore = args.retoc.resolve(strict=True), args.gore.resolve(strict=True)
    utoc = game / "G1R/Content/Paks/G1R-Windows.utoc"
    if not utoc.is_file() or output == game or output.is_relative_to(game):
        parser.error("Choose the game installation and a separate output directory outside the game.")
    version = game / "G1R/Version/version.txt"
    if not version.is_file() or version.read_text("utf-16").strip() != "Build106_CL176207":
        parser.error("Unsupported game build. GothicVR 0.3.500 assets require Build106_CL176207.")
    if not 1 <= args.workers <= 32:
        parser.error("Worker count must be between 1 and 32.")
    manifest = json.loads((HERE / "player_assets_359.json").read_text())
    models = manifest["models"]
    names = list(dict.fromkeys(args.model or models))
    if any(n not in models for n in names):
        parser.error("Unrecognized model name.")
    creatures = {r["mesh"]: r for r in json.loads((HERE / "creature_parts_355.json").read_text())}
    folder = output / PARTS
    folder.mkdir(parents=True, exist_ok=True)
    ancillary(game, output, retoc, gore, manifest["ancillary"])
    if not args.model:
        from prepare_hand_audio import prepare
        prepare(game, output, gore)
    collars=json.loads((HERE/"proximal_skin_sha256.json").read_text())
    jobs = [(n, models[n], creatures.get(n), str(retoc), str(utoc), str(folder),
             collars[n] if models[n][1]=="human" else None) for n in names]
    with concurrent.futures.ProcessPoolExecutor(args.workers) as pool:
        future = {pool.submit(build_model, job): job[0] for job in jobs}
        try:
            for i, done in enumerate(concurrent.futures.as_completed(future), 1):
                print(f"[{i}/{len(names)}] {future[done]}: {done.result()}", flush=True)
        except BaseException:
            for item in future:
                item.cancel()
            raise
    expected = sum(models[n][2] for n in names)
    if not args.model and sum(1 for _ in folder.glob("*.gpart")) != expected:
        raise RuntimeError("The output folder contains unrelated .gpart files; choose a fresh output folder")
    if not args.model:
        jaw_hashes=json.loads(Path(__file__).with_name("loose_jaws_sha256.json").read_text())
        if not all(verified(folder/name,digest) for name,digest in jaw_hashes.items()):
            from prepare_loose_jaws import bundles_for
            bundles=bundles_for(folder,models,str(retoc),str(utoc),args.workers)
            if any(hashlib.sha256(data).hexdigest()!=jaw_hashes[f"Jaw{i}.gjaw"] for i,data in enumerate(bundles)):
                raise RuntimeError("The rebuilt jaw geometry differs from verified Build106 resources")
            for i,data in enumerate(bundles):
                dest=folder/f"Jaw{i}.gjaw";temporary=dest.with_suffix(".staging")
                temporary.write_bytes(data);temporary.replace(dest)
        build_faces(folder, models, retoc, utoc, args.workers)
    print(f"Verified {expected} parts at {output}", flush=True)


if __name__ == "__main__":
    main()



