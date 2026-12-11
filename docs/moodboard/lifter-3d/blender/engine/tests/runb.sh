#!/bin/bash
# engine/tests/runb.sh <script.py> [args]: waits until no other Blender runs, then runs the script headless. Log: plan/runs/<script>.log
E="$(cd "$(dirname "$0")/.." && pwd)"; S="$1"; shift
while tasklist 2>/dev/null | grep -qi '^blender.exe'; do sleep 4; done
"$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" -b -P "$E/$S" -- "$@" > "$E/plan/runs/$(basename ${S%.py}).log" 2>&1
echo finished $S
