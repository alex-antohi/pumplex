# Body sliders and the bell curve: analysis

Page: `docs/moodboard/body-sliders/index.html` (serve the repo, open `http://localhost:8139/docs/moodboard/body-sliders/index.html`).
Research and analysis only. No file in `lib/`, `test/`, `assets/` or `tools/` was changed.

The owner's question: does a slider that follows the Gauss bell exist in UI / UX? Few people are 2 m or 1.5 m, most are around 1.7 m. What would it do to the body sliders and to the body sizes?

## Short answer

1. **Yes, it exists.** It is called a non-linear, biased or quantile scale. It is tested and recommended for price filters, where the values bunch up. It is rare in character creators: they use plain sliders with no unit, a believable range and the default in the middle.
2. **With 5 stops the bell is not a curve any more. It is two choices: where the middle is (per sex) and how far the ends go.** The track always shows 5 even stops; only the number on the label changes.
3. **Today's labels are far wider than both the people and the art.** The label says 1.50 to 2.00 m (plus or minus 14 %). The art changes by 4 rows of 64 (plus or minus 6 %). Real men within plus or minus 2 SD are 1.60 to 1.90 m (plus or minus 8.6 %). For a woman the default 1.75 m is taller than 97 of 100 women, and two of her five stops fit almost nobody.
4. **Weight is worse than height.** The default stop says 125 kg. At 1.75 m that is BMI 41. Three of the five stops (125, 163, 200 kg) are above 94 of 100 men.
5. **Recommended:** bell stops per sex for height (men 1.60, 1.70, 1.75, 1.80, 1.90; women 1.48, 1.57, 1.62, 1.67, 1.76), weight from BMI-like bands times the height, the art keeps its even pixel steps, saved characters keep their stop. Only labels change: two functions, one call site, one test line.

## 1. Research

### Non-linear sliders in UI / UX

| Finding | Source |
|---|---|
| Linear price sliders often give 50 % of the width to 5 to 10 % of the products (2 % in one case). 83 % of the top sites with a slider use a linear scale anyway. The advice: a "biased scale" that follows the distribution, or a log scale when the data fits it. | Baymard Institute, slider requirements: https://baymard.com/blog/slider-interfaces |
| Disney Store's price slider, 0 to 5,000 USD: the 1,000 to 5,000 part takes 25 % of the width. Linear, it would take 80 %. | same |
| A non-linear slider **must show the value live** while dragging: the user cannot guess the value from the handle's place. | same |
| eBay patent: the slider position maps to the log of the value. | https://patents.justia.com/patent/20090164886 |
| Blender has log sliders (not with a minimum of 0). | https://developer.blender.org/rB0447aedb960 |
| A "percentile slider" (the middle of the track is the median) is proposed in a blog, not tested. | https://noenthuda.com/blog/tag/slider/ |
| A counter view: keep sliders linear unless there is a reason; a half-linear one may be better than a fully bent one. | https://raphaellith.github.io/The-Dumping-Ground/2024/11/03/Microsofts-Magnification-Mystery |
| Sliders are weak for exact values and good for a quick pick on a felt range; on touch the knob slips when the finger lifts. Tick marks help. | NN/g: https://www.nngroup.com/articles/gui-slider-controls/ (read through search summaries only); Apple HIG: https://developer.apple.com/design/human-interface-guidelines/sliders |

What this means for PUMPLEX: the slider already shows the value live, and with 5 fixed stops (D223) there is no fine control to lose. The usual cost of a non-linear slider (the user cannot predict the value) is close to zero here.

### Character creators

| Game / tool | Height control | Source |
|---|---|---|
| Paralives | A height slider, about 1.48 m to about 2 m in the demos. Markers show the other household members' heights. No fixed numbers published. | https://allthings.how/paralives-height-slider-how-character-height-customization-works/ |
| Dragon's Dogma 2 | 160 to 215 cm, the same range for every body type. Weight is not set: it is the result of the other sliders. Height and weight change stamina and speed. | https://www.gamepressure.com/dragons-dogma-2/character-creator/zc112ce , https://www.ggrecon.com/guides/dragons-dogma-2-weight-height/ |
| Dragon's Dogma (first) | A height slider; a taller character is heavier, all else equal. | https://dragonsdogma.fandom.com/wiki/Character_Height |
| Human Generator (Blender) | A slider in cm, 150 to 200 cm; other values can be typed. | https://publish.obsidian.md/human-generator/Guide/Height |
| Final Fantasy XIV | The height slider scales the whole character; no cm shown in the result I found. | https://forum.square-enix.com/ffxiv/showthread.php?p=4890297 |
| Saints Row (The Third, IV, 2022) | Build is a **triangle**: thin, fat, muscular. All sliders start at 50. | https://saintsrow.com/news/body-body-body , https://saintsrow.fandom.com/wiki/Ronin_Personality |

