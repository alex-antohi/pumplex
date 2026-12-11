#!/bin/bash
cd "$(dirname "$0")/.."
for t in step11 press_lean load_balance lb1 lb3; do bash tests/runb.sh tests/$t.py; done
echo ALLDONE > plan/runs/foot.status
