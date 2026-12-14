#!/bin/bash
cd "$(dirname "$0")"
bash tests/runp.sh tests/a5_press.py >/dev/null 2>&1; echo done a5 >> plan/runs/a5chk.status
bash tests/runp.sh tests/step6.py >/dev/null 2>&1; cp plan/runs/step6.log plan/runs/step6_bar_a5.log; echo done step6 >> plan/runs/a5chk.status
bash tests/runp.sh tests/step6.py --db >/dev/null 2>&1; echo done step6db >> plan/runs/a5chk.status
bash tests/runp.sh tests/a4_curve.py >/dev/null 2>&1; echo done a4 >> plan/runs/a5chk.status
bash tests/runp.sh tests/g5_rules.py --rebase >/dev/null 2>&1; echo done g5 >> plan/runs/a5chk.status
for t in step11 t2_checks new_lift load_balance; do bash tests/runp.sh tests/$t.py >/dev/null 2>&1; echo done $t >> plan/runs/a5chk.status; done
echo ALLDONE >> plan/runs/a5chk.status
