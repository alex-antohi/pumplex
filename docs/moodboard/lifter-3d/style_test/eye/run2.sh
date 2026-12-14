#!/bin/bash
# usage: run1.sh OPT M1 PDIR
cd "$(dirname "$0")"; B="$LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe"
tasklist | grep -i blender && { echo BLENDER RUNNING; exit 1; }
uv run --with numpy --with scipy python build_eye2.py $1 | tail -1
"$B" -b -P render_eye2.py -- $1 $2 $3 2>&1 | grep RENDERED
rm -f frames/$1/_raw_pass.png
cd ../..; uv run --with pillow python -c "
from PIL import Image
a=[Image.open(p).convert('RGBA').resize((320,320),Image.NEAREST) for p in ['blender/pilot/frames/$3/stand_000.png','style_test/eye/frames/$1/stand_000.png','blender/pilot/frames/$3/stand_090.png','style_test/eye/frames/$1/stand_090.png']]
s=Image.new('RGBA',(1280,320),'white')
for i,im in enumerate(a): s.paste(im,(i*320,0),im)
s.save('style_test/eye/work/cmp2_$1.png')"
