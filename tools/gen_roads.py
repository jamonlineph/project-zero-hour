#!/usr/bin/env python3
"""Writes planned roads into the maps' map.json files (P4-17), as one
"roads_m" line before "start_positions_m", without reformatting the rest of
the file. Called by tools/gen_roads.sh with the planner's JSON output.

Usage: python3 tools/gen_roads.py <roads.json>
"""

import json
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPS = os.path.join(REPO, "game", "data", "maps")


def splice(text, roads):
    line = '  "roads_m": %s,\n' % json.dumps(roads, separators=(", ", ", ")).replace("], [", "],\n    [")
    text = re.sub(r'  "roads_m": \[.*?\]\],?\n', "", text, flags=re.S) if '"roads_m"' in text else text
    at = text.find('  "start_positions_m"')
    if at < 0:
        raise ValueError("no start_positions_m")
    return text[:at] + line + text[at:]


def main():
    with open(sys.argv[1], encoding="utf-8") as f:
        planned = json.load(f)
    for map_id, roads in sorted(planned.items()):
        path = os.path.join(MAPS, map_id, "map.json")
        if not os.path.exists(path) or not roads:
            continue
        with open(path, encoding="utf-8") as f:
            text = f.read()
        text = splice(text, [[int(v) for v in r] for r in roads])
        json.loads(text)   # still valid
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        print("[gen_roads] %s: %d roads" % (os.path.relpath(path, REPO), len(roads)))


if __name__ == "__main__":
    main()
