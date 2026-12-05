# Body sliders: usability test of the new label logic

Prototype: `try.html` (serve: `node .claude/serve-repo.js 8139`, open `http://localhost:8139/docs/moodboard/body-sliders/try.html`).
Simulation: `sim.mjs` (`node docs/moodboard/body-sliders/sim.mjs [--rows]`, no packages).
Logic tested: ANALYSIS.md section 7. Nothing in `lib/`, `test/`, `assets/`, `tools/` was changed.

## Method

- 56 personas (28 men, 28 women), height 1.45-2.00 m, weight 45-150 kg, including gym types (short muscular, tall thin, heavy strong, basketball / volleyball tall, powerlifters, obese, thin). Each has a hand-labelled "looks like" fat stop (thin ... very heavy) and muscle stop. These labels are my judgement, so "picture type" numbers are soft; the height/kg numbers are exact.
- The simulated user knows own height and weight, wants "a lifter like me", sets HEIGHT, then WEIGHT (then MUSCLE), and picks the label nearest to the real number.
- OLD = 1.50..2.00 m and 50..200 kg, same for both sexes, kg independent of height. NEW = per-sex height stops, weight = band (19, 22, 26, 31, 38) x label height squared.
- The picture is the same in both logics (stop -> atlas cell), so the picture "type" test asks: does the fat stop the user ends up on equal the fat stop they look like?

## Results (56 personas)

| | OLD | NEW |
|---|---|---|
| height within 3 cm | 36 (64 %) | 43 (77 %) |
| weight within 5 kg | 17 (30 %) | 45 (80 %) |
| both within 3 cm and 5 kg | 8 (14 %) | 35 (63 %) |
| cannot be matched (over 5 cm or over 10 kg off) | 32 (57 %) | 10 (18 %) |
| median gap | 2.5 cm, 8 kg | 2.0 cm, 3 kg |
| worst gap | 5.5 cm, 18 kg | 14 cm, 34 kg |
| picture fat stop equals how they look | 13 (23 %) | 40 (71 %) |
| picture fat stop within 1 stop | 38 (68 %) | 55 (98 %) |
| picture heavier / lighter than the person | 0 / 43 | 11 / 5 |
| slider moves from default (HEIGHT + WEIGHT; with MUSCLE) | median 2 (3) | median 2 (3) |
| personas outside the labelled height range | 1 | 11 (20 %) |

Men only: weight within 5 kg 32 % old, 71 % new. Women only: 29 % old, 89 % new (old default 125 kg and 1.75 m are far from every woman).
Muscular personas (muscle 3-4, 14 of them): weight within 5 kg 36 % old, 71 % new; picture heavier than they look: 7 of 14 new (0 old, where it is lighter instead).
Very heavy looks (6): within 5 kg 33 % both; new worst 34 kg.
End heights (13 personas under 1.55 m or over 1.90 m / 1.76 m for women): within 3 cm 69 % old, 38 % new. This is the one area where NEW is worse.

### HEIGHT then WEIGHT, or the other way

- UI order HEIGHT first, then WEIGHT: nobody has to re-adjust (0 of 56). The kg labels were already fixed when WEIGHT was touched.
- WEIGHT first, then HEIGHT (a user who jumps around, or changes HEIGHT later): 23 of 56 (41 %) have to move WEIGHT again, because the label under the same stop moves. One HEIGHT stop moves the kg of one WEIGHT stop by 4 to 10 kg (men +9, +4, +5, +10 kg for the average band; women +7, +4, +4, +8). OLD never does this (0 %), but OLD is also wrong by 8 kg median.
- Sex flip with stops kept: HEIGHT 1.75 -> 1.62, the average kg 80 -> 68, the whole kg row drops 10 to 13 kg. A user who flips to fix a mis-tap sees both numbers change under their finger.

### Worst cases (NEW)

| Persona | Real | Shown | Problem |
|---|---|---|---|
| W24 very tall woman | 1.90 m, 80 kg | 1.76 m, 81 kg | 14 cm lower; the last label says 1.76, she is far above |
| M16 / M17 2.00 m men | 2.00 m | 1.90 m | 10 cm |
| M19 1.50 m man | 1.50 m | 1.60 m | 10 cm taller than real |
| W17 volleyball 1.85 m | 1.85 m | 1.76 m | 9 cm |
| M14 150 kg, 1.75 m | 150 kg | 116 kg | 34 kg; top band is BMI 38, he is BMI 49 |
| W13 125 kg, 1.63 m | 125 kg | 100 kg | 25 kg |
| M28 tall heavy strong 1.92 m, 125 kg | 125 kg | 137 kg | 12 kg (picture is heavier than he looks) |
| M12 heavy untrained 1.70 m, 100 kg | 100 kg | 90 kg | 10 kg |
| M03 short muscular 1.63 m, 75 kg | 75 kg | 79 kg | the nearest kg is a heavier fat stop (type 2 stops too heavy: BMI 28 is average-heavy but he is lean and muscular) |
| M04 short bodybuilder 1.65 m, 92 kg | 92 kg | 97 kg | height label is 5 cm off and weight 5 kg |

Old logic worst cases are spread widely: the kg row (50, 88, 125, 163, 200) gives a median 8 kg gap and 18 kg at worst for a 70 kg person, and a woman of 68 kg gets 50 or 88.

## Heuristic walkthrough (Nielsen), on `try.html`

