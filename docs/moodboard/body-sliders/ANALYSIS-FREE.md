# Body sliders and the bell curve, redone for the free sliders (D206)

Earlier: `ANALYSIS.md` (5-step sliders, "option B") and `USABILITY.md` (56 personas).
Simulation: `node docs/moodboard/body-sliders/sim-free.mjs [--rows]` (no packages, same 56 personas).
Analysis only. No file in `lib/`, `test/`, `assets/` or `tools/` was changed.

What changed with D206: HEIGHT moves in 1 cm (1.50 to 2.00 m), WEIGHT in 1 kg (50 to 200 kg, saved as `kg`), MUSCLE keeps 5 stops. The number is now the player's own. The picture still has 5 fat cells, 5 muscle cells and 5 height models.

## Short answer

1. **Keep the track linear. Do not bend it.** A bell track does not make 1 kg hittable (3.4 dp per kg at best, 0.8 at the heavy end), and it costs a thumb that jumps when the sex changes. Add **- and + buttons** (1 cm, 1 kg per tap) instead.
2. **The bell curve moves from the track to the picture and the defaults.** That is where it pays now.
3. **Fat picture from BMI, not from kg alone.** Today the picture matches how the person looks for 13 of 56 personas (23 %) and is too thin for 43. With the BMI rule: 50 of 56 (89 %), all 56 within one step.
4. **Height picture per sex.** Today 61 % of women get the "short" model and none gets the two tall ones. With per-sex anchors each sex uses all five (about 10 / 27 / 26 / 27 / 10 %).
5. **Defaults at the mean per sex**: 1.75 m and 80 kg (man), 1.62 m and 68 kg (woman). Today it is 1.75 m and 125 kg for both.
6. No new art. About 5 Dart files and 3 test files.

## 1. The track: bell or linear?

### Can a finger hit 1 cm or 1 kg?

The track is about 230 dp on the 360 dp phone. One dp is 0.16 mm on this phone.

| Slider | Range | dp per unit | In mm | Hittable by drag? |
|---|---|---|---|---|
| HEIGHT | 50 cm | 4.6 dp per cm | 0.7 mm | Just. About half the tries land on the cm; the rest are 1 cm off. |
| WEIGHT | 150 kg | 1.5 dp per kg | 0.24 mm | No. A finger slips 2 to 4 dp when it lifts: 1 to 3 kg off, every time. |

The live number helps while the finger is down. The error comes when the finger lifts (the thumb rolls a little). So **1 kg is not hittable on any track of this width**, and the owner's wish ("my own weight") needs a fine control, whatever the track is.

### What a bell track would give

Tested: a "half linear, half bell" track (half of the width follows the population curve per sex, half stays even; this is the mild form the research in `ANALYSIS.md` advises).

dp per unit along the track (men):

| HEIGHT, cm | 150 | 160 | 168 | 175 | 182 | 190 | 200 |
|---|---|---|---|---|---|---|---|
| linear 1.50-2.00 | 4.6 | 4.6 | 4.6 | 4.6 | 4.6 | 4.6 | 4.6 |
| bell | 2.3 | 3.1 | 6.3 | 8.4 | 6.3 | 3.1 | 2.3 |

| WEIGHT, kg | 50 | 60 | 70 | 80 | 90 | 100 | 120 | 150 | 200 |
|---|---|---|---|---|---|---|---|---|---|
| linear 50-200 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 |
| linear 40-160 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 |
| bell 50-200 | 1.2 | 2.2 | 3.2 | 3.4 | 2.8 | 2.0 | 1.1 | 0.8 | 0.8 |

Fine adjustments needed after the drag (56 personas; "slip" is how far the finger rolls on lift: 2 dp careful, 4 dp normal; one unit off = one tap on - or +):

| Track | Median dp per unit | Worst | Taps, slip 2 dp: mean (worst) | Taps, slip 4 dp: mean (worst) | Lands on the value, slip 2 dp |
|---|---|---|---|---|---|
| HEIGHT linear 1.50-2.00 | 4.6 | 4.6 | 0.4 (0.4) | 0.9 (0.9) | 56 of 56 |
| HEIGHT linear 1.40-2.00 | 3.8 | 3.8 | 0.5 (0.5) | 1.0 (1.0) | borderline for all |
| HEIGHT bell | 6.3 | 2.3 | 0.4 (0.9) | 0.9 (1.7) | 38 of 56 |
| WEIGHT linear 50-200 | 1.5 | 1.5 | 1.3 (1.3) | 2.6 (2.6) | 0 of 56 |
| WEIGHT linear 40-160 | 1.9 | 1.9 | 1.0 (1.0) | 2.1 (2.1) | 0 of 56 |
| WEIGHT bell | 2.8 | 0.8 | 1.0 (2.5) | 1.9 (5.1) | 0 of 56 |

