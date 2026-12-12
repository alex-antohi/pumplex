#!/bin/bash
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
"$B" -b -P tests/step11.py > plan/runs/step11.log 2>&1; echo step11 done
"$B" -b -P tests/press_lean.py > plan/runs/press_lean.log 2>&1; echo press_lean done