Patterns: linear sliders, the default in the middle, the range is "believable people" (about 1.5 to 2.0 m), often no unit at all. None of the ones I found bends the scale to the population. None of them sets weight in kg: weight is a result (Dragon's Dogma) or a build shape (Saints Row). I did not find a usability study on body sliders in games.

## 2. Data

### Height (adults)

| Population | Men | Women | Source |
|---|---|---|---|
| World, born 1996 | mean about 171 cm | mean about 159 cm | Our World in Data, from NCD-RisC: https://ourworldindata.org/human-height |
| Europe, North America, Australia, East Asia, born 1980 to 1994 (twin study) | mean 178.4, SD 7.6 | mean 164.7, SD 7.1 | same page |
| USA, measured, age 20 and over, 2015 to 2018 | mean 175.3; percentiles 5 / 25 / 50 / 75 / 95: 162.8 / 170.1 / 175.4 / 180.2 / 187.4 | mean 161.3; 149.8 / 156.4 / 161.3 / 166.0 / 172.5 | CDC NCHS, Vital and Health Statistics 3 (46), tables 9 and 11: https://stacks.cdc.gov/view/cdc/100478 |
| Men are about 12 cm taller than women in every country. | | | NCD-RisC, eLife 2016: https://pmc.ncbi.nlm.nih.gov/articles/PMC4961475 |

Height inside one population is close to a bell (mean = median). The SD from the US percentiles is 7.5 cm (men) and 6.9 cm (women).

**The model used below: men 1.75 m, SD 7.5 cm; women 1.62 m, SD 7 cm.** It matches the measured US numbers, and it lies between the world (171 / 159) and young Europeans (178 / 165). It also keeps today's 1.75 m as the men's middle.

### Weight and BMI (adults)

| Population | Men | Women | Source |
|---|---|---|---|
| USA, weight in kg, percentiles 5 / 25 / 50 / 75 / 95 | 61.7 / 75.3 / 87.4 / 101.9 / 130.3 (mean 90.6) | 49.8 / 62.2 / 73.1 / 88.6 / 119.6 (mean 77.5) | CDC, tables 3 and 5 (same report) |
| USA, BMI, percentiles 5 / 25 / 50 / 75 / 95 | 20.8 / 25.0 / 28.5 / 32.8 / 41.0 | 19.7 / 23.9 / 28.4 / 33.9 / 44.6 | CDC, tables 14 and 15 |
| EU, 2019, BMI classes | about 3 % under 18.5, about 45 % normal, about 36 % 25 to 30, about 16 to 17 % over 30 (both sexes together; more men than women are overweight) | | Eurostat: https://ec.europa.eu/eurostat/en/web/products-eurostat-news/-/ddn-20210721-2 |

- Weight is **not** a bell. It has a long tail to the heavy side (95th percentile is 43 kg over the median, the 5th is 26 kg under it, US men).
- Weight goes with height: a taller person of the same build is heavier by the square of the height. That is what BMI (kg / m²) takes out. A man of BMI 26 is 67 kg at 1.60 m and 94 kg at 1.90 m.
- So "kg" alone does not say thin or heavy. 80 kg is heavy at 1.60 m and lean at 1.90 m.

### Muscle

There is no population scale for muscle. The closest is the fat-free mass index (FFMI = lean kg / m²): about 20 for an average young man, about 22 for gym athletes who do not use steroids, about 25 as the natural upper end, up to 30 with steroids (Kouri, Pope, Katz, Oliva 1995: https://scilit.com/publications/590044e3ed4c62adcc34f7a7395c92bd ; a critique: https://www.alanaragon.com/wp-content/uploads/2016/08/Helms-Aug-2014-AARR.pdf ). PUMPLEX players are gym-goers, so the population bell does not describe them well on this axis. Muscle keeps 5 plain steps with no number.

## 3. What PUMPLEX does today

- `lib/game/rules.dart`: `heightMetres(v)` maps 0..100 to 1.50..2.00 m; `weightKg(fat)` maps 0..100 to 50..200 kg. Both are the same for both sexes. Weight does not look at height or muscle.
- `lib/game/model.dart`: `Character.height`, `.fat`, `.muscle` are saved as 0..100. The default is 50 for all three.
- `lib/views/sprite.dart`: `nearestStop` snaps each value to 0, 25, 50, 75, 100. `spriteCell` picks the fat column and the muscle row (plus 5 for female). `heightRows` picks one of the 5 height models: minus 4, minus 2, 0, plus 2, plus 4 rows of the 64-row cell (D64).
- **The metres and the kg are used in one place only**: the two labels on the body card (`lib/views/setup.dart`, lines 406 and 414). No game rule, no XP, no bodyweight-exercise load uses them. One test checks the ends (`test/app_test.dart:719`).

Two facts follow from the art:

- One height step is 2 rows of 64 = 3.1 %. At 1.75 m that is 5.5 cm. The whole range is plus or minus 4 rows = plus or minus 6.25 % = about 1.64 to 1.86 m, if it were drawn to scale. The labels say 1.50 to 2.00 m. **The labels overstate the drawing 2.3 times.**
- A character at fat 50, muscle 50, 1.75 m is labelled 125 kg: BMI 40.8. The thin, strong body (fat 0, muscle 100) is labelled 50 kg.

## 4. Height: the three options

"Share" is how many real people (of that sex) are nearest to that stop. "Percentile" is how many are shorter than the stop.

### Option A, linear (today): 1.50 to 2.00 m, both sexes

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Label, male and female | 1.50 | 1.63 | 1.75 | 1.88 | 2.00 |
| Men: percentile | 0.04 | 4.8 | 50 | 95.2 | 99.96 |
| Men: share | 0.6 % | 19.6 % | 59.5 % | 19.6 % | 0.6 % |
| Women: percentile | 4.3 | 52.8 | 96.8 | 99.99 | 100 |
| Women: share | 20.6 % | 62.7 % | 16.4 % | 0.3 % | 0.0003 % |

- 6 of 10 men and 6 of 10 women sit on one stop. For men the two end stops serve 1 man in 160 each.
- For women the default is the 97th percentile, and stops 4 and 5 are empty. A woman's real choice is 3 stops, and "average" is stop 2, not the middle.
- The art: fine, but the label promises a bigger change (12.5 cm a step) than the 2 rows show (5.5 cm).

### Option B, percentile stops (5 / 25 / 50 / 75 / 95 per sex)

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Male label | 1.63 | 1.70 | 1.75 | 1.80 | 1.87 |
| Female label | 1.50 | 1.57 | 1.62 | 1.67 | 1.74 |
| Share (each sex) | 12.3 % | 24.5 % | 26.4 % | 24.5 % | 12.3 % |

The measured US percentiles are almost the same (men 1.63, 1.70, 1.75, 1.80, 1.87; women 1.50, 1.56, 1.61, 1.66, 1.73), so the model holds.

**Option B, rounded (2.5 / 25 / 50 / 75 / 97.5 per sex): the recommended one**

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Male label | 1.60 | 1.70 | 1.75 | 1.80 | 1.90 |
| Female label | 1.48 | 1.57 | 1.62 | 1.67 | 1.76 |
| Percentile (each sex) | 2.3 | about 25 | 50 | about 75 | 97.7 |
| Share (each sex) | about 9 % | about 28 % | about 26 to 28 % | about 28 % | about 9 % |

- The track shows 5 even stops. The label steps are 10, 5, 5, 10 cm (men) and 9, 5, 5, 9 cm (women): small where the people are, large at the ends.
- Every stop is used by real people: the three middle stops hold about a quarter each, the ends 1 in 11 each. The ends reach the 1 in 40 shortest and tallest.
- The men's labels are the round numbers people say about themselves (1.70, 1.75, 1.80).
- The art: the middle steps (5 cm = 2.9 %) match the 2 rows (3.1 %) almost exactly. The end steps (10 cm = 5.7 %) would be 4 rows to scale; they are drawn as 2. See "label and art" below.

A variant with equal shares (10 / 30 / 50 / 70 / 90: men 1.65, 1.71, 1.75, 1.79, 1.85) is the purest "bell" slider: 20 % of people per stop. Not recommended: the middle steps are 4 cm, and 1 man in 10 is taller than the last stop.

### Option C, a narrower linear range

**C1, one range for both sexes, 1.55 to 1.95 m**

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Label, male and female | 1.55 | 1.65 | 1.75 | 1.85 | 1.95 |
| Men: share | 2.3 % | 23.0 % | 49.5 % | 23.0 % | 2.3 % |
| Women: share | 38.8 % | 48.6 % | 12.1 % | 0.5 % | 0.003 % |

Better for men, still wrong for women: the default is the 97th percentile and two stops are empty. One range cannot fit both sexes: the means are 13 cm apart, almost 2 SD.

**C2, per sex, the mean plus or minus 1 and 2 SD**

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Male label | 1.60 | 1.68 | 1.75 | 1.83 | 1.90 |
| Female label | 1.48 | 1.55 | 1.62 | 1.69 | 1.76 |
| Percentile (each sex) | 2.3 | 15.9 | 50 | 84.1 | 97.7 |
| Share (each sex) | 6.7 % | 24.2 % | 38.3 % | 24.2 % | 6.7 % |

- Even label steps (7 or 7.5 cm) on an even track: fully linear, easy to explain ("one step is one standard deviation").
- **C2 and "B, rounded" have the same ends and the same middle.** They differ only in stops 2 and 4, by 2 to 3 cm. That is the whole "bell" effect at 5 stops.

### Label and art: keep them apart

- The drawn body should keep even pixel steps: minus 4, minus 2, 0, plus 2, plus 4 rows. 2 rows is the smallest change that reads at phone size, and every step must be seen when the slider clicks to the next stop. If the art followed the metres, option B's middle steps would be fine (2 rows) but its ends would need 5 to 6 rows.
- So the rule: **the stop picks the art (as today), the stop and the sex pick the label.** The label is a name for the stop, not a measure of the pixels. Pixel art is a caricature; today's labels already are 2.3 times wider than the drawing and nobody is misled.
- A to-scale end step (rows minus 6, minus 2, 0, plus 2, plus 6) is possible later. It costs two more removable rows per layer, a taller biggest model (70 rows, not 68: `maxHeightScale`) and the body card and workout layout checks of D220. Not needed for this change.
- Male and female bodies have the same cell height. With per-sex labels a 1.62 m woman and a 1.75 m man are drawn equally tall. Only one lifter is on screen, so nobody sees the two side by side. If two lifters ever stand together, the female cell needs its own base height (about 4 rows shorter = 7 %).

### Default stop

The middle stop (value 50) stays the default. With per-sex labels it finally means "average" for both: 1.75 m for a man, 1.62 m for a woman. Today it means average for a man and very tall for a woman.

### Changing the sex

The saved value is the stop (0..100), not the metres. When the user flips the sex on the body card, the stop stays and the label changes (1.75 to 1.62). The lifter stays "average height for their sex". This is the simple and right behaviour: the body changes anyway.

### Saved characters

- Nothing to migrate. `Character.height` stays 0..100, `fromJson` stays as it is, the same stop draws the same body.
- What the user sees: the same picture, a new number. A man saved at stop 5 read "2.00 m" and will read "1.90 m". A woman saved at the default read "1.75 m" and will read "1.62 m".
- The other way (keep the number, move the stop: old 1.63 m goes to the new 1.60 m stop) would change the picture of saved characters. Not recommended: the picture is what the user picked.

## 5. Weight

### Today (W-A): 50 to 200 kg, linear, same for everyone

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Label | 50 kg | 88 kg | 125 kg | 163 kg | 200 kg |
| BMI at 1.75 m | 16.3 | 28.6 | 40.8 | 53.1 | 65.3 |
| BMI at 1.62 m | 19.1 | 33.3 | 47.6 | 61.9 | 76.2 |
| US men: percentile | 0.7 | 50 | 94 | 99.7 | 100 |
| US men: share | 14.5 % | 66 % | 18 % | 1.4 % | 0.1 % |
| US women: percentile | 8 | 75 | 98 | 99.9 | 100 |
| US women: share | 41 % | 51 % | 7.5 % | 0.5 % | 0.03 % |

(US people are heavier than Europeans, so for Europe the picture is worse.)

- The default lifter is "125 kg". The average man is stop 2. Stops 4 and 5 are almost nobody.
- Stop 1 is 50 kg for a 1.90 m man with full muscle.
- The label does not move with height, so a short and a tall lifter with the same body shape weigh the same.

### W-B: percentile kg per sex (5 / 25 / 50 / 75 / 95, US data)

| Stop | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Male | 62 kg | 75 kg | 87 kg | 102 kg | 130 kg |
| Female | 50 kg | 62 kg | 73 kg | 89 kg | 120 kg |

Simple, but still blind to height: 87 kg is "average" for 1.75 m and lean for 1.90 m, yet both would show the same middle fat cell.

### W-C: BMI-like bands times the height (recommended)

The fat stop is a build, the number is that build at the lifter's height: `kg = band x m x m`.

| Stop | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Band (BMI) | 19 | 22 | 26 | 31 | 38 |
| Meaning | thin | lean | average | heavy | very heavy |
| US men: share nearest | 5.5 % | 15 % | 30 % | 32 % | 18 % |
| US women: share nearest | 9.5 % | 15 % | 26 % | 28 % | 22 % |

In the EU the middle sits near BMI 25 to 26 (51 to 53 % are over 25), so 26 as the middle band is "average" there; in the US it is a little under the median (28.5).

Male, kg per fat stop:

| Height | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 1.60 m | 49 | 56 | 67 | 79 | 97 |
| 1.70 m | 55 | 64 | 75 | 90 | 110 |
| 1.75 m | 58 | 67 | 80 | 95 | 116 |
| 1.80 m | 62 | 71 | 84 | 100 | 123 |
| 1.90 m | 69 | 79 | 94 | 112 | 137 |

Female, kg per fat stop:

| Height | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 1.48 m | 42 | 48 | 57 | 68 | 83 |
| 1.57 m | 47 | 54 | 64 | 76 | 94 |
| 1.62 m | 50 | 58 | 68 | 81 | 100 |
| 1.67 m | 53 | 61 | 73 | 86 | 106 |
| 1.76 m | 59 | 68 | 81 | 96 | 118 |

- The whole range over all bodies is 42 to 137 kg. The default is 80 kg (man) and 68 kg (woman), not 125.
- What the user sees: the weight track is the same 5 even stops. The kg label is live. When HEIGHT moves, the kg under WEIGHT changes too (taller = heavier, same body shape). HEIGHT is the first row, so the user sets it first.
- The art: the fat column is picked by the stop, as today. Nothing changes in the drawing. The 5 fat cells keep their even visual steps; the bands are not even (3, 4, 5, 7 BMI points) because the heavy side has the long tail.
- The bands are a first guess. The right numbers come from looking at the 5 fat cells: what does the fattest cell look like, BMI 38 or 50? The art is "cartoon extremes", so the last band may be higher.

**Is it worth the complexity?** Yes for height: it is one multiplication in one function, and it removes the "125 kg default" and the "same kg at every height" faults together. No for anything more exact (true percentiles per height, age, country): 5 cartoon bodies do not carry that.

### W-D: lean mass plus fat (the full model, a later step)

`kg = muscle band (FFMI) x m x m / (1 - fat share)`. Example bands: muscle 18, 20, 22, 25, 28; fat share 8, 15, 22, 30, 40 % (men). The thin, strong man at 1.75 m is then 83 kg, not 50 or 58; the default is about 86 kg. The kg label would move with all three sliders. It is the honest answer to "muscle weighs too", and it fits the rebuilt 5 x 5 bodies (fat and muscle as two real axes, `body-comp/ANALYSIS-2.md`: thighs grow 24 px with fat and 12 px with muscle). The cost is a label that changes under the finger of another slider twice, and bands for women that need their own numbers. Decide after the new bodies exist.

## 6. Impact list

### Art

- None for the recommended option. The 5 height models (D64) and the 5 x 5 x 2 cells keep their stops and their even pixel steps.
- The rebuilt bodies (`body-comp`, 5 fat x 5 muscle x 2 sexes from parts) are not touched: they are indexed by stop, not by kg or metres.
- Optional later: to-scale end heights (plus or minus 6 rows), a shorter female base cell.

### Code (for whoever builds it; nothing was changed now)

| File | Change |
|---|---|
| `lib/game/rules.dart` | `heightMetres(int v)` becomes a table per sex and stop, for example `heightMetres(int v, {required bool female})` with `const heightStopsM = [1.60, 1.70, 1.75, 1.80, 1.90]` and `heightStopsF = [1.48, 1.57, 1.62, 1.67, 1.76]`, indexed like `spriteStops`. `minHeightM` / `maxHeightM` go. `weightKg(int fat)` becomes `weightKg(Character c)`: `fatBands[stop] * m * m`, rounded. `minWeightKg` / `maxWeightKg` go. |
| `lib/views/setup.dart` | Lines 406 and 414 only: pass the character (sex) to the two functions. The file is being edited for D223 now, so this waits for that. With stepped sliders the stop index is already at hand. |
| `test/app_test.dart` | Line 719 checks `(1.5, 2.0, 50, 200)`: new values. |
| `lib/views/area_scene.dart` | Line 73 has an old comment ("height slider x1.14"); not part of this, just stale. |
| i18n | No change: `body.heightValue` "{m} M" and `body.weightValue` "{kg} KG" stay. |
| `lib/game/model.dart`, `lib/views/sprite.dart`, `lib/views/head_editor.dart` | No change. They use stops, not metres or kg. |

`nearestStop` (in `lib/views/sprite.dart`) is needed by the label functions; it would move to `rules.dart` or the table would be read by the stop index that D223 gives.

### Saved data

- No migration, no new field, no version bump. Values stay 0..100 and snap to the same stop.
- Same picture, new label, for every saved character (the owner's real one too). Biggest jumps: height stop 5 "2.00" to "1.90" (man) or "1.76" (woman); weight default "125 kg" to "80 kg" (man) or "68 kg" (woman).
- Decisions: this would be the next free D number after D223; it changes the "1.50 to 2.00 m" and "50 to 200 kg" lines of the earlier creator decisions.

## 7. Recommendation

**Height: option B, rounded, per sex. Weight: W-C, bands times height. Art and saved data untouched.**

| | 1 | 2 | 3 (default) | 4 | 5 |
|---|---|---|---|---|---|
| Height, male | 1.60 | 1.70 | 1.75 | 1.80 | 1.90 |
| Height, female | 1.48 | 1.57 | 1.62 | 1.67 | 1.76 |
| Weight, male at 1.75 m | 58 | 67 | 80 | 95 | 116 |
| Weight, female at 1.62 m | 50 | 58 | 68 | 81 | 100 |
| Muscle | 5 plain steps, no number | | | | |

Reasons:

1. It is the owner's idea in the only form 5 stops allow: small steps where people are, big steps at the ends, an even track.
2. Every stop is a body real people have (9 / 28 / 26 / 28 / 9 %). Today one stop holds 60 % and, for women, two hold nobody.
3. The middle is the average for both sexes. This matters more than the bend of the scale: option C1 (one narrow range) cannot give it.
4. The usual risk of a non-linear slider does not apply: the value is shown live (Baymard's condition) and there are only 5 fixed stops.
5. The labels come close to what the art shows (5 cm for 2 rows in the middle), where today they are 2.3 times too wide.
6. It is cheap: two functions, one call site, one test line, no art, no migration.

If the owner prefers a fully even scale, **C2** (men 1.60, 1.68, 1.75, 1.83, 1.90; women 1.48, 1.55, 1.62, 1.69, 1.76) is the same change with stops 2 and 4 moved by 2 to 3 cm. Either is far better than today. What should not stay is one range for both sexes.

## 8. Open questions for the owner

1. **Which people?** The model is men 1.75 m, women 1.62 m (US measured, between world and young Europe). Young Europeans are 1.78 / 1.65. Should the middle be 1.75 / 1.62, or 1.78 / 1.65?
2. **B rounded or C2?** Stops 2 and 4 at 1.70 / 1.80 (round, quartiles) or 1.68 / 1.83 (even steps)?
3. **Very tall and very short players.** A 2.00 m man picks the last stop and reads 1.90. Is that fine, or should the end labels say "1.90+" and "1.60-" (or should the ends go to 3 in 1,000: 1.55 and 1.95)?
4. **The sex flip keeps the stop** (1.75 becomes 1.62). Agreed? The other way keeps the metres and moves the slider.
5. **Same pixel height for both sexes** at the same stop. Fine while one lifter is on screen. Should the female body be drawn a little shorter anyway?
6. **Weight as kg at all?** The other choices: names (THIN, LEAN, AVERAGE, HEAVY, VERY HEAVY), or the row named BODY FAT with kg as a side note. Games rarely show kg.
7. **The kg label moves when HEIGHT moves.** Fine, or confusing?
8. **Should muscle add kg** (W-D)? It makes the strong, thin lifter 83 kg and not 58, but the kg then moves with all three sliders. My lean: after the new 5 x 5 bodies are in.
9. **What do the fat cells show?** Look at the five and say which is "average" and how heavy the last one is. The bands 19, 22, 26, 31, 38 follow from that (the last may be 45 for a cartoon extreme).
10. **Saved characters get a new number under the same picture.** Fine for the test app; fine for the owner's real character too?
11. **To-scale end heights** (plus or minus 6 rows at the ends): wanted later, or do the even 2-row steps stay for good?
