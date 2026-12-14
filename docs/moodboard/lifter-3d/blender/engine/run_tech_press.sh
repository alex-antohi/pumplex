#!/bin/bash
# engine/run_tech_press.sh: re-solve and re-render ONLY press_bar and press_db (lockout stack round): M04 side + front, the BODY-switch bodies side only. One Blender at a time. Status plan/runs/techp.status
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
w() { while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 0.3; done; }
rm -f plan/runs/techp.status
w; "$B" -b -P tech_solve.py -- press_bar press_db > plan/runs/tech_solve_press.log 2>&1; echo done tech_solve >> plan/runs/techp.status
for k in press_bar_M04 press_bar_F00 press_db_M04 press_db_M00 press_db_F44; do j=${k%_*}; b=${k##*_}; a=90; [ "$b" = M04 ] && a=90,0
  w; rm -rf frames_look/tech_${j}_$b; "$B" -b -P press_look_render.py -- tech_$j $b $a > plan/runs/render_p_${j}_$b.log 2>&1; echo done $j $b >> plan/runs/techp.status; done
echo ALLDONE >> plan/runs/techp.status
