"""Run the public gameplay tests in separate processes using the active Python environment."""
from concurrent.futures import ThreadPoolExecutor
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "GothicVR-0.3.501"


def run(test):
    environment = dict(os.environ, LUA_PATH="./scripts/?.lua;;", PYTHONDONTWRITEBYTECODE="1", PYTHONUTF8="1")
    try:
        process = subprocess.run([sys.executable, "-B", str(test)], cwd=MOD, env=environment,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=100)
        return dict(test=test.name, code=process.returncode, output=process.stdout.decode("utf-8", "replace"))
    except subprocess.TimeoutExpired:
        return dict(test=test.name, code=124, output="Test timed out")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--core", action="store_true", help="Run the suite without tests that need locally generated assets or legacy recordings")
    parser.add_argument("report", type=Path, nargs="?", help="Write the test results to this JSON file")
    args = parser.parse_args()
    cases = sorted((MOD / "tests").glob("test_*.py"))
    if args.core:
        asset_tests = {
            "test_close_part_format.py", "test_creature_material_slots.py", "test_human_cut_contours.py",
            "test_face_detail.py", "test_rigid_dentition.py", "test_loose_jaws.py", "test_molerat_parts.py", "test_prepared_parts.py",
            "test_retained_skin.py", "test_understood_audio.py", "test_wind_guard_asset.py",
        }
        print("External asset checks omitted:", ", ".join(sorted(asset_tests)))
        cases = [test for test in cases if test.name not in asset_tests]
    if not cases:
        sys.exit("No gameplay tests found.")
    with ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(run, cases))
    failures = [r for r in results if r["code"]]
    for r in failures:
        print(r["test"], r["output"])
    if args.report:
        args.report.write_text(json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"{len(cases)-len(failures)} of {len(cases)} gameplay tests passed.")
    sys.exit(bool(failures))
