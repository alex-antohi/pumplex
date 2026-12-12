#!/bin/bash
# engine/run_press_look.sh: renders the press look jobs for M04, ONE Blender process at a time (bar / db_new x NONE, SMALL, MORE).
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"; mkdir -p logs
for v in bar bar_small bar_more db_new db_new_small db_new_more; do "$B" -b -P press_look_render.py -- $v M04 > logs/look_${v}_M04.log 2>&1; echo done $v M04; done
