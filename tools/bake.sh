#!/bin/sh
# Rebuild all generated assets. Pass "models" to skip the world.
cd "$(dirname "$0")/.."
G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"
timeout 200 "$G" --path . --resolution 320x180 res://tools/bake.tscn -- "$@" > build/bake.log 2>&1
grep -aE "ERROR|DONE|error" build/bake.log | sort | uniq -c | head -${LINES_MAX:-20}