1. **Visibility of system status (good, with one gap).** Both labels are live and the value is shown while dragging. Gap: when HEIGHT moves, the kg under WEIGHT changes with no sign that it moved. In the prototype a pink line says "WEIGHT label moved: 80 -> 84 KG"; the app has no such line. A user who set WEIGHT to the exact kg, then touches HEIGHT, silently loses it. Severity 3.
2. **Match with the real world (mixed).** Metres and kg are the user's own words (good). But the kg is not "my weight at my height": it is the body-type band at the stop's height, which is not the user's real height whenever the stop is 2-5 cm off. Severity 2.
3. **User control and freedom (good).** Stepped stops, undo by sliding back. The sex flip changes both numbers and cannot be undone by the slider (the stop stays). Severity 2.
4. **Consistency (problem).** The WEIGHT row changes when a different row moves, while the HEIGHT and MUSCLE rows never change when another one moves. Severity 3. The kg does not change when MUSCLE moves, though a muscular lifter weighs more. Severity 2.
5. **Error prevention (problem at the ends).** HEIGHT ends at 1.90 (men) or 1.76 (women) with no sign that taller people exist. 11 of 56 personas (20 %) are outside the range; a 1.90 m woman reads 1.76 and may think the tool is broken. The same for the top weight: 150 kg shows 116 kg. Severity 3.
6. **Recognition over recall (good).** Labels sit under the track as ticks, all five visible.
7. **Flexibility.** Not needed here, and "type my numbers" is only in the prototype.
8. **Aesthetic and minimal (good).** Three rows, five stops.
9. **Recover from errors.** There is nothing to recover: any stop is valid. But the user cannot tell that the kg label is "band x height" and so cannot see why it moved. A short word with the kg fixes this (see fixes).
10. **Help.** None needed if labels are honest.

Specific tests asked for:

- **The kg label moving when HEIGHT moves:** works if HEIGHT is set first (0 re-adjustments). Fails for anyone who sets WEIGHT first or comes back to HEIGHT later (41 %). The change per step is 4-10 kg, as much as the 5 kg tolerance, so it is noticeable. Confusing moment, mild: "I did not touch weight".
- **End stops for very tall / short / heavy:** the worst finding. Over 1.90 m or under 1.60 m (men), 1.76 / 1.48 (women), and BMI above about 38, no label is near. The user cannot know how far to trust the picture.
- **The sex flip changing the number:** 1.75 -> 1.62 and 80 -> 68 kg. Predictable once the user knows the labels are per sex. Confusing for someone who sets everything first and picks the sex last (the natural order is sex first, as the card shows it first).
- **Muscular person with kg above the band:** the nearest-kg pick lands one fat stop too heavy: 7 of 14 muscular personas get a heavier picture than they look. A short 75 kg lifter reads 79 kg at the "heavy" stop. Muscle weighs more and the label does not know it. Alternatively they pick by looks and the kg is wrong: with type-first picking, only 50 % of muscular personas see a kg label within 5 kg of the real one.

## Verdict

**Usable, clearly better than today, with three label fixes needed.** In the middle of the range it works: 63 % of personas get both numbers within 3 cm and 5 kg (14 % today), and 98 % land within one fat stop of how they look. Unmatched drops from 57 % to 18 %. It is worse than today in one place: the height ends (38 % within 3 cm against 69 % for the 13 end-height personas), and the heavy end.

## Fixes (simulated where marked, all in `sim.mjs`)

1. **End labels "1.90+" and "1.60-" (women "1.76+", "1.48-").** Not a numeric fix; it makes the 11 out-of-range personas (20 %) understand the cap instead of seeing a wrong number. Also "VERY HEAVY" end for the weight. Cheap: label only. Recommended.
2. **WEIGHT label as the body-type word with kg ("LEAN 58 KG").** Tells the user the stop is a build, so the kg moving with HEIGHT is explained, and a user who picks the picture by looks (type-first) is not told a "wrong" kg. Type-first users: 64 % see a kg within 5 kg. Recommended.
3. **Muscle adds kg (x0.97, 1.0, 1.04, 1.08, 1.12, user order HEIGHT, MUSCLE, WEIGHT).** Simulated (`newMuscle`): picture heavier than the person falls from 11 to 6, unmatched from 10 to 9, among muscular personas weight within 5 kg rises 71 % to 86 %. The price is that the kg now depends on two rows. Worth doing only with fix 2 and with the WEIGHT row below MUSCLE, or after the new 5 x 5 bodies exist (ANALYSIS.md, W-D).
4. **Top weight band 45.** Simulated (`newBand45`): does not help. Weight within 5 kg falls 80 % to 75 % and unmatched rises 10 to 14, because the gap between band 31 and 45 is too wide. Only 3 of 56 personas are above BMI 38. Keep 38, show "VERY HEAVY".
5. **Row order and a cue.** Keep HEIGHT above WEIGHT. When HEIGHT or MUSCLE moves, show the WEIGHT label change briefly (the prototype's pink line). Do not show a stale kg.
6. **Sex first.** Put the sex choice before the sliders, so the flip is not done after the numbers.
7. **Maybe widen the ends:** 1.55 / 1.95 (men) and 1.45 / 1.80 (women) as end labels. This moves the 10 cm gaps to 5 cm, but costs the "every stop is a body real people have" rule. Optional; the "+/-" labels already tell the truth.
