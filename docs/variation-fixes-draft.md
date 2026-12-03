# Variation fixes: paper draft of all 147 cards

Date: 3 Dec 2026. Written by 4 agents from docs/variation-fixes-plan.md BEFORE the pre-apply review. The review's settled rules (S1-S4) and the owner answers win over this draft. Use it as a start for the build, not as the truth.

# Projected cards, part 1 (12 cards)

Name order used: side, position/angle, grip, tool, type, base (e.g. "Alternating Seated Dumbbell Shoulder Press"). See Doubts.

## Bench Press
tools ranked: Barbell, Dumbbell, Smith Machine, EZ Bar
axes: angle: Flat / Incline / Decline (Barbell, Dumbbell, Smith Machine); grip width: Medium Grip / Wide Grip / Close Grip (Barbell, Smith Machine, EZ Bar); hand: Overhand / Neutral Grip (Dumbbell); side: Two Arms / One Arm (Dumbbell); type: Regular / Squeeze (Dumbbell); load: Plain / Bands / Chains (Barbell)
- Barbell Bench Press | - | KEEP [NORMAL for Barbell]
- Dumbbell Bench Press | - | KEEP [NORMAL for Dumbbell]
- Smith Machine Bench Press | - | KEEP [NORMAL for Smith Machine]
- Close-Grip EZ Bar Bench Press | width=Close Grip | KEEP [NORMAL for EZ Bar] ?? EZ Bar has no other variant; its normal carries a non-default width
- Dumbbell Squeeze Bench Press | type=Squeeze | KEEP
- Decline Dumbbell Bench Press | angle=Decline | KEEP
- Incline Dumbbell Bench Press | angle=Incline | KEEP
- One-Arm Dumbbell Bench Press | side=One Arm | KEEP (owner: kept)
- One-Arm Incline Dumbbell Bench Press | side=One Arm, angle=Incline | KEEP (owner: kept)
- Neutral-Grip Dumbbell Bench Press | hand=Neutral Grip | KEEP
- Incline Neutral-Grip Dumbbell Bench Press | angle=Incline, hand=Neutral Grip | RENAME from "Hammer Grip Incline DB Bench Press"
- Incline Dumbbell Squeeze Bench Press | angle=Incline, type=Squeeze | KEEP
- Wide-Grip Barbell Bench Press | width=Wide Grip | KEEP
- Close-Grip Barbell Bench Press | width=Close Grip | KEEP
- Incline Barbell Bench Press | angle=Incline | KEEP
- Decline Barbell Bench Press | angle=Decline | KEEP
- Incline Wide-Grip Barbell Bench Press | angle=Incline, width=Wide Grip | KEEP
- Decline Wide-Grip Barbell Bench Press | angle=Decline, width=Wide Grip | KEEP
- Incline Close-Grip Barbell Bench Press | angle=Incline, width=Close Grip | KEEP
- Decline Close-Grip Barbell Bench Press | angle=Decline, width=Close Grip | KEEP
- Barbell Bench Press with Bands | load=Bands | KEEP (axes bands -> Load chip)
- Barbell Bench Press with Chains | load=Chains | KEEP (axes chains -> Load chip)
- Wide-Grip Smith Machine Bench Press | width=Wide Grip | KEEP
- Close-Grip Smith Machine Bench Press | width=Close Grip | KEEP
- Incline Smith Machine Bench Press | angle=Incline | KEEP
- Decline Smith Machine Bench Press | angle=Decline | KEEP
- Incline Wide-Grip Smith Machine Bench Press | angle=Incline, width=Wide Grip | KEEP
- Incline Close-Grip Smith Machine Bench Press | angle=Incline, width=Close Grip | KEEP
- removed: none

## Squat
tools ranked: Barbell, Dumbbell, Smith Machine, Bodyweight, Bands
axes: stance: Shoulder Width / Wide Stance / Narrow Stance (Barbell, Smith Machine); Shoulder Width / Wide Stance (Bodyweight, Dumbbell); load: Plain / Bands / Chains (Barbell). Bands: no axis (hidden).
- Barbell Squat | - | KEEP [NORMAL for Barbell]
- Dumbbell Squat | - | KEEP [NORMAL for Dumbbell]
- Smith Machine Squat | - | KEEP [NORMAL for Smith Machine]
- Squat | - | KEEP [NORMAL for Bodyweight]
- Band Squat | - | KEEP [NORMAL for Bands]
- Wide Stance Squat | stance=Wide Stance | KEEP
- Dumbbell Sumo Squat | stance=Wide Stance | KEEP (gym name is its own base)
- Wide Stance Barbell Squat | stance=Wide Stance | KEEP
- Narrow Stance Barbell Squat | stance=Narrow Stance | KEEP
- Wide Stance Smith Machine Squat | stance=Wide Stance | KEEP
- Narrow Stance Smith Machine Squat | stance=Narrow Stance | KEEP
- Barbell Squat with Bands | load=Bands | KEEP
- Barbell Squat with Chains | load=Chains | KEEP
- removed: none

