#!/bin/bash
# engine/run_press_hips.sh: the hips variants, M04, SIDE view (90) only, one Blender process at a time.
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
for v in bar_more_hs bar_more_hm db_new_more_hs db_new_more_hm; do "$B" -b -P press_look_render.py -- $v M04 90 > logs/look_${v}_M04.log 2>&1; echo done $v; done
