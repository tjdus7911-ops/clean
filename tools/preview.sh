#!/bin/bash
# usage: tools/preview.sh res://path.glb /tmp/out [anim] [t] [views]
cd "$(dirname "$0")/../game"
timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 900x900 res://dev/preview.tscn -- glb=$1 out=$2 ${3:+anim=$3} ${4:+t=$4} ${5:+views=$5} 2>&1 | grep -E "AABB|ERROR|SCRIPT" | head -10
