#!/bin/bash
# engine/tests/runp.sh <script.py> [args]: runs a numpy-only test with Blender's bundled python.exe (no Blender process). Log: plan/runs/<script>.log
E="$(cd "$(dirname "$0")/.." && pwd)"; S="$1"; shift; PY="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/5.3/python/bin/python.exe"
"$PY" "$E/$S" "$@" > "$E/plan/runs/$(basename ${S%.py}).log" 2>&1; echo finished $S
