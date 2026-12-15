"""Screenshots of a loaded bulk wagon going through curves and diagonals (opens a Factorio window briefly).

Usage: python tests/curve_shots.py [out_dir]   (default: previews/curve)
"""
import os
import shutil
import sys

import run

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(run.ROOT, "previews", "curve")


def main():
    run.prepare(True, harness="bulk-wagons-curve")
    save = os.path.join(run.ENV, "curve.zip")
    created = run.run(run.DEFAULT_EXE, "--create", save)
    if not os.path.exists(save):
        print(created.stdout[-3000:])
        sys.exit("map creation failed")
    result = run.run(run.DEFAULT_EXE, "--benchmark-graphics", save, "--benchmark-ticks", "900")
    log_path = os.path.join(run.ENV, "write", "factorio-current.log")
    log = open(log_path, encoding="utf-8", errors="replace").read() if os.path.exists(log_path) else result.stdout
    for line in log.splitlines():
        if "BULKCURVE" in line or "Error" in line:
            print(line)
    shots = os.path.join(run.ENV, "write", "script-output", "bulk-curve")
    if not os.path.isdir(shots):
        print(result.stdout[-3000:])
        sys.exit("no screenshots taken")
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT)
    for name in sorted(os.listdir(shots)):
        shutil.copy(os.path.join(shots, name), OUT)
    print(len(os.listdir(OUT)), "shots in", OUT)


if __name__ == "__main__":
    main()
