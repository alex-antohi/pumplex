#!/bin/bash
# engine/run_press_look.sh: renders the 15 press look jobs, 4 Blender processes at once.
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"; mkdir -p logs
export B
for v in bar db_new db_old; do for b in M04 F00 M44 M00 F44; do echo "$v $b"; done; done | xargs -P 4 -L 1 bash -c '"$B" -b -P press_look_render.py -- $0 $1 > logs/look_$0_$1.log 2>&1; echo done $0 $1'
