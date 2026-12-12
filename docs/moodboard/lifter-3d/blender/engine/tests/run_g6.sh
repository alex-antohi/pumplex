#!/bin/bash
cd "$(dirname "$0")/.."
for t in step11 t2_checks load_balance; do bash tests/runb.sh tests/$t.py; done
bash tests/runb.sh tests/step6.py; cp plan/runs/step6.log plan/runs/step6_bar.log 2>/dev/null
bash tests/runb.sh tests/step6.py --db; cp plan/runs/step6.log plan/runs/step6_db.log 2>/dev/null
echo ALLDONE > plan/runs/g6.status
