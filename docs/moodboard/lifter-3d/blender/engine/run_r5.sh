#!/bin/bash
cd "$(dirname "$0")"
for t in step11 g5_rules t2_checks new_lift load_balance step6 g1_hand g2_art g4_handle; do bash tests/runb.sh tests/$t.py >/dev/null 2>&1; echo done $t >> plan/runs/r5.status; done
bash tests/runb.sh tests/tracks_hash.py r5 >/dev/null 2>&1; echo done hash >> plan/runs/r5.status; echo ALLDONE >> plan/runs/r5.status
