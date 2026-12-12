# Open questions (one line each: body, rows, columns, what)

Worker notes from Step 1b. Not changed by the tool; Step 2 material.

- M30, row 85, columns 75-76: today's right thigh is 1 px wider than the mirror of the left, so it sticks out 1 px past the (symmetric) hem. Rule H and R-8 use the left thigh. Also seen on the other bodies in the forecast (`rightThighOutPx` up to 10 on F43).
- M30 and M40, outer edge of the arm: one-row steps at the taper row 49 (rows 48-49) and at the wrist (rows 75-76): the planned 1 px steps of the rule meet the rounding of the shoulder turn. They are in the approved trial too. A taper row chosen where the turn steps (48 or 50 for M30) would remove them; not done, M30 must match the trial.
- M30 (rows 45-46) and M40 (rows 59-60 and 68): short 3 px pockets between arm and belly (rule R4 allows them and reports them).
- Right shoulder, rows 33-34, all bodies: today's art has torso ink "ears" there that the left side lacks (the left ones were labelled arm). The mirror removes the ones that no longer touch cloth. The shoulder top outline at rows 33-35 is still today's, one step different left and right (rows 0-33 are not touched).

## NEW bodies (plan NEW-PLAN.md, Step N1). For the owner, at the trial stop.

- All 50, rows 76-83: the NEW hand is 1-4 px wider than the wrist and steps out on the outer side. The old rule R3b said the hand never steps out. The plan keeps the NEW pixels. Keep, or fix later?
- 44 bodies (all but `M00 M01 M10 M11 F10 F11`), rows 56-76: the NEW forearm gets thinner on its inner side and steps out 1-5 px around the belly. The old rule was "arm hangs straight, belly in front". The plan keeps the NEW pixels. Keep?
- 23 bodies (`M11 M41`, 21 females; `F41` 6 px, `F40 F42 F43 F44` 5 px), rows 86-94: the thigh is wider than the shorts hem, and this shows at rest below the hand. The plan only adds a hidden hem flare for the lifted arm. Should the picture at rest change too (it would change the NEW bodies and the outfit layers)?
- `M34 M43 M44` and every body in an overhead press: a raised arm leaves the 104 x 128 cell (up to about 30 px to the side, hands above the head). How big may a moving lifter be on the screen: a bigger canvas around the same body, or a smaller body?
- `assets/body/parts/` (today's parts, Step 1 and 1b) and the pages `parts-view.html`, `arms-view.html`: keep as a record, or remove once the NEW parts are approved?

### Owner's answers (NEW bodies), 2026-12-05
- Hand 1-4 px wider than the wrist: KEEP.
- Forearm stepping out around the belly: KEEP.
- Thigh wider than the shorts hem at rest (23 bodies): FIX at rest too (changes the NEW bodies and the outfit layers).
- Raised arm leaving the cell: BIGGER FRAME, the body stays the same size on screen (like the press arm frames already do).
- Today's parts and pages (parts/, parts-view, arms-view): KEEP as a record.

### Worker notes, N1.0 trial (M04, F44), 2026-12-05
- Row 32, x 65-67 (M04, F44; the same 3 px on 12 more bodies: M14 M24 M33 M34 M43 M44 F04 F14 F24 F33 F34 F43, x position varies): the NEW art has skin on the right shoulder where the left has ink (36-38). Shape-wise the picture is symmetric, but the labelling made head and torso 3 px off. Fixed with a relabel box (right skin to the torso), noted in the entry. Needed for the other 12 bodies in their batch.
- F44 (and all 23 hem bodies): the hem flare lies completely behind the hand at rest, so "fix the hem at rest" changes no pixel you can see; the shorts part carries the flare for the moving arm. Is that what you wanted, or should the thigh/hand corner look different at rest too?
- M04: the widest gap beside the waist measures 9 px here (plan said 10: the old measure also used the mirrored right torso edge). No action.
- Raise 90 forecast: 8 bodies still fail N-6 (M03 M11 M12 M42 F12 F33 F42 F43, 2-14 px touch empty space beside the lifted arm). Not tuned; a rule decision for the owner at that batch.

## Moves (N2). For the owner, at the trial stop (plan: docs/moodboard/lifter-anim/MOVES-PLAN.md)

- Press, all bodies with thick arms (`M04` worst): the NEW arm is too short to hold a bar above the head. P1 (default on the page): the arm stretches 6 px at most and the bar ends at the top of the head, behind it. P2: the prototype's rule, the arm stretches until the bar is 6 px above the head (`M04`: 13 px, a third longer). Which one, or a third way (a smaller head room, a narrower grip)?
- Curl: drawn with the forearm folding toward the viewer (it gets shorter, then stands up in front of the upper arm; nothing is turned). The other way is a forearm swinging out to the side (turned pixels, works only with dumbbells). Is the fold right?
- Curl gear: the same frames with a barbell or with two dumbbells. Cards: `Barbell_Curl` (bar) and `Dumbbell_Bicep_Curl` (dumbbells). Should the close ones play it too: `Reverse_Barbell_Curl`, `EZ-Bar_Curl` (drawn with a straight bar), `Close-Grip_Standing_Barbell_Curl`, `Wide-Grip_Standing_Barbell_Curl` (same grip width as the others), `Hammer_Curls`, `Standing_Dumbbell_Reverse_Curl`?
- Press with dumbbells: the gear is drawn by the app, so `Standing_Dumbbell_Press` could play the press with two dumbbells. Wanted? (`Barbell_Push_Press` stays out, as you said in D225.)
- Lateral raise: only `Side_Lateral_Raise` plays it. The arms stop just under shoulder height (84 degrees) with a soft elbow. Right height?
- Lateral raise, wide bodies: the dumbbells reach up to 28 px left of the body cell. Should the lifter step aside or the scene make room, as the press does with its step to the right?
- Flex: today's flex is a 350 ms squash on a logged set, no arm pose. The new double biceps pose takes 1.4 s. Where should it play: on every logged set (with the squash), only on a record, or somewhere else? Is 1.4 s right?
- Outfits, until N4: a raised arm's shoulder cap is skin drawn over the outfit's shoulder (30 px on `M04`, 78 px on `F44`). Fine for the trial, or must sleeves come before the moves go to all 50 bodies?
- Seen while building the trial (not in the plan): (a) V-1 fails by 4 px per body: hidden ink corners of the thigh, shin and shoe parts stick out beside the leg when hidden pixels are drawn into the still body (M04: 30,97 / 73,97 / 31,104 / 72,104). (b) Curl V-5 fails: frames 0 and 1 are the same picture (bend 12 does not shorten the forearm) and the pixel count jumps 15 % and 23 % on frames 2 and 3 (the short forearm, a stump). (c) Press: the forearm stretch (3 rows on P1) is on every frame, not only from brow to lockout. (d) The "lifter stays / steps aside" frame on the raise page is 240 index px wide (360 dp phone at 3 dp per art px) with the body cell at its left edge: a guess of the scene's lifter area. (e) Tiny empty pockets (V-2): raise f7 M04, raise f1 F44, curl-side F44; boxed-in pixels: curl f7. Nothing tuned.

### Owner verdicts (Moves N2), 2026-12-05
- Curl: "biceps curls look good" (as shown on moves.html; which forearm variant, fold or side swing, not stated: assume the default view, fold).
- Flex: SKIPPED for now (owner, 2026-12-05). Turning parts cannot show the arm twist of a double biceps; later step: a hand-drawn peak pose for the extremes, in-betweens from parts. The app keeps today's squash flex.
- Picks (owner, 2026-12-05): press P2 (arm stretches until the bar clears the head); press elbow TUCKED; lateral raise 90 degrees; raise arm BEHIND the body. Curl approved (fold). Flex skipped. Not answered yet, defaults used until the owner says: Standing Dumbbell Press not added; raise room = wider lifter area; curl cards = Barbell_Curl + Dumbbell_Bicep_Curl only; bare shoulder cap fine until N4.
