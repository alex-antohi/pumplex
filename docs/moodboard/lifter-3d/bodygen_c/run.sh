# fit -> Blender mesh -> renders. Run from anywhere: bash run.sh
cd "$(dirname "$0")"
UV="$LOCALAPPDATA/Microsoft/WinGet/Links/uv.exe"
B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
C=M40_h3_e000,F44_h3_e000
set -e
"$UV" run --with numpy --with scipy --with scikit-image python -B fit.py
"$B" -b -P blend.py -- $C | grep -E '^BLEND|Error|Trace'
"$B" -b -P render.py -- $C | grep -E '^RENDER|^RUN|Error:|Trace'
