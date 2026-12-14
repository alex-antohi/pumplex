# pilot/check_bodies/build_check.ps1: COPY of pilot/build_body.ps1 for the check bodies M22 / F22 (every Blender step goes through run_with_bodies.py; adds step 12 shape report and step 13 frames).
# pilot/build_body.ps1: the whole chain for ONE body -> pilot/<Body>/lifter_base4_<Body>.blend (+ _joints.json), and the base3 files next to it. Never writes into blender/ (today's files stay).
# Run: powershell -File pilot/build_body.ps1 -Body M04            (-DryRun: only the 4 node dumps, no Blender; -Out <dir> to change the folder)
# One Blender process at a time (the steps run one after the other). Every step's output goes to <dir>/build_log.txt; the script stops at the first "Error|Traceback".
# Chain (what made lifter_base3 / lifter_base4 of M04):
#   1  node dump_art.mjs / dump_torso.mjs / dump_arms.mjs / dump_legs.mjs   -> art.json, torso_art.json, arms_art.json, legs_art.json      (the body's 2D front art, from assets/body/parts-new)
#   2  make_head.py   --shade=lightdetail                                    -> M04_head_lightdetail.blend
#   3  make_torso.py  --shade=drawn                                          -> torso.blend + torso_joints.json (neck socket for make_lifter)
#   4  make_legs.py   --length=16 --shade=lightdetail                        -> legs_L16_lightdetail.blend (only its shorts are used: step 5)
#   5  dump_shorts.py --in=<step 4>                                          -> shorts_cells.json (keeps the hidden belly neck inside the shorts)
#   6  make_torso.py  --shade=lightdetail --split=B --cut=25                 -> torso_lightdetail_splitB25.blend + torso_split_B25.json   (owner choice: torso split B25)
#   7  make_arms.py   --shade=lightdetail --upper=4 --fore=2                 -> arms_U4_F2_lightdetail.blend + arms_joints_U4_F2.json     (owner choice: arms +4 / +2)
#   8  legs2/make_legs2.py --variant=C                                       -> legs2_C.blend + joints_C.json                              (owner choice: legs C, hips +-12.5)
#   9  make_lifter.py --shade=lightdetail --length=16 --arms=U4_F2 --split=B25 --dir=<dir> -> lifter_lightdetail_L16_U4_F2_splitB25.blend (= lifter_base2.blend)
#  10  pilot/make_base3.py                                                   -> lifter_base3_<Body>.blend + lifter_base3_<Body>_joints.json (base2 with the legs C swapped in)
#  11  traps/build_base4.py --body --dir                                     -> lifter_base4_<Body>.blend + lifter_base4_<Body>_joints.json (traps + shoulder blades cut from the chest)
param([string]$Body = 'M04', [string]$Variant = 'FLAT', [string]$Out = '', [switch]$DryRun, [string]$Shoe = '', [string]$Steps = '')   # -Variant FLAT|MEDIUM|ROUND (k 0.45 / 0.70 / 0.95; M04 ignores it); -Shoe = shoe length scale of the wide bodies (doc: 23 % longer, not the skeleton's 46 %)
$ErrorActionPreference = 'Continue'
$Pilot = Split-Path -Parent $PSScriptRoot; $B = Split-Path -Parent $Pilot     # .../lifter-3d/blender
$WT = (Resolve-Path (Join-Path $B '..\..\..\..')).Path           # worktree root
$Dir = if ($Body -eq 'M04') { $Body } else { "${Body}_$Variant" }
if (-not $Out) { $Out = Join-Path $Pilot $Dir }
$Cut = 25; if ($Body -ne 'M04') { $Cut = [int](node -e "console.log(require(process.argv[1]).metrics.cut_row)" (Join-Path $B "engine\skeletons\$Body.json")) }
$V = "--shape=$Variant"
$L2 = if ($Body -ne 'M04') { @('--legs2=C') } else { @() }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$blender = "$env:LOCALAPPDATA\Programs\Blender\blender-5.3.1-windows-x64\blender.exe"
$log = Join-Path $Out 'build_log.txt'; Set-Content $log "build_body $Body $(Get-Date -Format s)"
function Step($name, [scriptblock]$run) {
  if ($Steps -and (($Steps -split ",") -notcontains ($name -split " ")[0])) { "-- skip $name" | Out-Host; return }      # -Steps 8,5,9,10,11 = only those steps (the dumps and torso / head / arms stay as built)
  $t = Get-Date; "== $name" | Tee-Object -Append $log | Out-Host
  $o = & $run 2>&1 | ForEach-Object { "$_" }
  $o | Add-Content $log
  if ($o -match 'Error|Traceback|Exception') { $o | Select-String 'Error|Traceback|Exception' | Select-Object -First 5 | Out-Host; throw "step failed: $name (see $log)" }
  ($o | Select-Object -Last 3) | Out-Host; "   $([int]((Get-Date) - $t).TotalSeconds) s" | Out-Host
}
function Blend($script, $extra) { while (Get-Process blender -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 10 }; & $blender -b -P (Join-Path $PSScriptRoot "run_with_bodies.py") -- (Join-Path $B $script) @extra }
$WTf = $WT -replace '\\', '/'
node (Join-Path $PSScriptRoot "measure_check.mjs") $WTf
Step '1 dump_art'    { node (Join-Path $B 'dump_art.mjs')    $WTf "--body=$Body" "--out=$Out" }
Step '1 dump_torso'  { node (Join-Path $B 'dump_torso.mjs')  $WTf "--body=$Body" "--out=$Out" }
Step '1 dump_arms'   { node (Join-Path $B 'dump_arms.mjs')   $WTf "--body=$Body" "--out=$Out" }
Step '1 dump_legs'   { node (Join-Path $B 'dump_legs.mjs')   $WTf "--body=$Body" "--out=$Out" }
if ($DryRun) { "dry run done: $Out"; exit 0 }
Step '2 make_head'   { Blend 'make_head.py'  @('--shade=lightdetail', "--body=$Body", "--out=$Out", $V) }
Step '3 make_torso (drawn: torso_joints.json)' { Blend 'make_torso.py' @('--shade=drawn', "--body=$Body", "--out=$Out", $V) }
if ($Body -eq 'M04') { Step '4 make_legs L16 (M04: its shorts give shorts_cells.json)' { Blend 'make_legs.py' @('--length=16', '--shade=lightdetail', "--body=$Body", "--out=$Out") } }
Step '8 make_legs2 C' { Blend 'legs2\make_legs2.py' (@('--variant=C', "--body=$Body", "--out=$Out", $V) + $(if ($Shoe) { @("--shoe=$Shoe") } else { @() })) }
$ShortsBlend = if ($Body -eq 'M04') { "$Out\legs_L16_lightdetail.blend" } else { "$Out\legs2_C.blend" }      # the neck hides in the shorts that are really built (legs C for the pilot bodies)
Step '5 dump_shorts' { Blend 'dump_shorts.py' @("--body=$Body", "--in=$ShortsBlend", "--out=$Out") }
Step '6 make_torso split B25' { Blend 'make_torso.py' @('--shade=lightdetail', '--split=B', "--cut=$Cut", "--body=$Body", "--out=$Out", $V) }
Step '7 make_arms U4_F2' { Blend 'make_arms.py' @('--shade=lightdetail', '--upper=4', '--fore=2', "--body=$Body", "--out=$Out", $V) }
Step '9 make_lifter base2' { Blend 'make_lifter.py' (@('--shade=lightdetail', '--length=16', '--arms=U4_F2', "--split=B$Cut", "--body=$Body", "--dir=$Out", $V) + $L2) }
Step '10 make_base3' { Blend 'pilot\make_base3.py' @("--body=$Body", "--dir=$Out", "--cut=$Cut") }
Step '11 build_base4' { Blend 'traps\build_base4.py' @("--body=$Body", "--dir=$Out") }
Step "12 shape_report" { Blend "pilot\shape_report.py" @($Out, $Body, $Variant) }
Step "13 frames 0,90" { Blend "pilot\render_body.py" @("$Out\lifter_base4_$Body.blend", (Join-Path $Pilot "frames\$Dir"), "0,90") }
"done: $Out\lifter_base4_$Body.blend"
