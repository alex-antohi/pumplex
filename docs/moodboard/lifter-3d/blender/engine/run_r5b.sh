#!/bin/bash
cd "$(dirname "$0")"
bash tests/runb.sh tests/g5_rules.py --rebase >/dev/null 2>&1; echo done g5_rebase >> plan/runs/r5b.status
cp plan/runs/g5_rules.log plan/runs/g5_rules_rebase.log
bash tests/runb.sh tests/g5_rules.py >/dev/null 2>&1; echo done g5_check >> plan/runs/r5b.status
bash tests/runb.sh tests/step6.py --db >/dev/null 2>&1; echo done step6db >> plan/runs/r5b.status
bash run_tech.sh; echo ALLDONE >> plan/runs/r5b.status
