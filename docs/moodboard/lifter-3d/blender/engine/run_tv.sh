#!/bin/bash
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
for k in press_bar press_db; do w; "$B" -b -P press_look_render.py -- tech_$k M04 180,135 > plan/runs/render_tv_$k.log 2>&1; echo done $k >> plan/runs/tv.status; done
echo ALLDONE >> plan/runs/tv.status
