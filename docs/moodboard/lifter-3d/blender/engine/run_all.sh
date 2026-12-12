#!/bin/bash
# engine/run_all.sh: step 0.5 in parallel, at most 4 Blender processes at once. One job per lift: solve (M04 + 4 extreme bodies, writes tracks/reach_<key>.json) then render its frames.
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"; mkdir -p logs
job() { l=$1; "$B" -b -P run_lifts.py -- $l > logs/solve_$l.log 2>&1
  if [ $l = upright ]; then keys="upright_safe upright_ref"; else keys=$l; fi
  for k in $keys; do "$B" -b -P lift_render.py -- $k > logs/render_$k.log 2>&1; done; echo "done $l"; }
export -f job; export B
printf '%s\n' press_db press_bar upright curl_bar curl_db hammer raise shrug front_raise | xargs -P 4 -I{} bash -c 'job {}'
