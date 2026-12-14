#!/bin/bash
cd "$(dirname "$0")/.."
bash tests/runb.sh tests/step6_nobal.py; cp plan/runs/step6_nobal.log plan/runs/step6_nobal_bar.log
bash tests/runb.sh tests/step6_nobal.py --db; cp plan/runs/step6_nobal.log plan/runs/step6_nobal_db.log
echo done > plan/runs/nb.status
