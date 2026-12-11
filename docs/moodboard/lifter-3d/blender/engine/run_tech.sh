#!/bin/bash
# engine/run_tech.sh (G9): run_lifts checks, solve the 10 lifts on M04, render side view (90) only, one Blender at a time. Status in plan/runs/tech.status
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
w; "$B" -b -P run_lifts.py > plan/runs/run_lifts.log 2>&1; echo done run_lifts >> plan/runs/tech.status
w; "$B" -b -P tech_solve.py > plan/runs/tech_solve.log 2>&1; echo done tech_solve >> plan/runs/tech.status
for k in press_bar press_db curl_bar curl_db hammer raise front_raise upright_safe upright_ref shrug; do w; "$B" -b -P press_look_render.py -- tech_$k M04 90 > plan/runs/render_tech_$k.log 2>&1; echo done $k >> plan/runs/tech.status; done
echo ALLDONE >> plan/runs/tech.status
