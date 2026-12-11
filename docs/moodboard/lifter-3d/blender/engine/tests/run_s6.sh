#!/bin/bash
cd "$(dirname "$0")/.."
bash tests/runb.sh tests/step6.py; cp plan/runs/step6.log plan/runs/step6_bar.log
bash tests/runb.sh tests/step6.py --db; cp plan/runs/step6.log plan/runs/step6_db.log
echo done > plan/runs/s6.status