## Shoulder Press
tools ranked: Barbell, Dumbbell, Machine, Smith Machine, Cable, Kettlebell, Bands
axes: position: Barbell Standing/Seated; Dumbbell Seated/Standing; Cable Standing/Seated; Kettlebell Standing/Seated; Machine, Smith Machine, Bands hidden (one value). side: Dumbbell Two Arms/One Arm/Alternating; Kettlebell Two Arms/One Arm/Alternating; Cable Two Arms/Alternating. hand: Overhand/Neutral Grip (Dumbbell)
- Barbell Shoulder Press | position=Standing | RENAME from "Standing Military Press" [NORMAL for Barbell]
- Seated Barbell Shoulder Press | position=Seated | KEEP ?? R4 position whitelist only lists dumbbell press
- Seated Dumbbell Shoulder Press | - | KEEP [NORMAL for Dumbbell]
- Standing Dumbbell Shoulder Press | position=Standing | KEEP
- One-Arm Dumbbell Shoulder Press | side=One Arm | KEEP
- Alternating Seated Dumbbell Shoulder Press | side=Alternating | KEEP (Seated is default, so name keeps no position word? written with it as in today's name) ?? name has "Seated" although it is default
- Alternating Standing Dumbbell Shoulder Press | side=Alternating, position=Standing | RENAME from "Standing Alternating Dumbbell Press"
- Neutral-Grip Dumbbell Shoulder Press | hand=Neutral Grip | RENAME from "Seated Neutral-Grip Dumbbell Shoulder Press"
- Standing Neutral-Grip Dumbbell Shoulder Press | position=Standing, hand=Neutral Grip | RENAME from "Standing Palms-In Dumbbell Press"
- Standing Neutral-Grip One-Arm Dumbbell Shoulder Press | position=Standing, hand=Neutral Grip, side=One Arm | RENAME from "Standing Palm-In One-Arm Dumbbell Press" ?? One-Arm placed after grip; side-first order would give "One-Arm Standing Neutral-Grip ..."
- Machine Shoulder Press | - | KEEP [NORMAL for Machine]
- Smith Machine Shoulder Press | - | KEEP [NORMAL for Smith Machine]
- Cable Shoulder Press | position=Standing | KEEP [NORMAL for Cable] ?? Standing assumed as default
- Seated Cable Shoulder Press | position=Seated | KEEP ?? R4 position whitelist
- Alternating Cable Shoulder Press | side=Alternating | KEEP
- Kettlebell Shoulder Press | position=Standing | KEEP [NORMAL for Kettlebell]
- Seated Kettlebell Shoulder Press | position=Seated | KEEP ?? R4 position whitelist; seated kettlebell press is rare
- One-Arm Kettlebell Shoulder Press | side=One Arm | KEEP
- Alternating Kettlebell Shoulder Press | side=Alternating | KEEP
- Band Shoulder Press | - | KEEP [NORMAL for Bands]
- removed: Plate-Loaded Shoulder Press -> ALIAS of "Machine Shoulder Press" (owner: merged into Machine)
- removed: Alternating Seated Dumbbell Shoulder Press (old name) -> see its kept line above

## Push-Up
tools ranked: Bodyweight, Rings
axes: grip width: Medium Grip / Wide Grip / Close Grip (Bodyweight); angle: Flat / Incline / Decline (Bodyweight, Rings); type: Full / Knee / Plyo / Archer / Pseudo Planche (Bodyweight); side: Two Arms / One Arm (Bodyweight). Rings: grip width, type, side hidden.
- Push-Up | - | KEEP [NORMAL for Bodyweight]
- Ring Push-Up | - | KEEP [NORMAL for Rings]
- Wide-Grip Push-Up | width=Wide Grip | KEEP ?? R4 grip width whitelist excludes push-up
- Close-Grip Push-Up | width=Close Grip | KEEP ?? R4 grip width whitelist excludes push-up
- Knee Push-Up | type=Knee | KEEP
- Plyo Push-Up | type=Plyo | KEEP
- Archer Push-Up | type=Archer | KEEP
- Pseudo Planche Push-Up | type=Pseudo Planche | KEEP
- Decline Push-Up | angle=Decline | KEEP
- Incline Push-Up | angle=Incline | KEEP
- One-Arm Push-Up | side=One Arm | KEEP
- Decline Ring Push-Up | angle=Decline | KEEP
- Wide-Grip Knee Push-Up | type=Knee, width=Wide Grip | KEEP ?? grip width
- Close-Grip Knee Push-Up | type=Knee, width=Close Grip | KEEP ?? grip width
- Incline Wide-Grip Push-Up | angle=Incline, width=Wide Grip | KEEP ?? grip width
- Decline Wide-Grip Push-Up | angle=Decline, width=Wide Grip | KEEP ?? grip width
- Incline Close-Grip Push-Up | angle=Incline, width=Close Grip | KEEP ?? grip width
- Decline Close-Grip Push-Up | angle=Decline, width=Close Grip | KEEP ?? grip width
- Incline Plyo Push-Up | angle=Incline, type=Plyo | KEEP
- One-Arm Incline Push-Up | side=One Arm, angle=Incline | KEEP
- removed: none

## Bicep Curl
tools ranked: EZ Bar, Dumbbell, Barbell, Cable, Machine, Bodyweight
axes: position: Dumbbell Standing/Seated/Incline Bench; Cable Standing/Lying; EZ Bar, Barbell, Machine hidden. grip width: Medium Grip / Wide Grip / Close Grip (EZ Bar, Barbell). side: Two Arms / One Arm / Alternating (Dumbbell); Two Arms / One Arm (Cable). type: Regular / Inverted (Bodyweight only: hidden). Angle axis removed (R5).
- EZ Bar Bicep Curl | - | KEEP [NORMAL for EZ Bar]
- Wide-Grip EZ Bar Bicep Curl | width=Wide Grip | KEEP
- Close-Grip EZ Bar Bicep Curl | width=Close Grip | KEEP
- Dumbbell Bicep Curl | - | KEEP [NORMAL for Dumbbell]
- Seated Dumbbell Bicep Curl | position=Seated | KEEP
- Incline Dumbbell Bicep Curl | position=Incline Bench | KEEP (angle axis -> position, R5) ?? name keeps "Incline", not "Incline Bench"
- One-Arm Dumbbell Bicep Curl | side=One Arm | KEEP
- Alternating Dumbbell Bicep Curl | side=Alternating | KEEP
- Alternating Seated Dumbbell Bicep Curl | side=Alternating, position=Seated | KEEP
- Alternating Incline Dumbbell Bicep Curl | side=Alternating, position=Incline Bench | RENAME from "Alternate Incline Dumbbell Curl"
- Barbell Bicep Curl | - | KEEP [NORMAL for Barbell]
- Wide-Grip Barbell Bicep Curl | width=Wide Grip | KEEP
- Close-Grip Barbell Bicep Curl | width=Close Grip | KEEP
- Cable Bicep Curl | - | KEEP [NORMAL for Cable]
- Lying Cable Bicep Curl | position=Lying | KEEP ?? Lying is not in R5 position list (Standing, Seated, Incline Bench)
- One-Arm Cable Bicep Curl | side=One Arm | KEEP
- Machine Bicep Curl | - | KEEP [NORMAL for Machine]
- Inverted Bicep Curl | type=Inverted | KEEP [NORMAL for Bodyweight] ?? only Bodyweight variant, has a non-default type; and Bodyweight is always lit
- removed: Towel Bicep Curl -> DELETE (owner: towels deleted)

## Bent-Over Row
tools ranked: Barbell, Dumbbell, Smith Machine, Kettlebell
axes: hand: Overhand / Reverse Grip (Barbell, Smith Machine); Overhand / Reverse Grip / Neutral Grip (Dumbbell). side: Two Arms / Alternating (Dumbbell, Kettlebell). type: Regular / Pendlay (Barbell).
- Barbell Bent-Over Row | - | KEEP [NORMAL for Barbell]
- Barbell Pendlay Row | type=Pendlay | KEEP (gym name is its own base)
- Reverse-Grip Barbell Bent-Over Row | hand=Reverse Grip | KEEP
- Dumbbell Bent-Over Row | - | KEEP [NORMAL for Dumbbell]
- Alternating Dumbbell Bent-Over Row | side=Alternating | KEEP
- Neutral-Grip Dumbbell Bent-Over Row | hand=Neutral Grip | KEEP
- Reverse-Grip Dumbbell Bent-Over Row | hand=Reverse Grip | KEEP
- Alternating Neutral-Grip Dumbbell Bent-Over Row | side=Alternating, hand=Neutral Grip | KEEP
- Smith Machine Bent-Over Row | - | KEEP [NORMAL for Smith Machine]
- Reverse-Grip Smith Machine Bent-Over Row | hand=Reverse Grip | KEEP
- Kettlebell Bent-Over Row | - | KEEP [NORMAL for Kettlebell]
- Alternating Kettlebell Bent-Over Row | side=Alternating | KEEP
- removed: none

## Romanian Deadlift
tools ranked: Barbell, Dumbbell, Smith Machine, Kettlebell, Bodyweight
axes: side: Two Legs / One Leg (Dumbbell, Kettlebell); Bodyweight: One Leg only (hidden). Barbell, Smith Machine: hidden. Type axis removed.
- Barbell Romanian Deadlift | - | KEEP [NORMAL for Barbell]
- Dumbbell Romanian Deadlift | - | KEEP [NORMAL for Dumbbell]
- One-Leg Dumbbell Romanian Deadlift | side=One Leg | RENAME from "Single-Leg Dumbbell Romanian Deadlift"
- Smith Machine Romanian Deadlift | - | KEEP [NORMAL for Smith Machine]
- Kettlebell Romanian Deadlift | - | KEEP [NORMAL for Kettlebell]
- One-Leg Kettlebell Romanian Deadlift | side=One Leg | RENAME from "Kettlebell One-Legged Deadlift" ?? gains "Romanian" in the name
- One-Leg Romanian Deadlift | side=One Leg | RENAME from "Single-Leg Romanian Deadlift" [NORMAL for Bodyweight] ?? only Bodyweight variant is one-leg
- removed: Barbell Stiff-Legged Deadlift -> ALIAS of "Barbell Romanian Deadlift" (owner: merged into RDL)
- removed: Dumbbell Stiff-Legged Deadlift -> ALIAS of "Dumbbell Romanian Deadlift" (owner: merged into RDL)
- removed: Smith Machine Stiff-Legged Deadlift -> ALIAS of "Smith Machine Romanian Deadlift" (owner: merged into RDL)

## Pull-Up
tools ranked: Machine, Bodyweight, Rings
axes: grip width: Medium Grip / Wide Grip / Close Grip (Bodyweight, Machine); hand: Overhand / Reverse Grip / Neutral Grip (Bodyweight, Machine); load: Plain / Weighted / Band Assisted / Negative (Bodyweight). Rings: none (hidden).
- Assisted Machine Pull-Up | - | KEEP [NORMAL for Machine]
- Assisted Machine Chin-Up | hand=Reverse Grip | KEEP
- Neutral-Grip Assisted Machine Pull-Up | hand=Neutral Grip | KEEP
- Pull-Up | - | KEEP [NORMAL for Bodyweight]
- Wide-Grip Pull-Up | width=Wide Grip | KEEP
- Close-Grip Pull-Up | width=Close Grip | KEEP
- Chin-Up | hand=Reverse Grip | KEEP (gym name is its own base)
- Close-Grip Chin-Up | width=Close Grip, hand=Reverse Grip | KEEP
- Neutral-Grip Pull-Up | hand=Neutral Grip | KEEP
- Negative Pull-Up | load=Negative | KEEP ?? Negative is a tempo, not a load
- Weighted Pull-Up | load=Weighted | KEEP
- Wide-Grip Weighted Pull-Up | width=Wide Grip, load=Weighted | KEEP
- Weighted Chin-Up | load=Weighted, hand=Reverse Grip | KEEP
- Neutral-Grip Weighted Pull-Up | hand=Neutral Grip, load=Weighted | KEEP
- Band-Assisted Pull-Up | load=Band Assisted | KEEP
- Wide-Grip Band-Assisted Pull-Up | width=Wide Grip, load=Band Assisted | KEEP
- Band-Assisted Chin-Up | load=Band Assisted, hand=Reverse Grip | KEEP
- Neutral-Grip Band-Assisted Pull-Up | hand=Neutral Grip, load=Band Assisted | KEEP
- Ring Pull-Up | - | KEEP [NORMAL for Rings]
- removed: none

## Deadlift
tools ranked: Barbell, Kettlebell, Dumbbell, Machine, Cable
axes: load: Plain / Bands / Chains (Barbell); type: Conventional / Trap Bar (Barbell). Kettlebell, Dumbbell, Machine, Cable: hidden.
- Barbell Deadlift | - | KEEP [NORMAL for Barbell]
- Trap Bar Deadlift | type=Trap Bar | KEEP (setup axis -> type value) ?? Trap Bar as a type, not a tool
- Barbell Deadlift with Bands | load=Bands | KEEP
- Barbell Deadlift with Chains | load=Chains | KEEP
- Kettlebell Deadlift | - | KEEP [NORMAL for Kettlebell]
- Dumbbell Deadlift | - | KEEP [NORMAL for Dumbbell]
- Machine Deadlift | - | KEEP [NORMAL for Machine]
- Cable Deadlift | - | KEEP [NORMAL for Cable]
- removed: none

## Lat Pulldown
tools ranked: Cable
axes: grip width: Medium Grip / Wide Grip / Close Grip; hand: Overhand / Reverse Grip; attach: Straight Bar / V-Bar; side: Two Arms / One Arm
- Lat Pulldown | - | KEEP [NORMAL for Cable]
- Wide-Grip Lat Pulldown | width=Wide Grip | KEEP
- Close-Grip Lat Pulldown | width=Close Grip | KEEP
- V-Bar Lat Pulldown | attach=V-Bar | KEEP
- One-Arm Lat Pulldown | side=One Arm | KEEP
- Reverse-Grip Lat Pulldown | hand=Reverse Grip | RENAME from "Underhand Lat Pulldown"
- Close-Grip Reverse-Grip Lat Pulldown | width=Close Grip, hand=Reverse Grip | RENAME from "Close-Grip Underhand Lat Pulldown" ?? two "Grip" words in one name
- removed: Machine Lat Pulldown -> ALIAS of "Lat Pulldown" (R7: one station, keep one) ?? loses the Machine tool

## Crunch
tools ranked: Machine, Ball, Cable, Bodyweight
axes: angle: Flat / Decline (Bodyweight); position: Kneeling / Seated / Standing (Cable). Machine, Ball: hidden.
- Machine Crunch | - | KEEP [NORMAL for Machine]
- Ball Crunch | - | KEEP [NORMAL for Ball]
- Cable Crunch | position=Kneeling | RENAME from "Kneeling Cable Crunch" [NORMAL for Cable] ?? no plain Cable Crunch existed; Kneeling assumed default
- Seated Cable Crunch | position=Seated | KEEP ?? R4 position whitelist
- Standing Cable Crunch | position=Standing | KEEP ?? R4 position whitelist
- Crunch | - | KEEP [NORMAL for Bodyweight]
- Decline Crunch | angle=Decline | KEEP
- removed: none

## One-Arm Row
tools ranked: Dumbbell, Kettlebell
axes: none visible (side is always One Arm, hidden)
- Dumbbell One-Arm Row | - | KEEP [NORMAL for Dumbbell]
- Kettlebell One-Arm Row | - | KEEP [NORMAL for Kettlebell]
- removed: none

# Projected cards, part 2

Name order used: [side] [position/angle] [tool] [attach] [type] base. Tool omitted only for Bodyweight. Non-default values only (see Doubts 1, 2).
Side words: Both Arms / Both Legs (default), One Arm, One Leg, Alternating (see Doubt 12).

## Plank
tools ranked: Bodyweight, Rings
axes: load: Plain / Weighted (Bodyweight only); position axis none
- Plank | Bodyweight | KEEP NORMAL for Bodyweight
- Ring Plank | Rings | KEEP NORMAL for Rings
- Weighted Plank | Bodyweight, load=Weighted | KEEP

## Calf Raise
tools ranked: Machine, Barbell, Dumbbell, Smith Machine, Bodyweight, Bands
axes: position: Machine Standing/Seated; Barbell Standing/Seated; Dumbbell Standing/Seated; Smith Standing (hidden); Bodyweight Standing (hidden); Bands Standing (hidden). side: Both Legs / One Leg (Bodyweight, Dumbbell). type: Rocking (Barbell only). Machine type: Leg Press.
- Machine Calf Raise | Machine, Standing | RENAME from "Standing Machine Calf Raise" NORMAL for Machine
- Seated Machine Calf Raise | Machine, Seated | KEEP
- Leg Press Calf Raise | Machine, type=Leg Press | RENAME from "Leg Press Calf Raise" (setup becomes type) ?? setup=Leg Press is gear; no rule says type or delete
- Barbell Calf Raise | Barbell, Standing | RENAME from "Standing Barbell Calf Raise" NORMAL for Barbell
- Seated Barbell Calf Raise | Barbell, Seated | KEEP
- Barbell Rocking Calf Raise | Barbell, type=Rocking | KEEP ?? unclear what Rocking is; type default word unknown
- Dumbbell Calf Raise | Dumbbell, Standing | RENAME from "Standing Dumbbell Calf Raise" NORMAL for Dumbbell
- Seated Dumbbell Calf Raise | Dumbbell, Seated | KEEP
- One Leg Dumbbell Calf Raise | Dumbbell, Standing, side=One Leg | RENAME from "Single-Leg Standing Dumbbell Calf Raise"
- One Leg Seated Dumbbell Calf Raise | Dumbbell, Seated, side=One Leg | RENAME from "Dumbbell Seated One-Leg Calf Raise"
- Smith Machine Calf Raise | Smith Machine, Standing | RENAME from "Standing Smith Machine Calf Raise" NORMAL for Smith Machine
- Calf Raise | Bodyweight, Standing | RENAME from "Standing Calf Raise" NORMAL for Bodyweight
- One Leg Calf Raise | Bodyweight, Standing, side=One Leg | RENAME from "Single-Leg Standing Calf Raise"
- Band Calf Raise | Bands, Standing | RENAME from "Standing Band Calf Raise" NORMAL for Bands

## Fly
tools ranked: Dumbbell, Cable, Machine
axes: angle: Flat / Incline / Decline (Dumbbell, Cable; Machine Flat only, hidden). side: Both Arms / One Arm (Dumbbell only)
- Dumbbell Fly | Dumbbell | KEEP NORMAL for Dumbbell
- Incline Dumbbell Fly | Dumbbell, angle=Incline | KEEP
- Decline Dumbbell Fly | Dumbbell, angle=Decline | KEEP
- One Arm Dumbbell Fly | Dumbbell, side=One Arm | RENAME from "One-Arm Dumbbell Fly"
- Cable Fly | Cable | KEEP NORMAL for Cable
- Incline Cable Fly | Cable, angle=Incline | KEEP
- Decline Cable Fly | Cable, angle=Decline | KEEP
- Machine Fly | Machine | RENAME from "Butterfly" NORMAL for Machine ?? "Butterfly" is a gym name; "Butterfly" stays a search word
- removed: Butterfly -> ALIAS of "Machine Fly" (same lift, renamed)

## Lunge (merged: Split Squat card moves here)
tools ranked: Barbell, Dumbbell, Bodyweight, Smith Machine
axes: type: Forward / Reverse / Walking / Lateral / Static / Bulgarian. Per tool: Bodyweight all 6; Dumbbell all 6; Barbell Forward/Reverse/Walking/Static/Bulgarian; Smith Machine Static (default) / Bulgarian only. Static shows as the name "Split Squat".
- Lunge | Bodyweight, type=Forward | KEEP NORMAL for Bodyweight
- Reverse Lunge | Bodyweight, Reverse | KEEP
- Walking Lunge | Bodyweight, Walking | KEEP
- Lateral Lunge | Bodyweight, Lateral | KEEP
- Split Squat | Bodyweight, Static | KEEP (from card Split Squat "Split Squat")
- Bulgarian Split Squat | Bodyweight, Bulgarian | KEEP (from card Split Squat)
- Dumbbell Lunge | Dumbbell, Forward | KEEP NORMAL for Dumbbell
- Dumbbell Reverse Lunge | Dumbbell, Reverse | KEEP
- Dumbbell Walking Lunge | Dumbbell, Walking | KEEP
- Dumbbell Lateral Lunge | Dumbbell, Lateral | KEEP
- Dumbbell Split Squat | Dumbbell, Static | KEEP (from card Split Squat)
- Dumbbell Bulgarian Split Squat | Dumbbell, Bulgarian | KEEP (from card Split Squat)
- Barbell Lunge | Barbell, Forward | KEEP NORMAL for Barbell
- Barbell Reverse Lunge | Barbell, Reverse | KEEP
- Barbell Walking Lunge | Barbell, Walking | KEEP
- Barbell Split Squat | Barbell, Static | KEEP (from card Split Squat)
- Barbell Bulgarian Split Squat | Barbell, Bulgarian | KEEP (from card Split Squat)
- Smith Machine Split Squat | Smith Machine, Static | KEEP NORMAL for Smith Machine (from card Split Squat) ?? Smith normal is Static, not Forward
- Smith Machine Bulgarian Split Squat | Smith Machine, Bulgarian | KEEP (from card Split Squat)
(19 variants. Old grid ids `split squat|...` become aliases of the matching `lunge|...` id; card key `move:split squat` still finds this card.)

## Lateral Raise
tools ranked: Dumbbell, Cable, Machine, Bands
axes: side: Both Arms / One Arm / Alternating (Dumbbell); Both Arms / One Arm (Cable). position: Standing / Seated (Dumbbell, Cable); Lying (Dumbbell one-arm). angle: Incline (Dumbbell one-arm). See Doubt 4.
- Dumbbell Lateral Raise | Dumbbell | KEEP NORMAL for Dumbbell
- Seated Dumbbell Lateral Raise | Dumbbell, Seated | KEEP ?? R4 does not list position on lateral raise
- One Arm Dumbbell Lateral Raise | Dumbbell, One Arm | RENAME from "One-Arm Dumbbell Lateral Raise"
- Alternating Dumbbell Lateral Raise | Dumbbell, Alternating | KEEP
- Alternating Seated Dumbbell Lateral Raise | Dumbbell, Seated, Alternating | KEEP ?? position not whitelisted
- One Arm Lying Dumbbell Lateral Raise | Dumbbell, One Arm, Lying | RENAME from "One-Arm Lying Dumbbell Lateral Raise" ?? position and bench not whitelisted
- One Arm Incline Dumbbell Lateral Raise | Dumbbell, One Arm, angle=Incline | RENAME from "One-Arm Incline Dumbbell Lateral Raise" ?? angle not on R4 list
- Cable Lateral Raise | Cable | KEEP NORMAL for Cable
- Seated Cable Lateral Raise | Cable, Seated | KEEP ?? position not whitelisted
- One Arm Cable Lateral Raise | Cable, One Arm | RENAME from "One-Arm Cable Lateral Raise"
- Machine Lateral Raise | Machine | KEEP NORMAL for Machine
- Band Lateral Raise | Bands | KEEP NORMAL for Bands

## Dip
tools ranked: Machine, Bodyweight, Rings (see Doubt 6)
axes: type: Upright / Chest / Bench (Bodyweight; Machine and Rings Upright only, hidden). load: Plain / Weighted / Band Assisted (Bodyweight)
- Machine Dip | Machine | KEEP NORMAL for Machine
- Dip | Bodyweight | KEEP NORMAL for Bodyweight
- Ring Dip | Rings | KEEP NORMAL for Rings
- Chest Dip | Bodyweight, type=Chest | KEEP
- Bench Dip | Bodyweight, type=Bench | KEEP (setup=Bench becomes type) ?? Bench Dip is a different lift (R8?)
- Weighted Dip | Bodyweight, load=Weighted | KEEP
- Band Assisted Dip | Bodyweight, load=Band Assisted | RENAME from "Band-Assisted Dip"
- Weighted Chest Dip | Bodyweight, Chest, Weighted | KEEP
- Weighted Bench Dip | Bodyweight, Bench, Weighted | KEEP ?? same doubt as Bench Dip

## Triceps Pushdown
tools ranked: Cable, Bands
axes: attach: Straight Bar / Rope / V-Bar (Cable; Bands hidden). hand: Overhand Grip / Reverse Grip (Cable). side: Both Arms / One Arm (Cable)
- Cable Triceps Pushdown | Cable | RENAME from "Triceps Pushdown" NORMAL for Cable
- Band Triceps Pushdown | Bands | KEEP NORMAL for Bands
- Cable Rope Triceps Pushdown | Cable, attach=Rope | RENAME from "Rope Triceps Pushdown"
- Cable V-Bar Triceps Pushdown | Cable, attach=V-Bar | RENAME from "V-Bar Triceps Pushdown"
- One Arm Cable Triceps Pushdown | Cable, One Arm | RENAME from "One-Arm Triceps Pushdown"
- Reverse Grip Cable Triceps Pushdown | Cable, hand=Reverse Grip | RENAME from "Reverse-Grip Triceps Pushdown"
- One Arm Reverse Grip Cable Triceps Pushdown | Cable, One Arm, Reverse Grip | RENAME from "One-Arm Reverse-Grip Triceps Pushdown"

## Leg Press
tools ranked: Machine
axes: stance: Medium Stance / Wide Stance / Narrow Stance. side: Both Legs / One Leg
- Machine Leg Press | Machine | KEEP NORMAL for Machine
- Wide Stance Leg Press | Machine, Wide Stance | KEEP ?? tool word missing, see Doubt 3
- Narrow Stance Leg Press | Machine, Narrow Stance | KEEP ?? see Doubt 3
- One Leg Machine Leg Press | Machine, One Leg | RENAME from "Single-Leg Machine Leg Press"
- removed: Smith Machine Leg Press -> DELETE (not a leg press; nonsense list)

## Seated Cable Row
tools ranked: Cable, Machine
axes: width: Medium Grip / Wide Grip (Cable; Machine Medium only, hidden). hand: Neutral Grip / Reverse Grip (Cable) ?? default word. side: Both Arms / One Arm (Cable)
- Seated Cable Row | Cable | KEEP NORMAL for Cable
- Seated Machine Row | Machine | RENAME from "Seated Row Machine" NORMAL for Machine
- Wide Grip Seated Cable Row | Cable, width=Wide Grip | RENAME from "Wide-Grip Seated Cable Row"
- One Arm Seated Cable Row | Cable, One Arm | RENAME from "One-Arm Seated Cable Row"
- Reverse Grip Seated Cable Row | Cable, hand=Reverse Grip | RENAME from "Reverse-Grip Seated Cable Row"

## Leg Curl
tools ranked: Machine, Ball
axes: position: Lying / Seated / Standing (Machine only; Ball hidden) ?? position not whitelisted
- Machine Leg Curl | Machine, Lying | RENAME from "Lying Machine Leg Curl" NORMAL for Machine
- Seated Machine Leg Curl | Machine, Seated | KEEP
- Standing Machine Leg Curl | Machine, Standing | KEEP
- Ball Leg Curl | Ball | RENAME from "Exercise Ball Leg Curl" NORMAL for Ball
- removed: Towel Leg Curl -> DELETE (towels deleted by owner)

## Leg Extension
tools ranked: Machine
axes: side: Both Legs / One Leg
- Leg Extension | Machine | KEEP NORMAL for Machine ?? tool word omitted, see Doubt 3
- One Leg Leg Extension | Machine, One Leg | RENAME from "Single-Leg Leg Extension"

## Skullcrusher
tools ranked: EZ Bar, Dumbbell, Barbell, Cable, Bands
axes: angle: Flat / Incline / Decline (EZ Bar, Barbell, Dumbbell; Cable Flat/Incline; Bands Flat only). side: Both Arms / One Arm (Dumbbell only). hand: Neutral Grip / Overhand Grip / Reverse Grip (Dumbbell one-arm) ?? see Doubt 14
- EZ Bar Skullcrusher | EZ Bar | KEEP NORMAL for EZ Bar
- Incline EZ Bar Skullcrusher | EZ Bar, Incline | KEEP
- Decline EZ Bar Skullcrusher | EZ Bar, Decline | KEEP
- Dumbbell Skullcrusher | Dumbbell | KEEP NORMAL for Dumbbell
- Incline Dumbbell Skullcrusher | Dumbbell, Incline | KEEP
- Decline Dumbbell Skullcrusher | Dumbbell, Decline | KEEP
- One Arm Overhand Grip Dumbbell Skullcrusher | Dumbbell, One Arm, Overhand Grip | RENAME from "One Arm Pronated Dumbbell Triceps Extension" ?? may be an overhead or lying move
- One Arm Reverse Grip Dumbbell Skullcrusher | Dumbbell, One Arm, Reverse Grip | RENAME from "One Arm Supinated Dumbbell Triceps Extension" ?? same
- Barbell Skullcrusher | Barbell | KEEP NORMAL for Barbell
- Incline Barbell Skullcrusher | Barbell, Incline | KEEP
- Decline Barbell Skullcrusher | Barbell, Decline | KEEP
- Cable Skullcrusher | Cable | KEEP NORMAL for Cable
- Incline Cable Skullcrusher | Cable, Incline | KEEP
- Band Skullcrusher | Bands | KEEP NORMAL for Bands
- removed: Bodyweight Triceps Extension -> MOVE to a bodyweight triceps extension card (not a skullcrusher; R8) ?? target card not named

## Split Squat
MERGED into card "Lunge" (owner, R7). This card no longer exists. Old card key `move:split squat` must still find the Lunge card.
- removed: Split Squat -> ALIAS of "Split Squat" (Lunge, Bodyweight Static)
- removed: Barbell Split Squat -> ALIAS of "Barbell Split Squat" (Lunge, Barbell Static)
- removed: Dumbbell Split Squat -> ALIAS of "Dumbbell Split Squat" (Lunge, Dumbbell Static)
- removed: Smith Machine Split Squat -> ALIAS of "Smith Machine Split Squat" (Lunge, Smith Static)
- removed: Bulgarian Split Squat -> ALIAS of "Bulgarian Split Squat" (Lunge, Bodyweight Bulgarian)
- removed: Barbell Bulgarian Split Squat -> ALIAS of "Barbell Bulgarian Split Squat" (Lunge)
- removed: Dumbbell Bulgarian Split Squat -> ALIAS of "Dumbbell Bulgarian Split Squat" (Lunge)
- removed: Smith Machine Bulgarian Split Squat -> ALIAS of "Smith Machine Bulgarian Split Squat" (Lunge)

## Overhead Triceps Extension
tools ranked: Dumbbell, Cable, EZ Bar, Barbell, Kettlebell
axes: position: Dumbbell Seated / Standing; Cable Standing / Kneeling; EZ Bar, Barbell, Kettlebell Standing (hidden). side: Both Arms / One Arm (Dumbbell). attach: Rope (Cable only, hidden) ?? see Doubt 13
- Dumbbell Overhead Triceps Extension | Dumbbell, Seated | RENAME from "Seated Triceps Press" NORMAL for Dumbbell
- Standing Dumbbell Overhead Triceps Extension | Dumbbell, Standing | RENAME from "Standing Dumbbell Triceps Extension"
- One Arm Dumbbell Overhead Triceps Extension | Dumbbell, Seated, One Arm | RENAME from "Dumbbell One-Arm Triceps Extension"
- One Arm Standing Dumbbell Overhead Triceps Extension | Dumbbell, Standing, One Arm | RENAME from "Standing One-Arm Dumbbell Triceps Extension"
- Cable Rope Overhead Triceps Extension | Cable, Standing, attach=Rope | KEEP NORMAL for Cable ?? Rope is the only attach, R2 would hide and drop it from the name
- Kneeling Cable Overhead Triceps Extension | Cable, Kneeling | RENAME from "Kneeling Cable Triceps Extension" ?? attach unknown
- EZ Bar Overhead Triceps Extension | EZ Bar | KEEP NORMAL for EZ Bar
- Barbell Overhead Triceps Extension | Barbell | KEEP NORMAL for Barbell
- Kettlebell Overhead Triceps Extension | Kettlebell | KEEP NORMAL for Kettlebell

## Hammer Curl
tools ranked: Dumbbell, Cable
axes: position (R5): Standing / Seated / Incline Bench (Dumbbell; Cable Standing, hidden). side: Both Arms / Alternating (Dumbbell). type: Straight / Cross-Body (Dumbbell) ?? default word. attach: Rope (Cable only)
- Dumbbell Hammer Curl | Dumbbell, Standing | KEEP NORMAL for Dumbbell
- Seated Dumbbell Hammer Curl | Dumbbell, Seated | KEEP
- Incline Dumbbell Hammer Curl | Dumbbell, position=Incline Bench | KEEP (angle becomes position, R5) ?? value word "Incline Bench" vs name word "Incline"
- Dumbbell Cross-Body Hammer Curl | Dumbbell, type=Cross-Body | KEEP
- Alternating Dumbbell Hammer Curl | Dumbbell, Alternating | KEEP
- Alternating Seated Dumbbell Hammer Curl | Dumbbell, Seated, Alternating | KEEP
- Cable Rope Hammer Curl | Cable, attach=Rope | KEEP NORMAL for Cable ?? Rope only attach (Doubt 13)

## Preacher Curl
tools ranked: EZ Bar, Dumbbell, Machine, Cable, Barbell
axes: side: Both Arms / One Arm (Dumbbell only)
- EZ Bar Preacher Curl | EZ Bar | KEEP NORMAL for EZ Bar
- Dumbbell Preacher Curl | Dumbbell | KEEP NORMAL for Dumbbell
- One Arm Dumbbell Preacher Curl | Dumbbell, One Arm | RENAME from "One-Arm Dumbbell Preacher Curl"
- Machine Preacher Curl | Machine | KEEP NORMAL for Machine
- Cable Preacher Curl | Cable | KEEP NORMAL for Cable
- Barbell Preacher Curl | Barbell | KEEP NORMAL for Barbell

## Hip Thrust
tools ranked: Barbell, Dumbbell, Bodyweight
axes: side: Both Legs / One Leg (Bodyweight only)
- Barbell Hip Thrust | Barbell | KEEP NORMAL for Barbell
- Dumbbell Hip Thrust | Dumbbell | KEEP NORMAL for Dumbbell
- Hip Thrust | Bodyweight | KEEP NORMAL for Bodyweight
- One Leg Hip Thrust | Bodyweight, One Leg | RENAME from "Single-Leg Hip Thrust"

## Shrug
tools ranked: Barbell, Dumbbell, Smith Machine, Machine, Cable
axes: none
- Barbell Shrug | Barbell | KEEP NORMAL for Barbell
- Dumbbell Shrug | Dumbbell | KEEP NORMAL for Dumbbell
- Smith Machine Shrug | Smith Machine | KEEP NORMAL for Smith Machine
- Machine Shrug | Machine | KEEP NORMAL for Machine
- Cable Shrug | Cable | KEEP NORMAL for Cable

## Hanging Leg Raise
tools ranked: Bodyweight
axes: type: Straight Leg / Pike / Knee ?? default word
- Hanging Leg Raise | Bodyweight, Straight Leg | KEEP NORMAL for Bodyweight
- Hanging Pike | Bodyweight, type=Pike | KEEP
- Hanging Knee Raise | Bodyweight, type=Knee | KEEP
- removed: Captain's Chair Knee Raise -> ALIAS of "Hanging Knee Raise" (R7, same lift)

## Sit-Up
tools ranked: Bodyweight
axes: angle: Flat / Decline. load: Plain / Weighted
- Sit-Up | Bodyweight | KEEP NORMAL for Bodyweight
- Decline Sit-Up | Bodyweight, Decline | KEEP
- Weighted Sit-Up | Bodyweight, Weighted | KEEP
- Weighted Decline Sit-Up | Bodyweight, Decline, Weighted | KEEP

## Goblet Squat
tools ranked: Dumbbell, Kettlebell
axes: none
- Dumbbell Goblet Squat | Dumbbell | KEEP NORMAL for Dumbbell
- Kettlebell Goblet Squat | Kettlebell | KEEP NORMAL for Kettlebell

## Face Pull
tools ranked: Cable, Bands
axes: none
- Cable Face Pull | Cable | KEEP NORMAL for Cable
- Band Face Pull | Bands | KEEP NORMAL for Bands

## Reverse Fly
tools ranked: Dumbbell, Cable, Machine, Bands
axes: position: Standing / Seated / Lying (Dumbbell). angle: Flat / Incline (Dumbbell). side: Both Arms / One Arm (Dumbbell, Lying). Others hidden. ?? position and angle on reverse fly not clearly whitelisted
- Dumbbell Reverse Fly | Dumbbell, Standing | KEEP NORMAL for Dumbbell
- Seated Dumbbell Reverse Fly | Dumbbell, Seated | KEEP ??
- Lying Dumbbell Reverse Fly | Dumbbell, Lying | KEEP ??
- Incline Dumbbell Reverse Fly | Dumbbell, angle=Incline | KEEP
- One Arm Lying Dumbbell Reverse Fly | Dumbbell, Lying, One Arm | RENAME from "One-Arm Lying Dumbbell Reverse Fly"
- Cable Reverse Fly | Cable | KEEP NORMAL for Cable
- Machine Reverse Fly | Machine | KEEP NORMAL for Machine
- Band Reverse Fly | Bands | KEEP NORMAL for Bands
- removed: Head-Supported Rear Delt Raise -> ALIAS of "Incline Dumbbell Reverse Fly" (R7, same lift)

# Projected cards, part 3 (cards rank 36-76)

## Upright Row
tools ranked: Barbell, EZ Bar, Dumbbell, Cable, Smith Machine, Bands
axes: side: Both Arms / One Arm (Dumbbell only; hidden for other tools)
- Barbell Upright Row | - | KEEP [NORMAL for Barbell]
- EZ Bar Upright Row | - | KEEP [NORMAL for EZ Bar]
- Dumbbell Upright Row | - | KEEP [NORMAL for Dumbbell]
- Cable Upright Row | - | KEEP [NORMAL for Cable]
- Smith Machine Upright Row | - | KEEP [NORMAL for Smith Machine]
- Band Upright Row | - | KEEP [NORMAL for Bands]
- One-Arm Dumbbell Upright Row | side=One Arm | KEEP
- removed: One-Arm Smith Machine Upright Row -> DELETE (Smith bar cannot go one-arm)

## Chest Press
tools ranked: Machine, Cable
axes: angle: Flat / Incline / Decline (Machine); Flat / Incline (Cable). position: Cable Seated/Standing; Machine has one value, hidden
- Machine Chest Press | - | KEEP [NORMAL for Machine]
- Incline Machine Chest Press | angle=Incline | KEEP
- Decline Machine Chest Press | angle=Decline | KEEP
- Cable Chest Press | position=Seated | RENAME from "Seated Cable Chest Press" [NORMAL for Cable] ?? Seated vs Standing as normal
- Incline Cable Chest Press | angle=Incline | KEEP
- Standing Cable Chest Press | position=Standing | KEEP ?? position not on R4 whitelist
- removed: Plate-Loaded Chest Press -> ALIAS of "Machine Chest Press" (plate-loaded merged into Machine)

## Inverted Row
tools ranked: Bodyweight, Rings
axes: hand: Overhand / Reverse Grip (Bodyweight); side: Both Arms / One Arm (Bodyweight); angle: Feet Flat / Decline (feet elevated), per tool Bodyweight and Rings
- Inverted Row | - | KEEP [NORMAL for Bodyweight]
- Ring Row | - | KEEP [NORMAL for Rings] ?? name vs "Rings Inverted Row"
- One-Arm Inverted Row | side=One Arm | KEEP
- Reverse-Grip Inverted Row | hand=Reverse Grip | KEEP
- Feet-Elevated Inverted Row | angle=Decline | KEEP ?? angle not on R4 whitelist; name word vs "Decline"
- Feet-Elevated Ring Row | angle=Decline | KEEP ?? same
- removed: Towel Row -> DELETE (towels deleted, owner)
- received: "Bodyweight Rear Delt Row" from card Rear Delt Row (R8, no new variant created here)

## Front Raise
tools ranked: Dumbbell, Barbell, Cable, Bands
axes: angle: Flat / Incline (Dumbbell only); side: Both Arms / Alternating (Dumbbell only)
- Dumbbell Front Raise | - | KEEP [NORMAL for Dumbbell]
- Barbell Front Raise | - | KEEP [NORMAL for Barbell]
- Cable Front Raise | - | KEEP [NORMAL for Cable]
- Band Front Raise | - | KEEP [NORMAL for Bands]
- Incline Dumbbell Front Raise | angle=Incline | KEEP ?? incline front raise not on R4 angle whitelist
- Alternating Dumbbell Front Raise | side=Alternating | KEEP

## Glute Bridge
tools ranked: Bodyweight, Barbell, Dumbbell, Ball
axes: legs: Both Legs / One Leg (Bodyweight only)
- Glute Bridge | - | KEEP [NORMAL for Bodyweight]
- Barbell Glute Bridge | - | KEEP [NORMAL for Barbell]
- Dumbbell Glute Bridge | - | KEEP [NORMAL for Dumbbell]
- Exercise Ball Glute Bridge | - | KEEP [NORMAL for Ball]
- One-Leg Glute Bridge | side=One Leg | RENAME from "Single-Leg Glute Bridge"

## Triceps Kickback
tools ranked: Dumbbell, Cable
axes: side: Both Arms / One Arm (Dumbbell, Cable); position: Standing / Seated (Dumbbell only)
- Dumbbell Triceps Kickback | - | KEEP [NORMAL for Dumbbell] ?? one-arm is the usual gym form
- Cable Triceps Kickback | - | KEEP [NORMAL for Cable]
- One-Arm Dumbbell Triceps Kickback | side=One Arm | KEEP
- One-Arm Cable Triceps Kickback | side=One Arm | KEEP
- Seated Dumbbell Triceps Kickback | position=Seated | KEEP ?? position not on R4 whitelist
- One-Arm Seated Dumbbell Triceps Kickback | side=One Arm, position=Seated | KEEP ?? same

## Crossover
tools ranked: Cable, Bands
axes: position (pulley height): High / Low (Cable); side: Both Arms / One Arm (Cable)
- Cable Crossover | - | KEEP [NORMAL for Cable]
- Low Cable Crossover | position=Low | KEEP (type=Low moves to position, R9) ?? position not on whitelist; name order
- One-Arm Cable Crossover | side=One Arm | KEEP
- Band Crossover | - | KEEP [NORMAL for Bands]

## Step-Up
tools ranked: Dumbbell, Bodyweight, Barbell
axes: type: Plain / Knee Raise (Bodyweight only)
- Dumbbell Step-Up | - | KEEP [NORMAL for Dumbbell]
- Step-Up | - | KEEP [NORMAL for Bodyweight]
- Barbell Step-Up | - | KEEP [NORMAL for Barbell]
- Knee Raise Step-Up | type=Knee Raise | KEEP ?? only if coach agrees (R9)

## Russian Twist
tools ranked: Bodyweight, Dumbbell, Ball, Cable
axes: none (hidden)
- Russian Twist | - | KEEP [NORMAL for Bodyweight]
- Dumbbell Russian Twist | - | KEEP [NORMAL for Dumbbell]
- Medicine Ball Russian Twist | - | KEEP [NORMAL for Ball] ?? Ball tool word vs "Medicine Ball"
- Cable Russian Twist | - | KEEP [NORMAL for Cable]

## Hack Squat
tools ranked: Machine, Barbell
axes: stance: Shoulder Width / Narrow Stance (Machine); Barbell has one value, hidden
- Machine Hack Squat | - | KEEP [NORMAL for Machine]
- Narrow Stance Machine Hack Squat | stance=Narrow Stance | KEEP
- Barbell Hack Squat | - | KEEP [NORMAL for Barbell]

## Back Extension
tools ranked: Machine, Ball
axes: none (hidden)
- Machine Back Extension | - | KEEP [NORMAL for Machine]
- Ball Back Extension | - | KEEP [NORMAL for Ball]

## Kettlebell Swing
tools ranked: Kettlebell
axes: side: Both Arms / One Arm
- Kettlebell Swing | - | KEEP [NORMAL for Kettlebell]
- One-Arm Kettlebell Swing | side=One Arm | KEEP

## Farmer's Walk
tools ranked: Dumbbell, Kettlebell
axes: none (hidden)
- Dumbbell Farmer's Walk | - | KEEP [NORMAL for Dumbbell]
- Kettlebell Farmer's Walk | - | KEEP [NORMAL for Kettlebell]

## Bicycle Crunch
tools ranked: Bodyweight
axes: none (hidden)
- Bicycle Crunch | - | KEEP [NORMAL for Bodyweight]

## Mountain Climber
tools ranked: Bodyweight
axes: none (hidden)
- Mountain Climber | - | KEEP [NORMAL for Bodyweight]

## Wrist Curl
tools ranked: Barbell, Dumbbell, Cable
axes: hand: Palms Up (default word; not shown as name) / Reverse Grip (Barbell, Dumbbell); side: Both Arms / One Arm (Dumbbell only). position Seated is the only value, so hidden
- Barbell Wrist Curl | - | KEEP [NORMAL for Barbell]
- Dumbbell Wrist Curl | - | KEEP [NORMAL for Dumbbell]
- Cable Wrist Curl | - | KEEP [NORMAL for Cable]
- Barbell Reverse Wrist Curl | hand=Reverse Grip | KEEP ?? Reverse Grip here means palms down
- Dumbbell Reverse Wrist Curl | hand=Reverse Grip | KEEP ?? same
- One-Arm Dumbbell Wrist Curl | side=One Arm | KEEP
- One-Arm Dumbbell Reverse Wrist Curl | hand=Reverse Grip, side=One Arm | KEEP ?? same

## T-Bar Row
tools ranked: Barbell, Machine
axes: attach: Bar Only / V-Bar Handle (Barbell); Machine has one value, hidden
- Barbell T-Bar Row | - | KEEP [NORMAL for Barbell]
- T-Bar Row with Handle | attach=V-Bar | KEEP ?? R7 says one row with chip or merge; chose chip
- Machine T-Bar Row | - | RENAME from "Lying Machine T-Bar Row" [NORMAL for Machine] ?? Lying is the only machine value, dropped
- removed: One-Arm Barbell T-Bar Row -> DELETE (awkward, unsafe)

## Ab Rollout
tools ranked: Bodyweight, Barbell, Rings
axes: none (hidden)
- Ab Wheel Rollout | - | KEEP [NORMAL for Bodyweight] ?? Ab Wheel is gear, kept as a gym name
- Barbell Ab Rollout | - | KEEP [NORMAL for Barbell]
- Ring Ab Rollout | - | KEEP [NORMAL for Rings]
- removed: Kneeling Barbell Ab Rollout -> ALIAS of "Barbell Ab Rollout" (always kneeling)

## Reverse Crunch
tools ranked: Bodyweight, Cable
axes: angle: Flat / Decline (Bodyweight)
- Reverse Crunch | - | KEEP [NORMAL for Bodyweight]
- Cable Reverse Crunch | - | KEEP [NORMAL for Cable]
- Decline Reverse Crunch | angle=Decline | KEEP

## Concentration Curl
tools ranked: Dumbbell
axes: none (Seated is the only value, hidden)
- Dumbbell Concentration Curl | - | RENAME from "Seated Dumbbell Concentration Curl" [NORMAL for Dumbbell]
- removed: Standing Dumbbell Concentration Curl -> DELETE (concentration curl is seated)
- removed: Seated Close-Grip Concentration Barbell Curl -> MOVE to card Bicep Curl (R8; not a concentration curl)

## Front Squat
tools ranked: Barbell, Kettlebell
axes: hand: Clean Grip / Cross-Arm (Barbell only)
- Barbell Front Squat | - | KEEP [NORMAL for Barbell]
- Cross-Arm Front Squat | hand=Cross-Arm | KEEP ?? name order "Cross-Arm Barbell Front Squat"
- Double Kettlebell Front Squat | - | KEEP [NORMAL for Kettlebell] ?? "Double" is a count, not an axis

## Hip Abduction
tools ranked: Machine, Cable, Bands
axes: none (hidden)
- Machine Hip Abduction | - | KEEP [NORMAL for Machine]
- Cable Hip Abduction | - | KEEP [NORMAL for Cable]
- Band Hip Abduction | - | KEEP [NORMAL for Bands]

## Hip Adduction
tools ranked: Machine, Cable, Bands
axes: none (hidden)
- Machine Hip Adduction | - | KEEP [NORMAL for Machine]
- Cable Hip Adduction | - | KEEP [NORMAL for Cable]
- Band Hip Adduction | - | KEEP [NORMAL for Bands]

## Pullover
tools ranked: Dumbbell, Barbell
axes: type: Bent-Arm / Straight-Arm (Dumbbell); Barbell has one value (Bent-Arm), hidden
- Dumbbell Pullover | - | RENAME from "Dumbbell Bent-Arm Pullover" [NORMAL for Dumbbell]
- Dumbbell Straight-Arm Pullover | type=Straight-Arm | KEEP
- Barbell Pullover | - | RENAME from "Barbell Bent-Arm Pullover" [NORMAL for Barbell]

## Good Morning
tools ranked: Barbell
axes: position: Standing / Seated (Barbell)
- Good Morning | - | KEEP [NORMAL for Barbell] ?? tool word missing, R6 would say "Barbell Good Morning"
- Seated Good Morning | position=Seated | KEEP ?? position not on R4 whitelist

## Arnold Press
tools ranked: Dumbbell, Kettlebell
axes: none (hidden)
- Dumbbell Arnold Press | - | KEEP [NORMAL for Dumbbell]
- Kettlebell Arnold Press | - | KEEP [NORMAL for Kettlebell]

## Straight-Arm Pulldown
tools ranked: Cable
axes: attach: Straight Bar / Rope
- Straight-Arm Pulldown | - | KEEP [NORMAL for Cable]
- Rope Straight-Arm Pulldown | attach=Rope | KEEP

## Pike Push-Up
tools ranked: Bodyweight
axes: angle: Flat / Decline
- Pike Push-Up | - | KEEP [NORMAL for Bodyweight]
- Decline Pike Push-Up | angle=Decline | KEEP

## Pistol Squat
tools ranked: Bodyweight, Kettlebell
axes: none (hidden)
- Pistol Squat | - | KEEP [NORMAL for Bodyweight]
- Kettlebell Pistol Squat | - | KEEP [NORMAL for Kettlebell]

## Dead Bug
tools ranked: Bodyweight
axes: none (hidden)
- Dead Bug | - | KEEP [NORMAL for Bodyweight]

## Side Plank
tools ranked: Bodyweight
axes: none (hidden)
- Side Plank | - | KEEP [NORMAL for Bodyweight]

## Lying Leg Raise
tools ranked: Bodyweight
axes: none (hidden)
- Lying Leg Raise | - | KEEP [NORMAL for Bodyweight]

## Wood Chop
tools ranked: Cable
axes: none (hidden)
- Wood Chop | - | KEEP [NORMAL for Cable] ?? tool word missing, see Doubts

## Band Pull-Apart
tools ranked: Bands
axes: none (hidden)
- Band Pull-Apart | - | KEEP [NORMAL for Bands]

## Burpee
tools ranked: Bodyweight
axes: none (hidden)
- Burpee | - | KEEP [NORMAL for Bodyweight]

## Chest-Supported Row
tools ranked: Dumbbell
axes: none (hidden)
- Chest-Supported Row | - | KEEP [NORMAL for Dumbbell] ?? tool word missing, see Doubts

## Jump Squat
tools ranked: Bodyweight, Barbell
axes: none (hidden)
- Jump Squat | - | KEEP [NORMAL for Bodyweight]
- Barbell Jump Squat | - | KEEP [NORMAL for Barbell]
- removed: Box Jump -> MOVE to a jump card (own lift, D90)
- removed: Star Jump -> MOVE to a jump card (own lift)
- removed: Rocket Jump -> MOVE to a jump card (own lift)
- removed: Knee Tuck Jump -> MOVE to a jump card (own lift)

## Floor Press
tools ranked: Barbell, Dumbbell, Kettlebell
axes: side: Both Arms / One Arm (Dumbbell, Kettlebell); Alternating (Kettlebell only)
- Barbell Floor Press | - | KEEP [NORMAL for Barbell]
- Dumbbell Floor Press | - | KEEP [NORMAL for Dumbbell]
- Kettlebell Floor Press | - | KEEP [NORMAL for Kettlebell]
- One-Arm Dumbbell Floor Press | side=One Arm | KEEP
- One-Arm Kettlebell Floor Press | side=One Arm | KEEP ?? vs Alternating, merge or keep
- Alternating Kettlebell Floor Press | side=Alternating | KEEP ?? same

## Cardio Machine
tools ranked: Machine
axes: type: Treadmill / Stair Climber / Rowing Machine / Stationary Bike / Elliptical Trainer (the machine is the type; setup copy goes)
- Treadmill | type=Treadmill | KEEP [NORMAL for Machine]
- Stair Climber | type=Stair Climber | KEEP
- Rowing Machine | type=Rowing Machine | KEEP
- Stationary Bike | type=Stationary Bike | KEEP
- Elliptical Trainer | type=Elliptical Trainer | KEEP

## Reverse Curl
tools ranked: EZ Bar, Barbell, Dumbbell, Cable
axes: none (hidden)
- EZ Bar Reverse Curl | - | KEEP [NORMAL for EZ Bar]
- Barbell Reverse Curl | - | KEEP [NORMAL for Barbell]
- Dumbbell Reverse Curl | - | KEEP [NORMAL for Dumbbell]
- Cable Reverse Curl | - | KEEP [NORMAL for Cable]

## Rear Delt Row
tools ranked: Dumbbell, Barbell, Cable
axes: none (Cable has only Rope, hidden)
- Dumbbell Rear Delt Row | - | KEEP [NORMAL for Dumbbell]
- Barbell Rear Delt Row | - | KEEP [NORMAL for Barbell]
- Cable Rope Rear Delt Row | - | KEEP [NORMAL for Cable] ?? Rope is the only attach, name keeps it
- removed: Bodyweight Rear Delt Row -> MOVE to card Inverted Row (R8; it is an inverted row)

## Glute Kickback
tools ranked: Cable, Bodyweight, Bands
axes: none
- Cable Glute Kickback | equip=Cable | KEEP [NORMAL for Cable]
- Glute Kickback | equip=Bodyweight | KEEP [NORMAL for Bodyweight]
- Band Glute Kickback | equip=Bands | KEEP [NORMAL for Bands]

## Side Bend
tools ranked: Cable, Dumbbell
axes: none
- Cable Side Bend | equip=Cable | KEEP [NORMAL for Cable]
- Dumbbell Side Bend | equip=Dumbbell | KEEP [NORMAL for Dumbbell]
- removed: Barbell Side Bend -> DELETE (side load on spine, nonsense list)

## External Rotation
tools ranked: Cable, Dumbbell, Bands
axes: none
- Cable External Rotation | equip=Cable | KEEP [NORMAL for Cable]
- Dumbbell External Rotation | equip=Dumbbell | KEEP [NORMAL for Dumbbell]
- Band External Rotation | equip=Bands | KEEP [NORMAL for Bands]

## Sumo Deadlift
tools ranked: Barbell, Kettlebell
axes: none
- Barbell Sumo Deadlift | equip=Barbell | KEEP [NORMAL for Barbell]
- Kettlebell Sumo Deadlift | equip=Kettlebell | KEEP [NORMAL for Kettlebell]

## Pallof Press
tools ranked: Cable, Bands
axes: none
- Cable Pallof Press | equip=Cable | KEEP [NORMAL for Cable]
- Band Pallof Press | equip=Bands | KEEP [NORMAL for Bands]

## Oblique Crunch
tools ranked: Bodyweight
axes: angle: Flat / Decline
- Oblique Crunch | equip=Bodyweight, angle=Flat | KEEP [NORMAL for Bodyweight]
- Decline Oblique Crunch | equip=Bodyweight, angle=Decline | KEEP ?? R4 lists "crunch" for angle; oblique crunch assumed to count

## Leg Pull-In
tools ranked: Bodyweight
axes: position: Lying / Seated
- Leg Pull-In | equip=Bodyweight, position=Lying | KEEP [NORMAL for Bodyweight]
- Seated Leg Pull-In | equip=Bodyweight, position=Seated | KEEP ?? position is not on the R4 whitelist

## Internal Rotation
tools ranked: Cable, Bands
axes: none
- Cable Internal Rotation | equip=Cable | KEEP [NORMAL for Cable]
- Band Internal Rotation | equip=Bands | KEEP [NORMAL for Bands]

## Nordic Curl
tools ranked: Bodyweight
axes: load: Plain / Band Assisted
- Nordic Curl | equip=Bodyweight, load=Plain | KEEP [NORMAL for Bodyweight]
- Band-Assisted Nordic Curl | equip=Bodyweight, load=Band Assisted | KEEP
- removed: Glute-Ham Raise -> MOVE to card Glute-Ham Raise (Machine; R8, different lift) ?? the target card does not exist

## Dead Hang
tools ranked: Bodyweight
axes: side: Two Arms / One Arm
- Dead Hang | equip=Bodyweight, side=Two Arms | KEEP [NORMAL for Bodyweight]
- One-Arm Dead Hang | equip=Bodyweight, side=One Arm | KEEP
- removed: Towel Dead Hang -> ALIAS of "Dead Hang" (towel deleted by owner)

## Support Hold
tools ranked: Bodyweight, Rings
axes: none
- Support Hold | equip=Bodyweight | KEEP [NORMAL for Bodyweight]
- Ring Support Hold | equip=Rings | KEEP [NORMAL for Rings]

## Box Squat
tools ranked: Barbell
- Box Squat | equip=Barbell | KEEP [NORMAL for Barbell]

## Triceps Extension
tools ranked: Machine
- Triceps Extension | equip=Machine | KEEP [NORMAL for Machine]

## Rack Pull
tools ranked: Barbell
- Rack Pull | equip=Barbell | KEEP [NORMAL for Barbell]

## Pull-Through
tools ranked: Cable
- Pull-Through | equip=Cable | KEEP [NORMAL for Cable]

## Jump Rope
tools ranked: Bodyweight
- Jump Rope | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Power Clean
tools ranked: Barbell
- Power Clean | equip=Barbell | KEEP [NORMAL for Barbell]

## Thruster
tools ranked: Barbell, Dumbbell, Kettlebell
axes: none
- Barbell Thruster | equip=Barbell | KEEP [NORMAL for Barbell]
- Dumbbell Thruster | equip=Dumbbell | KEEP [NORMAL for Dumbbell]
- Kettlebell Thruster | equip=Kettlebell | KEEP [NORMAL for Kettlebell]

## Landmine Press
tools ranked: Barbell
- Landmine Press | equip=Barbell | KEEP [NORMAL for Barbell]

## Muscle-Up
tools ranked: Bodyweight, Rings
axes: none
- Muscle-Up | equip=Bodyweight | KEEP [NORMAL for Bodyweight]
- Ring Muscle-Up | equip=Rings | KEEP [NORMAL for Rings]

## Handstand Push-Up
tools ranked: Bodyweight
- Handstand Push-Up | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Scapular Pull-Up
tools ranked: Bodyweight
- Scapular Pull-Up | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Reverse Hyperextension
tools ranked: Machine
- Reverse Hyperextension | equip=Machine | KEEP [NORMAL for Machine]

## Jackknife Sit-Up
tools ranked: Bodyweight
- Jackknife Sit-Up | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Ball Slam
tools ranked: Ball
- Ball Slam | equip=Ball | KEEP [NORMAL for Ball]

## Renegade Row
tools ranked: Dumbbell, Kettlebell
axes: none
- Dumbbell Renegade Row | equip=Dumbbell | KEEP [NORMAL for Dumbbell]
- Kettlebell Renegade Row | equip=Kettlebell | KEEP [NORMAL for Kettlebell]

## Towel Triceps Extension
tools ranked: none (card deleted)
- removed: Towel Triceps Extension -> DELETE whole card (owner: towels deleted) ?? alias target unclear; old id has no plain card to point to

## Tuck Crunch
tools ranked: Bodyweight
- Tuck Crunch | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Cross-Body Crunch
tools ranked: Bodyweight
- Cross-Body Crunch | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Superman
tools ranked: Bodyweight
- Superman | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Wall Sit
tools ranked: Bodyweight
- Wall Sit | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Hollow Body Hold
tools ranked: Bodyweight
- Hollow Body Hold | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Bird Dog
tools ranked: Bodyweight
- Bird Dog | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Prone Y-T-W Raise
tools ranked: Bodyweight
- Prone Y-T-W Raise | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Cossack Squat
tools ranked: Bodyweight
- Cossack Squat | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Shrimp Squat
tools ranked: Bodyweight
- Shrimp Squat | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Push Press
tools ranked: Barbell, Dumbbell, Kettlebell
axes: side (Kettlebell only): Two Arms / One Arm
- Barbell Push Press | equip=Barbell | KEEP [NORMAL for Barbell]
- Dumbbell Push Press | equip=Dumbbell | KEEP [NORMAL for Dumbbell]
- Kettlebell Push Press | equip=Kettlebell, side=Two Arms | RENAME from "Double Kettlebell Push Press" [NORMAL for Kettlebell]
- One-Arm Kettlebell Push Press | equip=Kettlebell, side=One Arm | KEEP

## High Pulley Row
tools ranked: Cable
axes: side: Two Arms / One Arm (position Kneeling is the only value, hidden)
- Kneeling High Pulley Row | equip=Cable, side=Two Arms | KEEP [NORMAL for Cable] ?? "Kneeling" kept as part of the gym name
- One-Arm Kneeling High Pulley Row | equip=Cable, side=One Arm | KEEP

## Jumping Lunge
tools ranked: Bodyweight, Dumbbell
axes: none
- Split Jump | equip=Bodyweight | KEEP [NORMAL for Bodyweight] ?? gym name kept; card is called Jumping Lunge
- Dumbbell Jumping Lunge | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Long Jump
tools ranked: Bodyweight
axes: none
- Long Jump | equip=Bodyweight | KEEP [NORMAL for Bodyweight]
- removed: Lateral Bound -> MOVE to a plyo drill card (R8) ?? no target card named; Running Drill or a new Bound card

## Heel Touch
tools ranked: Bodyweight
- Heel Touch | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Medicine Ball Chest Pass
tools ranked: Ball
- Medicine Ball Chest Pass | equip=Ball | KEEP [NORMAL for Ball]

## JM Press
tools ranked: Barbell
- JM Press | equip=Barbell | KEEP [NORMAL for Barbell]

## Tate Press
tools ranked: Dumbbell
- Tate Press | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Spider Curl
tools ranked: EZ Bar
- Spider Curl | equip=EZ Bar | KEEP [NORMAL for EZ Bar]

## Zottman Curl
tools ranked: Dumbbell
- Zottman Curl | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## High Cable Curl
tools ranked: Cable
- High Cable Curl | equip=Cable | KEEP [NORMAL for Cable]

## Deficit Deadlift
tools ranked: Barbell
- Deficit Deadlift | equip=Barbell | KEEP [NORMAL for Barbell]

## Halo
tools ranked: Kettlebell
- Halo | equip=Kettlebell | KEEP [NORMAL for Kettlebell]

## Turkish Get-Up
tools ranked: Kettlebell
- Turkish Get-Up | equip=Kettlebell | KEEP [NORMAL for Kettlebell]

## Lateral to Front Raise
tools ranked: Dumbbell
- Lateral to Front Raise | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Push-Up to Side Plank
tools ranked: Bodyweight
- Push-Up to Side Plank | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Wall Walk
tools ranked: Bodyweight
- Wall Walk | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Wall Handstand Hold
tools ranked: Bodyweight
- Wall Handstand Hold | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Pogo Hops
tools ranked: Bodyweight
- Pogo Hops | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## L-Sit
tools ranked: Bodyweight, Rings
axes: none
- L-Sit | equip=Bodyweight | KEEP [NORMAL for Bodyweight]
- Ring L-Sit | equip=Rings | KEEP [NORMAL for Rings]

## Dumbbell Swing
tools ranked: Dumbbell
- Dumbbell Swing | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Flutter Kicks
tools ranked: Bodyweight
- Flutter Kicks | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Reverse Snow Angel
tools ranked: Bodyweight
- Reverse Snow Angel | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Chin-Up Hold
tools ranked: Bodyweight
- Chin-Up Hold | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Running Drill
tools ranked: Bodyweight
axes: type: Butt Kick / Skipping / Carioca; side: Both Legs / One Leg
- Butt Kick | equip=Bodyweight, type=Butt Kick | KEEP [NORMAL for Bodyweight]
- Fast Skipping | equip=Bodyweight, type=Skipping | KEEP
- Carioca Quick Step | equip=Bodyweight, type=Carioca | KEEP
- One-Leg Butt Kick | equip=Bodyweight, type=Butt Kick, side=One Leg | RENAME from "Single-Leg Butt Kick"

## Front Lever
tools ranked: Bodyweight, Rings
axes: type: Full / Tuck
- Front Lever | equip=Bodyweight, type=Full | KEEP [NORMAL for Bodyweight]
- Tuck Front Lever | equip=Bodyweight, type=Tuck | KEEP
- Ring Front Lever | equip=Rings, type=Full | KEEP [NORMAL for Rings]
- Ring Tuck Front Lever | equip=Rings, type=Tuck | KEEP

## Kneeling Arm Drill
tools ranked: Bodyweight
- Kneeling Arm Drill | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Clock Push-Up
tools ranked: Bodyweight
- Clock Push-Up | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Isometric Chest Squeeze
tools ranked: Bodyweight
- Isometric Chest Squeeze | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Zercher Squat
tools ranked: Barbell
- Zercher Squat | equip=Barbell | KEEP [NORMAL for Barbell]

## Cuban Press
tools ranked: Dumbbell
- Cuban Press | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Scaption
tools ranked: Dumbbell
- Scaption | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Doorframe Curl
tools ranked: Bodyweight
- Doorframe Curl | equip=Bodyweight | KEEP [NORMAL for Bodyweight]

## Calf Raise on a Dumbbell
tools ranked: Dumbbell
- Calf Raise on a Dumbbell | equip=Dumbbell | KEEP [NORMAL for Dumbbell]

## Back Bridge
tools ranked: Bodyweight
- Back Bridge | equip=Bodyweight | KEEP [NORMAL for Bodyweight]


# Drafters' doubts

## Doubts
1. Default words are not in the data: Flat (angle), Two Arms / Two Legs (side), Overhand (hand), Shoulder Width (stance), Regular / Full / Conventional (type), Plain (load on Pull-Up). The rules say "real axis words" but do not list them.
2. Name order: R6 says "tool + non-default values + base", but gym names put the value first ("Incline Dumbbell Bench Press"). Today's names also mix orders. I used side, position/angle, grip, tool, type, base. Please confirm.
3. Bench Press, EZ Bar: its only variant is Close-Grip. Either EZ Bar's default width is Close Grip (then the name becomes "EZ Bar Bench Press") or a normal needs adding.
4. R4 grip width whitelist (bars, pull-up, pulldown, row) excludes push-up, yet 8 push-up variants use width. I kept them.
5. R4 position whitelist lists only dumbbell shoulder press, calf raise and overhead triceps extension. Yet R1/R2 imply a Seated Barbell press, and the card has Seated Cable and Seated Kettlebell presses, Cable Crunch positions, and Lying Cable Curl. R5 also adds position to curls. I kept all with ??.
6. Shoulder Press: the default position for Cable and Kettlebell (Standing) and for Smith Machine and Machine (Seated) is my assumption.
7. Shoulder Press: "Alternating Seated Dumbbell Shoulder Press" names the default position (Seated). By R6 the name should drop it, but then it is the same as the plain Alternating name pattern; I kept the current name as is.
8. Bicep Curl: Bodyweight is always lit, so a Scrapper would open on Inverted Bicep Curl. The class table says "-" (the card's first tool, EZ Bar). Rule R1 and the table conflict once Towel is gone and Inverted is the only Bodyweight variant.
9. Crunch and Pull-Up: to match the class table (Cablemancer opens on Machine; Scrapper on Bodyweight), I ranked Machine above Bodyweight. This is not "most typical first".
10. Towel Bicep Curl: R3 says old ids become aliases, but the owner says "delete". No target variant exists. I marked DELETE.
11. Lat Pulldown merge (R7) removes the Machine tool. A user with only Machine lit falls back to Cable. The plan does not say which one to keep. I kept Cable (class table).
12. Crunch: no plain Cable Crunch existed. Kneeling is the usual form, so I renamed it. This changes a gym name that people know.
13. Romanian Deadlift: Bodyweight has only a one-leg variant, so "One-Leg Romanian Deadlift" is its normal. Kettlebell One-Legged Deadlift gains "Romanian" in its name.
14. Pull-Up: "Negative" sits under Load but it is a tempo. "Plain" is a poor default word for a pull-up.
15. Bicep Curl: R5 makes Incline Bench a position value, but R6 would compose "Incline Bench Dumbbell Bicep Curl". I kept "Incline Dumbbell Bicep Curl".
16. Lat Pulldown: "Close-Grip Reverse-Grip Lat Pulldown" is clumsy; no rule fixes the double "Grip".
17. One-Arm Row: the base name already holds the side value, so the side axis is hidden. It also overlaps with Bent-Over Row (Alternating) and with other rows; R7 does not say to merge it.
18. Deadlift: Trap Bar becomes a type value on Barbell; R3 lists it as "tool value or named type or merge". The plan does not pick one.
## Doubts
1. Naming vs normal position. The plan names the normal variant "Seated Dumbbell Shoulder Press" and the class table says "Standing Dumbbell", "Lying Machine". The rule "non-default values only" drops the default position. I followed the rule: "Dumbbell Calf Raise" (standing), "Machine Leg Curl" (lying), "Dumbbell Overhead Triceps Extension" (seated). Decide which one wins.
2. Name order is not defined for side, position, angle, tool, attach and type. I used [side] [position/angle] [tool] [attach] [type] base, which matches most old names.
3. Single-tool cards (Leg Press, Leg Extension): tool word in every name gives "One Leg Machine Leg Extension". I kept the old forms (Leg Extension without tool; Machine Leg Press with tool but Wide Stance Leg Press without). Inconsistent; needs a rule.
4. R4 whitelist: position only on dumbbell shoulder press, calf raise, overhead triceps extension. Lateral Raise (Seated, Lying), Leg Curl (Lying/Seated/Standing), Reverse Fly (Seated, Lying) and Hammer Curl Seated break it. Angle Incline on Lateral Raise is not on the R4 list. I kept them with ?? instead of deleting. Real lifts, so the whitelist may be incomplete.
5. Static and Bulgarian values on Lunge need name overrides ("Split Squat"). Without them the build makes "Static Lunge".
6. R1 rank vs "Bodyweight is always lit": Dip (and Pull-Up in the table) must rank Machine before Bodyweight so the Cablemancer opens on Machine. That breaks "most typical first". Lunge ranks Barbell first so the Paladin gets Barbell and the Bruiser gets Dumbbell; the table's "-" for the Cablemancer cannot happen because Bodyweight is always lit.
7. Lunge: Smith Machine normal is Static (Split Squat), not Forward. A Cablemancer with Smith lit and ranked below Bodyweight gets Bodyweight, so the old table row "Split Squat -> Smith" is lost. Check if intended.
8. "Butterfly" is a gym name for the machine fly. I renamed to "Machine Fly" (R6) and kept it as search word. Could stay as its own base name.
9. Leg Press Calf Raise: setup=Leg Press. R3 says tool value, named type, or merge. I made it type=Leg Press on Machine. Alternative: merge into Machine Calf Raise (Seated?) or delete.
10. Dip: setup=Bench has no rule. I made it type=Bench with an invented default word "Upright" for the type axis. Bench Dip may belong to R8 (own lift).
11. Bodyweight Triceps Extension leaves Skullcrusher (R8) but no target card is named in my part.
12. Default words for the side axis ("Both Arms", "Both Legs") and the stance axis ("Medium Stance") are not in the rules.
13. Single-value attach (Cable Rope on Hammer Curl and Overhead Triceps Extension): R2 says hide an axis with one value, but "Cable Rope Hammer Curl" is the gym name. I kept Rope in the name. Kneeling Cable has no known attach.
14. Skullcrusher: "One Arm Pronated/Supinated Dumbbell Triceps Extension" lack the word skullcrusher and may be overhead. I renamed them as Dumbbell Skullcrusher with a hand axis whose default (Neutral Grip) has no one-arm variant.
15. Seated Cable Row: the hand axis default word (Neutral Grip) is a guess. The old base name differs ("Seated Row Machine" -> "Seated Machine Row").
16. Hammer Curl type default word (Straight) and Hanging Leg Raise type default word (Straight Leg) are guesses. R9 says each card names its "no type" word but gives none for these.
17. Hammer Curl: R5 value is "Incline Bench" but the name keeps "Incline". One word per meaning is unclear here.
18. Barbell Rocking Calf Raise: unclear lift; kept as type Rocking.
19. Hyphen words: "One-Arm", "Single-Leg", "Reverse-Grip", "Wide-Grip", "Band-Assisted" became "One Arm", "One Leg", "Reverse Grip", "Wide Grip", "Band Assisted". R6 names only some of these.
## Doubts
1. Single-tool cards (Good Morning, Wood Chop, Chest-Supported Row): R6 says "tool + base", but today's names have no tool word, and Kettlebell Swing and Band Pull-Apart carry it inside the base. Rule for when the tool word drops is missing. I kept current names.
2. R4 position whitelist (dumbbell shoulder press, calf raise, overhead triceps extension) does not list Cable Chest Press Seated/Standing, Triceps Kickback Seated, Good Morning Seated, or Crossover pulley height. All kept, marked.
3. R4 angle whitelist does not list Inverted Row feet-elevated or Incline Front Raise. Kept.
4. "Feet-Elevated" is a gym word, but the axis value is Decline. Name rule per value is needed, as for Split Squat.
5. Reverse Grip: R6 says Reverse = underhand, but on Wrist Curl the "Reverse" variants are palms down. The default hand word for the wrist curl has no clean name (I wrote "Palms Up", not an official axis word).
6. Default words I had to pick: Step-Up type "Plain", Hack Squat stance "Shoulder Width", Crossover height "High", Straight-Arm Pulldown attach "Straight Bar", Front Squat hand "Clean Grip", T-Bar attach "Bar Only". None is in plan.md.
7. Ab Rollout: "Ab Wheel" is not in the tool list. I treated it as Bodyweight and kept the gym name "Ab Wheel Rollout" (R3 says gear becomes a tool value or a named type).
8. Ball tool covers both exercise ball and medicine ball (Russian Twist, Glute Bridge). The tool word in the name differs ("Medicine Ball", "Exercise Ball").
9. Cardio Machine: R3 makes the machine the type, but R9 says type holds ways of doing a lift. Five different machines on one card fit badly. Also the names have no "Machine" tool word.
10. T-Bar Row: R7 allows "chip or merge" for the handle. I chose the chip. Dropping "Lying" from the machine name may hide a real difference (chest-supported vs standing plate-loaded).
11. Move targets are open: Seated Close-Grip Barbell Curl to Bicep Curl (Barbell exists there?), Bodyweight Rear Delt Row to Inverted Row (needs a wide-grip value, not created), jump variants to a "jump card" that does not exist yet.
12. Floor Press: Alternating vs One-Arm Kettlebell not decided. Both kept.
13. Front Squat: "Double Kettlebell" is a count of tools, not an axis. Cross-Arm name order is unclear.
14. Chest Press: the normal Cable position (Seated or Standing) is a guess. I kept Seated, the current default.
15. Triceps Kickback: today's default is two-arm Dumbbell, but the usual gym form is one-arm bench-supported. I kept the current default.
16. Name style: hyphen in "One-Arm", "One-Leg", "Cross-Arm" vs words "One Leg" in R6. I used the hyphen form as in existing names.
## Doubts
1. R4 position whitelist excludes Leg Pull-In (Seated); kept with a doubt. Delete may be better.
2. R4 angle whitelist says "crunch"; unclear if Oblique Crunch is included (Decline Oblique Crunch kept).
3. Glute-Ham Raise (moved from Nordic Curl) has no target card; a new card is needed.
4. Lateral Bound (from Long Jump) has no named target card (Running Drill or a new Bound/jump card).
5. Towel Triceps Extension: "old ids become aliases" but no plain card exists to alias to.
6. Double Kettlebell Push Press renamed to Kettlebell Push Press, because Two Arms is the default value of the side axis. The word "Double" is not in the one-word list.
7. High Pulley Row: Kneeling is the only position, so the axis hides (R2) but stays in the name as a gym name.
8. Jumping Lunge: "Split Jump" is kept as a gym name that is not composed from the card base. R8/D90 may fold it into a jump card.
9. Running Drill: the type axis holds different drills, not ways of one lift (conflicts with R9). The card may need to split.
10. Possible duplicates not covered by the rules: Dumbbell Swing vs a Kettlebell Swing card, and Calf Raise on a Dumbbell vs the Calf Raise card (R7 spirit).
11. One-Arm / One-Leg naming: plan words say "One Arm" but existing names use "One-Arm"; the hyphen form is kept for names.
12. Single-tool cards (Landmine Press, Box Squat and others) show one tool. R1 needs a lit tool, so the first-tool fallback always applies.
