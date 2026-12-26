#!/usr/bin/env python3
"""Silhouette sheet: every unit (or building) of each faction in black on
white, at true scale and seen from the game camera (P4-20c). The test from
the look-and-feel plan: anything that can't be told apart here can't be told
apart in a match either.

    python3 tools/silhouette_sheet.py [--kind units|buildings] [--out PNG]

Needs Blender (set BLENDER=/path/to/blender) and Pillow. Renders with
blender/render_silhouettes.py into build/silhouettes/, then stitches one row
per faction, labeled.
"""

import argparse
import glob
import os
import subprocess
import sys

from PIL import Image, ImageDraw

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FACTIONS = ["us", "ph", "cn", "eu"]
NAMES = {"us": "America", "ph": "Philippines", "cn": "China", "eu": "EU"}
CELL = 160        ## pixels per frame
METERS = {"units": 18.0, "buildings": 40.0}   ## ground each frame covers
LABEL = 16


def _ids(kind, faction):
    files = glob.glob(os.path.join(REPO, "game", "assets", "models", kind, faction + "_*.glb"))
    return sorted(os.path.basename(f)[:-4] for f in files)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--kind", default="units", choices=sorted(METERS))
    parser.add_argument("--out", default=None)
    args = parser.parse_args()
    out = args.out or os.path.join(REPO, "docs", "screenshots", "art", "%s_silhouettes.png" % args.kind.rstrip("s"))
    frames_dir = os.path.join(REPO, "build", "silhouettes", args.kind)
    rows = {f: _ids(args.kind, f) for f in FACTIONS}
    items = []
    for ids in rows.values():
        for i in ids:
            items.append("%s=%s" % (i, os.path.join(REPO, "game", "assets", "models", args.kind, i + ".glb")))
    blender = os.environ.get("BLENDER", "blender")
    cmd = [blender, "-b", "--factory-startup", "-P", os.path.join(REPO, "blender", "render_silhouettes.py"),
           "--", frames_dir, str(CELL), str(METERS[args.kind])] + items
    result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode != 0:
        print(result.stdout[-2000:])
        sys.exit(result.returncode)
    cols = max(len(v) for v in rows.values())
    head = 90
    sheet = Image.new("RGB", (head + CELL * cols, (CELL + LABEL) * len(FACTIONS)), "white")
    draw = ImageDraw.Draw(sheet)
    for r, faction in enumerate(FACTIONS):
        y = r * (CELL + LABEL)
        draw.text((6, y + CELL // 2), NAMES[faction], fill="black")
        for c, asset_id in enumerate(rows[faction]):
            x = head + c * CELL
            frame = Image.open(os.path.join(frames_dir, asset_id + ".png")).convert("RGBA")
            mask = frame.split()[3].point(lambda v: 255 if v > 60 else 0)
            sheet.paste(Image.new("RGB", frame.size, "black"), (x, y), mask)
            draw.text((x + 4, y + CELL + 2), asset_id[3:], fill="black")
        if r > 0:
            draw.line([(0, y - 1), (sheet.width, y - 1)], fill=(200, 200, 200))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("silhouette_sheet: %s (%d models)" % (os.path.relpath(out, REPO), sum(len(v) for v in rows.values())))


if __name__ == "__main__":
    main()