These are estimates from dp per unit, not a test with people.

Reading:

- **HEIGHT:** the bell gives nothing on average (0.4 against 0.4 taps). It helps the middle and hurts the 18 personas at the ends.
- **WEIGHT:** the bell saves about a third of a tap on average (1.3 to 1.0). A plain narrower range (40 to 160 kg) saves the same, with no bend. The bell makes the heavy end worse: 5 taps for the 150 kg persona.
- With the bell, nobody lands on the exact kg either. The fine control is needed in both cases.

Other costs of the bell track:

- The curve is per sex. A flip of the sex moves the thumb while the number stays. Or the number moves while the thumb stays. Both look like a fault.
- The thumb's place no longer says "how tall". 1.90 m sits near the end, next to 2.00 m.
- The Flutter `Slider` is linear. A bent one needs a table and its inverse in `_BodySlider`, and new tests.

**Verdict: linear track.** The bell was right for 5 stops, where it only moved labels. On a free slider it buys 0 to 0.3 taps and costs predictability.

### The fine control

- **- and + buttons, one on each side of the number** (the label row: `HEIGHT        - 1.75 M +`). One tap is 1 cm or 1 kg; holding repeats. They take no width from the track. They need a 40 dp touch area, so the label row grows a little: check the body card height (D202, `test/body_card_scale_test.dart`).
- A number field (tap the number, type it) is the exact way, but the keyboard covers the lifter and it is the only text entry on this card. About 5 to 6 taps against 1 to 3. Not needed if - and + exist. Keep it as a later wish.
- Typical use then: drag near the value, 0 to 1 tap for HEIGHT, 1 to 3 taps for WEIGHT.

### Defaults and ranges per sex

| | Now | Proposed |
|---|---|---|
| Default, man | 1.75 m, 125 kg | 1.75 m, 80 kg |
| Default, woman | 1.75 m, 125 kg | 1.62 m, 68 kg |
| Median distance to the persona's own weight | 43 kg (men), 57 kg (women) | 15 kg, 12 kg |
| Median distance to the own height, women | 13 cm | 6 cm |
| HEIGHT range | 1.50-2.00 m | the same now; 1.40-2.00 m later (optional) |
| WEIGHT range | 50-200 kg | 40-160 kg |

- 125 kg at 1.75 m is BMI 41. The default must be the mean, or the first picture under the new fat rule is the fattest body.
- **The default weight needs no new state.** A character that has not touched WEIGHT has no `kg`. Show `26 x m x m` for it (the average band, see section 2): 80 kg at 1.75 m, 68 kg at 1.62 m. It follows HEIGHT until the player sets a weight, then it is theirs and stays.
- **Default height per sex:** 50 for a man (1.75 m), 24 for a woman (1.62 m). When the sex flips and the height is still the old default, it moves to the new default. A height the player has set stays.
- **One range for both sexes.** The numbers are the player's own, so a sex flip must not change them. Per-sex ranges would.
- **Weight 40-160 kg:** about 5 % of US women are under 50 kg (more in Europe), and 2 of the 56 personas (45 and 48 kg) cannot enter their weight today. Over 160 kg is 3 men in 1,000. The narrower range also gives 1.9 dp per kg. If the owner wants strongmen in, keep 200 at the top (40-200: 1.4 dp per kg).
- **Height 1.40 m:** 4 % of women are under 1.50 m (1 persona). It changes what the saved 0..100 means, so it is a later, optional step (save `cm` like `kg`).

## 2. Which picture for which numbers

The picture has 5 fat cells, 5 muscle cells, 5 height models, for each sex. The number picks the nearest one.

### Fat cell: BMI with a muscle correction (rule b3 in the simulation)

```
bmi  = kg / (m x m)
lean = bmi / factor          factor by MUSCLE stop 1..5: 1, 1, 1, 1.05, 1.10
fat stop = the nearest band of 19, 22, 26, 31, 38
```

| Fat cell | 1 thin | 2 lean | 3 average | 4 heavy | 5 very heavy |
|---|---|---|---|---|---|
| lean BMI | up to 20.5 | 20.5 to 24 | 24 to 28.5 | 28.5 to 34.5 | over 34.5 |

The same bands for both sexes. They are the bands of `ANALYSIS.md` W-C; the cut points are the midpoints. A value exactly on a cut point takes the lower cell (as `nearestStop`).

