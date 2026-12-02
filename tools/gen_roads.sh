#!/usr/bin/env bash
# Plans roads on every skirmish map (P4-17, RoadPlanner) and writes them into
# each game/data/maps/<id>/map.json as "roads_m", replacing any already there.
# Roads are scenery only (the sim never reads them), so this doesn't change
# the golden replays. Re-run it after moving starts, rocks, houses or bridges.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="$(mktemp)"
"$GODOT" --headless --path game --import >/dev/null
"$GODOT" --headless --path game --script res://tests/tools/make_roads.gd -- --out="$OUT"
python3 tools/gen_roads.py "$OUT"
rm -f "$OUT"
