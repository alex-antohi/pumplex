#!/bin/bash
cd "$(dirname "$0")/.."
bash tests/runb.sh tests/new_lift.py; cp plan/runs/new_lift.log plan/runs/new_lift_a.log
bash tests/runb.sh tests/g5_rules.py; cp plan/runs/g5_rules.log plan/runs/g5_rules_a.log
echo done > plan/runs/g8.status
