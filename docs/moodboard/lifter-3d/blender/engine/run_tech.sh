#!/bin/bash
# engine/run_tech.sh (G9, fix round): solve (tech_solve.py), then render SIDE (90) and FRONT (0: the front of the lifter, checked on pixels; 180 is the back) of every job, one Blender at a time. Jobs: all (default) or "side-extra": only the EXTRA bodies. Status in plan/runs/tech.status
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
rm -f plan/runs/tech.status
w; "$B" -b -P tech_solve.py > plan/runs/tech_solve.log 2>&1; echo done tech_solve >> plan/runs/tech.status
for f in tracks_look/tech_*_*.json; do k=$(basename $f .json); b=${k##*_}; j=${k%_*}; case "$b" in M04|F00|M44|M00|F44|F04|F40) ;; *) continue;; esac
  a=90,0; [ "$b" != "M04" ] && a=90
  w; rm -rf frames_look/${j}_$b; "$B" -b -P press_look_render.py -- ${j} $b $a > plan/runs/render_${j}_$b.log 2>&1; echo done $j $b >> plan/runs/tech.status; done
echo ALLDONE >> plan/runs/tech.status
