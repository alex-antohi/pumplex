#!/bin/bash
# plan/load_balance/run.sh <script.py> [args]: waits until no other Blender runs, then runs the script headless (numbers only). Log: plan/load_balance/<script>.log
D="$(cd "$(dirname "$0")" && pwd)"; S="$1"; shift
while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 4; done
"$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" -b -P "$D/$S" -- "$@" 2>&1 | grep -v '^Blender \|^$' | tee "$D/${S%.py}.log"
