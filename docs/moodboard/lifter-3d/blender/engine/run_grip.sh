#!/bin/bash
# engine/run_grip.sh (round 5 G5): solve, then render the grip page frames, one Blender at a time. today: 45 only (90 = frames_look/tech_<k>_M04); hand and fore: 90 and 45. Status in plan/runs/grip.status
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
w; "$B" -b -P grip_solve.py > plan/runs/grip_solve.log 2>&1; echo done solve >> plan/runs/grip.status
for k in press_bar curl_bar hammer raise; do
  w; "$B" -b -P grip_render.py -- gl_today_$k M04 45 > plan/runs/render_gl_today_$k.log 2>&1; echo done today $k >> plan/runs/grip.status
  w; "$B" -b -P grip_render.py -- gl_hand_$k M04 90,45 > plan/runs/render_gl_hand_$k.log 2>&1; echo done hand $k >> plan/runs/grip.status
  w; "$B" -b -P grip_render.py -- gl_fore_$k M04 90,45 > plan/runs/render_gl_fore_$k.log 2>&1; echo done fore $k >> plan/runs/grip.status
done
echo ALLDONE >> plan/runs/grip.status
