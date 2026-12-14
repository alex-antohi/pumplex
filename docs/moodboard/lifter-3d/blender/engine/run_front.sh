#!/bin/bash
# engine/run_front.sh: renders the FRONT view (angle 0) of the M04 lifts that do not have it yet, one Blender at a time. Status plan/runs/front.status
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
rm -f plan/runs/front.status
for k in press_bar press_db curl_bar curl_db hammer raise upright shrug; do [ -f frames_look/tech_${k}_M04/f00_000.png ] && continue; w; "$B" -b -P press_look_render.py -- tech_$k M04 0 > plan/runs/render_front_$k.log 2>&1; echo done $k >> plan/runs/front.status; done
echo ALLDONE >> plan/runs/front.status
