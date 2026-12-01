#!/bin/bash
# Fast compile check of every script (loads each level scene headless for a few frames).
cd "$(dirname "$0")/../game"
out=$(timeout 120 godot --headless --path . res://scenes/apt304.tscn --quit-after 30 2>&1; timeout 120 godot --headless --path . res://scenes/office.tscn --quit-after 30 2>&1; timeout 60 godot --headless --path . --quit-after 10 2>&1)
echo "$out" | grep -E "SCRIPT ERROR|Parse Error|Compile Error" -A1 | grep -v "^--" | sort | uniq | head -20
echo "quickcheck done"
