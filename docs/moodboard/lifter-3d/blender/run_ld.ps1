$b="$env:LOCALAPPDATA\Programs\Blender\blender-5.3.1-windows-x64\blender.exe"
foreach($l in 16,8,0){ $t=Get-Date; & $b -b -P make_lifter.py -- --shade=lightdetail --length=$l 2>&1 | Select-String "Error|Traceback|Shift"; & $b -b -P render_lifter.py -- --shade=lightdetail --length=$l 2>&1 | Select-String "^LIGHT|CHECK render|Error|Traceback"; "done L$l $([int]((Get-Date)-$t).TotalSeconds)s" }
