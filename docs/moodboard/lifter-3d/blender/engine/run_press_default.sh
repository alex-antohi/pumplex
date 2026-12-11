#!/bin/bash
# engine/run_press_default.sh: re-solve + re-render press_bar and press_db (M04 frames) after press_lean became 8; one Blender process at a time.
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
for l in press_bar press_db; do "$B" -b -P run_lifts.py -- $l > logs/solve_$l.log 2>&1; echo solved $l; "$B" -b -P lift_render.py -- $l > logs/render_$l.log 2>&1; echo rendered $l; done
