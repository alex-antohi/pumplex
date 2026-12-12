#!/bin/bash
# renders the press balance variants, M04, side view only, one Blender at a time
cd "$(dirname "$0")"
for v in bal_half bal_close bal_spine bal_plank bal_banana; do
  while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 4; done
  "$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" -b -P press_look_render.py -- $v M04 90 > plan/runs/render_$v.log 2>&1
  echo done $v >> plan/runs/render_bal.status
done
echo ALLDONE >> plan/runs/render_bal.status
