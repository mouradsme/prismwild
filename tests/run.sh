#!/bin/sh
# Runs the test groups in three parallel headless processes.
cd "$(dirname "$0")/.."; G="${GODOT:-/z/Godot/Godot_v4.7.2-stable_win64.exe}"; mkdir -p build
i=0; for g in "rules climb glide" "swim fight party hazard" "loot touch paths create save"; do i=$((i+1))
timeout 150 "$G" --headless --fixed-fps 60 --path . res://tests/test_game.tscn -- $g > build/test$i.log 2>&1 & done; wait
grep -ahE "FAIL|RESULT|SCRIPT ERROR|Parse|   at: .*gd" build/test[123].log | grep -v load_image | sort | uniq -c | head -50
