// scratch: one-time text update of SHAPE-RULE.md round 5 with the real ANSUR II numbers (ansur_ratios_out.txt). node r5_update.cjs
const fs = require('fs'); const F = __dirname + '/../../../SHAPE-RULE.md'; let t = fs.readFileSync(F, 'utf8');
const i5 = t.indexOf('# Round 5 (11 Dec 2026)'); if (i5 < 0) throw new Error('no round 5'); const head = t.slice(0, i5); let r = t.slice(i5);
const block = (a, b, txt) => { const i = r.indexOf(a), j = r.indexOf(b, i + 1); if (i < 0 || j < 0) throw new Error('missing ' + a + ' / ' + b); r = r.slice(0, i) + txt + r.slice(j); };
const line = (a, txt) => { const i = r.indexOf(a); if (i < 0) throw new Error('missing ' + a); const j = r.indexOf('\n', i); r = r.slice(0, i) + txt + r.slice(j); };
line('**Sources and their limits.**', '**Sources.** Body numbers: ANSUR II public files (1986 women, 4082 men), computed by `shape_plan/balance/ansur/ansur_ratios.mjs` -> `ansur_ratios_out.txt` (13 Dec 2026). They replace every recalled number of the first version; what moved is listed in 5.10. Standing pressure point: one looked-up study (44.5 % of the foot from the heel, SD 5.5). The 3 deg standing lean is not in ANSUR II (it has no centre of mass); it stays as the coordinator gave it.');
block('## 5.3 Against real data', '## 5.4 Female front art', `## 5.3 Against real data (ANSUR II)

Depth / breadth, all people, then the leanest class (BMI under 21) -> the heaviest (BMI 33 and over):

| Measure | Women | Men | Ours |
|---|---|---|---|
| Chest depth / breadth | .92 (.84 -> 1.03) | .88 (.79 -> .95) | M04 .54, F44 .60 to .65; style range .48 to .72 |
| Waist depth / breadth (at the navel) | .71 (.68 -> .77) | .73 (.68 -> .78) | F44 .50 to .56; style range .50 to .68 |
| Buttock depth / hip breadth | .66 (.63 -> .71) | .71 (.64 -> .76) | M04 .48, F44 .42 to .47; style range .45 to .68 |
| Hip breadth / shoulder breadth | .79 (.77 -> .80) | .68 (.68 -> .68) | M04 .55, F04 .69, F00 .82, F40 .91, F44 .88 |
| Trunk depth / foot length | 1.00 (.88 -> 1.21) | .94 (.78 -> 1.07) | M04 .93, F44 1.45 |
| Foot length / stature | .151 | .154 | .21 (shoe) |
| Crotch height / stature | .480 | .482 | .42 |

- **The lifter is 31 to 40 % flatter front to back than real bodies** (M04 chest .54 against .87 for a man of BMI 25 to 29, hips .48 against .71; F44 chest .60 to .65 against 1.03, hips .42 to .47 against .71). Style, both sexes, unchanged: the round-2 ranges are style ranges.
- **Real sex difference in flatness:** women are deeper at the chest (x 1.05) and flatter at the hips (x 0.93) than men. Reported; depth rules are not changed.
- **Where heavy people carry it, leanest -> heaviest class:**

| | Women | Men |
|---|---|---|
| Waist breadth | +43 % | +40 % |
| Waist depth | +64 % | +59 % |
| Chest depth | +45 % | +40 % |
| Hip breadth | +28 % | +22 % |
| Buttock depth | +45 % | +44 % |
| Thigh girth | +39 % | +40 % |
| Calf girth | +28 % | +27 % |
| Ankle girth | +17 % | +18 % |

  **Heavy women and heavy men gain almost the same, everywhere.** The only clear sex difference is hip breadth (+28 against +22). Belly depth grows a little MORE on women, buttock depth the same. So the art\x27s equal fat steps for both sexes agree with the data, and the owner\x27s "keep the steps" costs nothing. My earlier line "women put it on hips, buttocks and thighs before the belly, 5 to 10 % wider" is not in this data (soldiers, few very heavy). Round 4 gave women a bigger fat glute than men (0.32 against 0.26 of the fat width): the data shows no such difference; it is a built step, so it stays, reported.
- The foot and the trunk-depth-to-foot numbers hold (was .15 / .95 / 1.2; real .151 to .154 / 1.00 / 1.21).

`);
block('## 5.4 Female front art', '## 5.5 Rules', `## 5.4 Female front art against real proportions (owner addition a)

The art draws women as tall as men (135 against 137 px). So the right comparison is per stature: a woman and a man of the same height, both in the leanest class, against F00 and M00.

| Part | Real, woman / man at equal height | Art F00 / M00 | Data width for F00 (px) | Art F00 (px) | Off |
|---|---|---|---|---|---|
| Shoulders | .98 | .96 | 47.2 | 46 | +1.2 |
| Chest breadth | 1.02 | .86 | 32.7 | 27.5 | +5.2 |
| Waist breadth (navel level) | 1.03 | .77 | (32.9) | 24.5 | not comparable: the art\x27s waist is the narrowest point, ANSUR measures at the navel |
| Hip breadth | 1.11 | .95 art, 1.00 built | 40 | 36 built | +4 |
| Thigh top | 1.12 | 1.00 | 19.0 | 17 | +2.0 each |
| Knee (lower thigh girth) | 1.08 | 1.00 (round 4: .92) | 15.8 | 13.4 built | +2.4 |
| Calf | 1.06 | 1.00 (round 4: about .91) | 14.6 | 12.6 built | +2.0 |
| Ankle | 1.03 | 1.00 (round 4: .90) | 12.2 | 10.6 built | +1.6 |
| Foot length | .98 | 1.00 | - | - | fixed (owner) |

- **At the same height a woman is wider than a man from the hips down**: hips +11 %, thigh +12 %, knee +8 %, calf +6 %, ankle +3 %. The art gives her the man\x27s legs and narrower hips.
- **My round-4 rule F3 (female knee x .92, ankle x .90) was the wrong way round.** What is true is that her joints are slimmer RELATIVE TO HER THIGH (knee -3 %, calf -5 %, ankle -8 % against a man\x27s), and that comes out of the numbers above by itself.
- The chest is 5 px narrower in the art than the data. It is not a balance matter and it changes the female look a lot, so it is listed for the owner, not put in the rule (5.11).
- The balance fault is in depth and posture, which the 2D art does not hold.

`);
block('- **A1 Female breadth correction', '- **A2 Posture', `- **A1 Female base from data (owner addition b).** See W1 in 5.9: one constant per region, from the level-0 frame, the same on every fat and muscle level.
`);
block('### The download did not work', '### A3 checked against anatomy', `### The data

The two public ANSUR II files are in \`shape_plan/balance/ansur/\` (1986 women, 4082 men; saved by the coordinator with the owner\x27s OK). \`ansur_ratios.mjs\` (file match fixed by the coordinator; weight is in hectograms) gives \`ansur_ratios_out.txt\`. Every recalled number is replaced; 5.10 lists what moved.

`);
line('- Data width of the lean frame:', '- Data width of the lean frame: `M00 width(r) x P(r, female, BMI under 21) / P(r, male, BMI under 21)`, P = real breadth / stature (girth / stature for thigh, knee, calf, ankle). Men: C = 0 (M00 is the male base, M04 the style anchor).');
line('- With the (r) stand-ins, C for women is:', '- **C for women (px, against round 4c as built):** thigh top +2.0 each; hips +4 (H1 follows the thighs: 36 -> 40 on F00); knee +2.4; calf +2.0; ankle +1.6; shoulders +1.2 in all (0.6 a side); waist 0 (no comparable measure); chest 0 for now (data says +5.2, owner question). Round 4\x27s female joint factors (.92 / .90) are removed: the knee, calf and ankle constants above already contain that.');
line('1. **Data.** The owner (or anyone with a browser)', '1. **Data.** Done: `ansur_ratios_out.txt`. PASS: no "(r)" left in round 5; 5.10 lists every number that moved.');
r += `
## 5.10 What the real data moved (13 Dec 2026)

| Number | Recalled | Real | Effect |
|---|---|---|---|
| Female knee / calf / ankle against the male, same height | .93 / .94 / .93 (slimmer) | 1.08 / 1.06 / 1.03 (thicker) | constants flip: knee -1.0 -> +2.4 px, calf -0.9 -> +2.0, ankle -0.8 -> +1.6 (against round 4c) |
| Female thigh top, hips, same height | 1.00 / 1.00 | 1.12 / 1.11 | new constants: thigh +2.0 px each, hips +4 |
| Female shoulders | .88 raw | .98 at equal height | +1.2 px in all |
| Chest depth / breadth, women | .85 | .92 | style gap 25 to 35 % -> 31 to 40 % |
| Buttock depth / hip breadth, women / men | .68 / .73 | .66 / .71 | none |
| Waist depth / breadth | .73 / .74 | .71 / .73 | none |
| Hip / shoulder breadth, women / men | .76 / .67 | .79 / .68 | none |
| Heavy women against heavy men | hips and thighs 5 to 10 % wider | hips +28 against +22 %, everything else equal | "female fat x (1 + 0.10 u)" stays dropped; equal fat steps confirmed |
| Foot / stature | .15 | .151 / .154 | none: foot check holds |
| Trunk depth / foot, all / heavy women | .95 / 1.2 | 1.00 / 1.21 | none |
| Standing lean 3 deg | - | not in ANSUR II | unchanged |

Consequences inside the plan:
- Female hip joint X = half the thigh top + 1 grows 1 px (F00 9.5 -> 10.5), stance grows with it (S2): F00 18.2 -> 20.2, F04 24.0 -> 26.0, F40 29.8 -> 31.7, F44 35.5 -> 37.5 (est.). A wider pelvis and a wider stance than the man\x27s, from data.
- The Q angle rule (F2, knee 1.4 px x scale toward the middle) stays; with wider hips it is more needed, not less.
- R8 (volume) must take its area from the corrected widths, not from the art, for women.
- Steps: every constant is per region and sex, so each fat and muscle step is round 4c\x27s (the step test of 5.9 step 4 stands).
- M04 and all men: unchanged.

**Men against the same data (reported, not applied).** Leanest class, inside one body: knee / thigh real .69, M00 art .92; calf / thigh .67 against .94; ankle / thigh .41 against .76; crotch height .48 of stature against .42. The male legs are 25 to 85 % too thick below the thigh and short: M04\x27s approved style. The same style now carries over to the women through the constants (their legs get the real DIFFERENCE from the men\x27s, not real absolute sizes).

## 5.11 Owner questions after the data

1. Female chest: at equal height the data says a woman\x27s chest is as wide as a man\x27s (32.7 px on F00 against the art\x27s 27.5). Widen every female chest by 5 px, or keep the art\x27s narrow chest? Not in the rule until answered.
2. Female legs become THICKER than today at the knee, calf and ankle (2.4 / 2.0 / 1.6 px), with wider thighs and hips. That is what the data says for a woman as tall as the man; it undoes the slimmer joints of round 4.
`;
fs.writeFileSync(F, head + r);
const left = (r.match(/\(r\)/g) || []).length; console.log('left (r):', left);
