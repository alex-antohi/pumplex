# One-command phone check of the TEST app (com.alex.pumplex) on the owner's phone.
# It builds (optional), installs with -r, opens the profile and the head editor,
# takes screenshots, swipes the hair, and measures memory.
#
#   powershell -File tools/phone/check.ps1                 # install the last build, check
#   powershell -File tools/phone/check.ps1 -Build          # flutter build apk --debug first
#   powershell -File tools/phone/check.ps1 -Out docs/moodboard/head-editor -Name s2d
#
# Safety: only com.alex.pumplex. Never uninstalls, never clears data, never
# touches com.alex.gym_app.anca (the owner's real data).
# Taps are for a 1080 x 2340 px screen (360 x 780 dp at density 3) in the
# profile -> BODY editor. The new-character flow needs a character-less test app,
# so it is not driven here: widget tests cover its fit (test/app_test.dart).
param(
  [switch]$Build,
  [string]$Out = "build/phone",
  [string]$Name = "check",
  [string]$Device = "RZCW713YH4L"
)
$ErrorActionPreference = "Stop"
$pkg = "com.alex.pumplex"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

function Invoke-Adb { & $adb -s $Device @args }
function Wait-Ms($ms) { Start-Sleep -Milliseconds $ms }
function Save-Shot($label) {
  $file = Join-Path $Out "app_${Name}_$label.png"
  Invoke-Adb shell screencap -p /sdcard/pumplex_check.png | Out-Null
  Invoke-Adb pull /sdcard/pumplex_check.png $file | Out-Null
  Invoke-Adb shell rm /sdcard/pumplex_check.png | Out-Null
  Write-Output "shot  $file"
}
function Tap($x, $y, $ms = 700) { Invoke-Adb shell input tap $x $y | Out-Null; Wait-Ms $ms }
function Swipe($x1, $y1, $x2, $y2, $ms = 700) { Invoke-Adb shell input swipe $x1 $y1 $x2 $y2 250 | Out-Null; Wait-Ms $ms }
function Get-Memory($label) {
  $m = Invoke-Adb shell dumpsys meminfo $pkg
  $total = ($m | Select-String '^\s*TOTAL PSS:\s+(\d+)').Matches.Groups[1].Value
  if (-not $total) { $total = ($m | Select-String '^\s*TOTAL\s+(\d+)').Matches.Groups[1].Value }
  $gl = ($m | Select-String '^\s*Graphics:\s+(\d+)').Matches.Groups[1].Value   # GL + EGL mtrack
  Write-Output ("mem   {0,-8} total {1,6} MB   graphics {2,5} MB" -f $label, [int]($total / 1024), [int]($gl / 1024))
}

if (-not ((& $adb devices) -match "^$Device\s+device")) { throw "Phone $Device is not connected (adb devices). Plug it in, File transfer, allow USB debugging." }
New-Item -ItemType Directory -Force $Out | Out-Null
Invoke-Adb shell svc power stayon usb | Out-Null
Invoke-Adb shell input keyevent KEYCODE_WAKEUP | Out-Null

if ($Build) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  flutter build apk --debug | Select-Object -Last 1
  Write-Output "build $([int]$sw.Elapsed.TotalSeconds) s"
}
Invoke-Adb install -r build/app/outputs/flutter-apk/app-debug.apk | Select-Object -Last 1

Invoke-Adb shell am force-stop $pkg | Out-Null
Invoke-Adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 | Out-Null
Wait-Ms 6000
Save-Shot "start"
Get-Memory "start"

Tap 450 212 1500          # XP bar -> profile, BODY tab
Save-Shot "body"
Tap 537 1010 1200         # the lifter's head -> head editor (whole view)
Save-Shot "whole"
Tap 535 1110 900          # hair ring -> hair view
Swipe 800 1400 300 1400   # <- next style
Swipe 540 1600 540 1100   # ^ next colour
Save-Shot "hair"
Tap 465 1275 900          # face -> skin view
Swipe 800 1400 300 1400
Save-Shot "skin"
for ($i = 0; $i -lt 6; $i++) { Swipe 800 1400 300 1400 400 }
Get-Memory "swipes"
Write-Output "done  read the shots: card inside the screen, shadow visible, nothing clipped or overlapping"
