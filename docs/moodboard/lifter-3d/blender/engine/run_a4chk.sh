#!/bin/bash
cd "$(dirname "$0")"
for t in step6 step11 t2_checks new_lift load_balance g5_rules; do bash tests/runp.sh tests/$t.py >/dev/null 2>&1; echo done $t >> plan/runs/a4chk.status; done
echo ALLDONE >> plan/runs/a4chk.status