In kg, where each cell starts (MUSCLE on stops 1 to 3; on stop 4 all numbers are 5 % higher, on stop 5 10 % higher):

| Man | lean from | average from | heavy from | very heavy from |
|---|---|---|---|---|
| 1.60 m | 53 | 62 | 73 | 89 |
| 1.70 m | 60 | 70 | 83 | 100 |
| 1.75 m | 63 | 74 | 88 | 106 |
| 1.80 m | 67 | 78 | 93 | 112 |
| 1.90 m | 75 | 87 | 103 | 125 |
| 2.00 m | 82 | 96 | 114 | 138 |

| Woman | lean from | average from | heavy from | very heavy from |
|---|---|---|---|---|
| 1.50 m | 47 | 54 | 65 | 78 |
| 1.57 m | 51 | 60 | 71 | 86 |
| 1.62 m | 54 | 63 | 75 | 91 |
| 1.67 m | 58 | 67 | 80 | 97 |
| 1.76 m | 64 | 75 | 89 | 107 |

For comparison, today (kg alone, every height, both sexes): lean from 69 kg, average from 107, heavy from 144, very heavy from 182. A 1.75 m man of 100 kg is drawn "lean".

The tall 90 kg man of the question: at 1.95 m, BMI 23.7, he is drawn lean (cell 2). A 1.65 m man of 90 kg is BMI 33, drawn heavy (cell 4). Today both are the same cell.

**Muscle interaction.** Muscle weighs. A strong lifter has a higher BMI at the same fat, so on the two strong MUSCLE stops the BMI is divided by 1.05 and 1.10 before the band is picked. What the player sees: same kg, MUSCLE up to "strong" can make the body one step leaner. That is true to life. The lower three stops (the default too) do nothing, so the default body at the default weight is the average cell.

**What moves the fat cell now:** WEIGHT (as today), HEIGHT (taller at the same kg is leaner) and the two top MUSCLE stops. The number never moves by itself any more, which was the main fault of option B in `USABILITY.md` (41 % had to re-adjust). Now only the picture reacts, and in the direction a person expects.

### Height model: the nearest anchor per sex

| Height model | 1 short | 2 | 3 middle | 4 | 5 tall |
|---|---|---|---|---|---|
| Man, anchor | 1.60 | 1.70 | 1.75 | 1.80 | 1.90 |
| Man, range | up to 1.65 | 1.66-1.72 | 1.73-1.77 | 1.78-1.85 | 1.86 and over |
| Woman, anchor | 1.48 | 1.57 | 1.62 | 1.67 | 1.76 |
| Woman, range | up to 1.52 | 1.53-1.59 | 1.60-1.64 | 1.65-1.71 | 1.72 and over |

These are the "option B, rounded" stops of `ANALYSIS.md`: now they pick the picture, not the label. A tie takes the lower model (as `nearestStop`).

| Share of real people per model | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Men, today (linear, 1.50-2.00) | 1 % | 19 % | 61 % | 19 % | 1 % |
| Women, today | 22 % | 61 % | 17 % | 0 % | 0 % |
| Men, per-sex anchors | 10 % | 27 % | 26 % | 27 % | 10 % |
| Women, per-sex anchors | 9 % | 27 % | 28 % | 27 % | 9 % |

Today the average woman (1.62 m) is drawn on the "short" model and no woman reaches the two tall ones. With the anchors the middle model is the average of each sex.

### Saved characters

- **A save with no `kg`** (every save before D206, and a new character that has not touched WEIGHT): keep its fat cell. Show `band x m x m` as its weight (80 kg for the middle cell at 1.75 m, not 125). Same picture, new number, as `ANALYSIS.md` already advised. The thumb then starts where the picture is, so the first touch does not make the body jump.
- **A save with `kg`** (only since D206, today): the picture follows the new rule. It can change (125 kg at 1.75 m becomes the fattest cell, which is right).
- **Height of old saves:** the new anchors would redraw some saved bodies (a woman left on the old default 1.75 m would become "tall"). To keep the picture, move the saved height once to the anchor of its old model (woman 1.75 to 1.62 m; man 1.63 to 1.60 m). This needs one small marker in the save so it happens once. Owner's call: keep the picture (my advice) or keep the number.

## 3. The numbers (56 personas, `sim-free.mjs`)

### Exact height and weight

| | 5 steps, old labels | 5 steps, option B | Free sliders now | Free, range 1.40-2.00 m and 40-160 kg |
|---|---|---|---|---|
| Both numbers exact (5 steps: within 3 cm and 5 kg) | 8 (14 %) | 35 (63 %) | 54 (96 %) | 56 (100 %) |

