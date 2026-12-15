"""Calibrates where cargo heaps go on wagons in and near curves (opens a Factorio window briefly).

Stops empty bulk wagons across a curve and draws test heaps shifted by several
fractions of draw_data.position - position, then puts all shots into one grid:
rows are wagons, columns the fractions (see tests/bulk-wagons-calib/control.lua).

Usage: python tests/curve_calib.py [out.png]   (default: previews/curve-calib.png)
"""
import os
import sys

import run

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(run.ROOT, "previews", "curve-calib.png")
FACTORS = ["0", "0.25", "0.5", "0.75", "1"]


def main():
    from PIL import Image, ImageDraw
    run.prepare(True, harness="bulk-wagons-calib")
    save = os.path.join(run.ENV, "calib.zip")
    created = run.run(run.DEFAULT_EXE, "--create", save)
    if not os.path.exists(save):
        print(created.stdout[-3000:])
        sys.exit("map creation failed")
    result = run.run(run.DEFAULT_EXE, "--benchmark-graphics", save, "--benchmark-ticks", "700")
    log_path = os.path.join(run.ENV, "write", "factorio-current.log")
    log = open(log_path, encoding="utf-8", errors="replace").read() if os.path.exists(log_path) else result.stdout
    for line in log.splitlines():
        if "BULKCALIB" in line or "Error" in line:
            print(line)
    shots = os.path.join(run.ENV, "write", "script-output", "bulk-calib")
    if not os.path.isdir(shots):
        print(result.stdout[-3000:])
        sys.exit("no screenshots taken")
    size = 640
    rows = sorted({int(n.split("-")[0][1:]) for n in os.listdir(shots)})
    grid = Image.new("RGB", (size * len(FACTORS), size * len(rows)), "white")
    pen = ImageDraw.Draw(grid)
    for r, w in enumerate(rows):
        for c, f in enumerate(FACTORS):
            path = os.path.join(shots, f"w{w}-f{c + 1}.png")
            if os.path.exists(path):
                grid.paste(Image.open(path).convert("RGB"), (c * size, r * size))
            pen.rectangle((c * size, r * size, c * size + 150, r * size + 22), fill="black")
            pen.text((c * size + 4, r * size + 4), f"wagon {w}  factor {f}", fill="yellow")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    grid.save(OUT)
    print("grid", OUT)


if __name__ == "__main__":
    main()
