# pilot/identity_m04.ps1: re-build M04 through the chain and compare with today's lifter_base4 (meshes, joints) and, with -Pixels, the 0 / 45 degree renders. Prints "IDENTITY M04 PASS|FAIL ...".  Run: powershell -File pilot/identity_m04.ps1 [-Pixels]
param([switch]$Pixels)
$B = Split-Path -Parent $PSScriptRoot; Set-Location $B
$b = "$env:LOCALAPPDATA\Programs\Blender\blender-5.3.1-windows-x64\blender.exe"
powershell -NoProfile -File pilot/build_body.ps1 -Body M04 2>&1 | Select-String 'failed|^done'
$r = & $b -b -P pilot/compare_blends.py -- lifter_base4.blend pilot/M04/lifter_base4_M04.blend 2>&1 | Select-String 'CMP (objects|RESULT|DIFF)'
$r | ForEach-Object { "$_" }
$same = $true; foreach ($p in @(@('lifter_base4_joints.json', 'lifter_base4_M04_joints.json'), @('lifter_base3_joints.json', 'lifter_base3_M04_joints.json'))) { if ((Get-Content $p[0] -Raw) -ne (Get-Content "pilot/M04/$($p[1])" -Raw)) { $same = $false } }
$px = 'n/a'
if ($Pixels) {
  $P = (Get-Location).Path; Remove-Item -Recurse -Force pilot/M04/render_today, pilot/M04/render_pilot -ErrorAction SilentlyContinue
  & $b -b -P pilot/render_body.py -- "$P\lifter_base4.blend" "$P\pilot\M04\render_today" 0,45 | Out-Null; & $b -b -P pilot/render_body.py -- "$P\pilot\M04\lifter_base4_M04.blend" "$P\pilot\M04\render_pilot" 0,45 | Out-Null
  $px = (node pilot/png_diff.mjs (Resolve-Path ..\..\..\..).Path pilot/M04/render_today pilot/M04/render_pilot | Select-String 'TOTAL') -replace '.*TOTAL ', ''
  Remove-Item -Recurse -Force pilot/M04/render_today, pilot/M04/render_pilot
}
$ok = ($r -match 'IDENTICAL') -and $same -and ($px -eq 'n/a' -or $px -eq '0')
"IDENTITY M04 $(if ($ok) { 'PASS' } else { 'FAIL' }): meshes $((($r -match 'IDENTICAL') -ne $null)), joints json same $same, differing px $px"
