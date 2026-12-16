# Release-candidate (RC) build for the train pipeline (docs/pipeline/README.md).
# Only the orchestrator runs it. It builds the upload-key arm64 release of the
# checkout it runs in, installs it on the OPPO with `adb install -r`, tags the
# commit, and takes one screenshot.
#
#   powershell -File tools/phone/rc.ps1 -Train B
#   powershell -File tools/phone/rc.ps1 -Train B -Release   # free the phone lock after the owner's verdict
#
# Safety: only com.alex.pumplex. Never uninstalls, never clears data. If the
# phone is locked by another train, it stops. Build numbers come from one
# counter file and always go up (versionCode = build number + 2000).
param(
  [Parameter(Mandatory = $true)][string]$Train,
  [string]$Device = "LRV4L7TSW8T4BECU",
  [switch]$Release
)
$ErrorActionPreference = "Stop"
$pkg = "com.alex.pumplex"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$shared = "C:\Users\Alex\sources\repos"
$lock = Join-Path $shared "pumplex-phone.lock"
$counter = Join-Path $shared "pumplex-build-number.txt"
$mainKey = Join-Path $shared "pumplex\android\key.properties"
Set-Location $root

if ($Release) {
  if (Test-Path $lock) {
    $holder = (Get-Content $lock -Raw).Trim()
    if ($holder -ne $Train) { throw "The phone lock is held by train '$holder', not '$Train'." }
    Remove-Item $lock
  }
  Write-Output "phone free"
  exit 0
}

if (Test-Path $lock) {
  $holder = (Get-Content $lock -Raw).Trim()
  if ($holder -ne $Train) { throw "The phone is held by train '$holder'. Wait for its verdict." }
}
Set-Content -Path $lock -Value $Train -NoNewline

# Next build number: above the counter and above what the phone has now.
$last = 0
if (Test-Path $counter) { $last = [int](Get-Content $counter -Raw).Trim() }
$code = & $adb -s $Device shell dumpsys package $pkg | Select-String 'versionCode=(\d+)' | Select-Object -First 1
if ($code) { $onPhone = [int]$code.Matches.Groups[1].Value - 2000; if ($onPhone -gt $last) { $last = $onPhone } }
$build = $last + 1

# The upload key: a new worktree has no key.properties (gitignored).
$key = Join-Path $root "android\key.properties"
$copied = $false
if (-not (Test-Path $key)) { Copy-Item $mainKey $key; $copied = $true }
try {
  flutter build apk --release --split-per-abi --target-platform android-arm64 --build-number $build
  if ($LASTEXITCODE -ne 0) { throw "flutter build failed" }
} finally {
  if ($copied) { Remove-Item $key }
}
Set-Content -Path $counter -Value $build -NoNewline

$apk = Join-Path $root "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
& $adb -s $Device install -r $apk
if ($LASTEXITCODE -ne 0) { throw "adb install failed. Never uninstall to fix it." }

$sha = (git rev-parse --short HEAD).Trim()
git tag -f "rc-$Train-$build" | Out-Null

$out = Join-Path $root "build\pipeline"
New-Item -ItemType Directory -Force $out | Out-Null
& $adb -s $Device shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 | Out-Null
Start-Sleep -Seconds 3
$file = Join-Path $out "rc-$Train-$build.png"
& $adb -s $Device shell screencap -p /sdcard/pumplex_rc.png | Out-Null
& $adb -s $Device pull /sdcard/pumplex_rc.png $file | Out-Null
& $adb -s $Device shell rm /sdcard/pumplex_rc.png | Out-Null

Write-Output "RC train $Train build $build (versionCode $($build + 2000)) at $sha is on $Device. Shot: $file"
