#!/bin/bash
cd "$(dirname "$0")/.."
bash tests/runb.sh tests/step11.py
cp plan/runs/lb0.json /tmp/lb0_old.json 2>/dev/null
bash tests/runb.sh tests/regen_ref.py
bash tests/runb.sh tests/load_balance.py
echo ALLDONE > plan/runs/final.status