Outside today's range: W01 (45 kg) and W26 (1.45 m, 48 kg). "Exact" means the value exists on the slider; reaching it by drag alone is section 1.

### Fat picture equals how the persona looks

| Rule | Exact | Within 1 cell | Drawn heavier / lighter | Men | Women | Muscular (14) |
|---|---|---|---|---|---|---|
| a: kg alone (now) | 13 (23 %) | 38 (68 %) | 0 / 43 | 9 of 28 | 4 of 28 | 2 of 14 |
| b1: BMI | 49 (88 %) | 56 (100 %) | 5 / 2 | 24 | 25 | 10 |
| b2: BMI, muscle factor on all stops (0.97 .. 1.12) | 45 (80 %) | 56 (100 %) | 4 / 7 | 23 | 22 | 10 |
| **b3: BMI, factor on the 2 strong stops (proposed)** | **50 (89 %)** | **56 (100 %)** | 2 / 4 | 25 | 25 | 11 |
| b4: b3 with women's bands 1 point lower | 52 (93 %) | 56 (100 %) | 3 / 1 | 25 | 27 | 12 |
| for reference: option B at 5 steps (`USABILITY.md`) | 40 (71 %) | 55 (98 %) | 11 / 5 | | | 7 too heavy |

- Today's rule is the same 23 % as the old 5-step labels: free sliders fixed the number, not the picture. 43 of 56 are drawn thinner than they are; a woman needs 107 kg to get the "average" body.
- BMI does almost all of the work (23 % to 88 %). The muscle correction adds one persona overall and one among the muscular. It is small, but it is one line and it is physically right. The factor on all stops (b2) is worse: it shifts people at the default MUSCLE.
- b4 scores best, but the gain is 2 personas and the "looks like" labels are my own judgement. Not worth separate bands per sex.
- The 6 misses of b3, all by one cell: M03 short muscular 75 kg (drawn average, looks lean), M10 (drawn average, looks heavy), M12 100 kg untrained (drawn very heavy, looks heavy), W03 and W08 (drawn thin, look lean), W07 (drawn average, looks heavy).

### Height model

37 of 56 personas (21 women, 16 men) get a different height model with the per-sex anchors. There is no "looks like" label for height; the population table in section 2 is the measure.

### Effort

See the table in section 1. In short: HEIGHT lands within 0 to 1 cm on a linear track; WEIGHT is 1 to 3 kg off on every track, bell or not.

## 4. Recommendation

**What to build, in this order.**

1. **The picture rules** (the big gain, nothing changes on screen but the lifter).
 - Fat cell from BMI with the muscle correction. Height model from the per-sex anchors.
 - A character with no picked weight shows `band x m x m` kg.
 - Files: `lib/game/rules.dart` (the two rules, the bands, the anchors), `lib/game/model.dart` (the weight shown, the save marker), `lib/views/sprite.dart` (4 places that pick the cell or the height model), `lib/views/head_editor.dart` (1 line). Tests: `test/body_slider_steps_test.dart`, a few lines in `test/app_test.dart`.
2. **Defaults and the weight range.**
 - A woman starts at 1.62 m; the flip rule for an untouched height. Weight 40-160 kg.
 - Files: `lib/game/rules.dart` (constants), `lib/views/setup.dart` (the sex flip). Same tests.
3. **The - and + buttons** on HEIGHT and WEIGHT.
 - A mockup page first (it is a design change), then `lib/views/setup.dart` (`_BodySlider`) and its tests; check the body card height in both flows (first setup and profile -> BODY) on the phone.
4. **Optional, later:** height down to 1.40 m (save `cm`); a typed number.

**What not to build:** a bell-curve track.

**Cost:** no new art. 5 Dart files (`rules.dart`, `model.dart`, `sprite.dart`, `setup.dart`, `head_editor.dart`), 2 to 3 test files, one decision row (next free: D207). Steps 1 and 2 are small and have no layout risk. Step 3 is the only one that touches the card layout.

## 5. Questions for the owner

1. Old saves: keep the picture and change the number (my advice), or keep the number?
2. Weight range: 40-160 kg, or keep 200 at the top for the heaviest lifters?
3. The - and + buttons beside the number: fine, or the typed number instead?
4. Look at the five fat cells: is cell 3 "average" and cell 5 about BMI 38? The bands 19, 22, 26, 31, 38 follow from that (the same open question as in `ANALYSIS.md`).
5. The mean: 1.75 / 1.62 m (as before), or 1.78 / 1.65 m (young Europeans)? It moves the defaults and the height anchors by 3 cm.
