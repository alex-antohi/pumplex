
---

## Lockout stack (fix round): the overhead lockout is stacked whatever the weight

Planning only. No engine file was changed, nothing was rendered. Prototype in `plan/arm_general/stack/` (`st.py`, numpy only, the LIVE engine read-only: `solve.solve_lift` arm tracks, then the posture rules copied into the script). Logs: `today.log`, `rule.log` (two rules that do not work), `rule2.log` (the rule), `shares.log` (other weights). Body order M04 / F00 / M44 / M00 / F44.

### 1. What happens at lockout today

The arm solve puts the bar 4 px behind the pulled-back shoulder joint: on a body standing straight up that is **12.5 px behind mid-foot and 7 px behind the hip joints** (the hips of these skeletons stand 5.5 px behind mid-foot, over the ankle). The stack is then made by ONE move: the trunk hinges forward at the hips until the bar is over the hips. That hinge is the engine's "head through": 4.0 to 4.5 deg on every body.

But today the hinge is not asked to stack anything. It is asked to bring the bar toward mid-foot by the strictness g = weight / (weight + 0.25), and the hips do 85 % of that. So the lockout hinge grows with the weight, and only one weight gives the stack:

| Press, weight (g) | lockout hinge today | hips from the bar | stack (gate 2.0) |
|---|---|---|---|
| M04 bar, 0.10 (0.29) | +1.8 | 4.1 px in front | 4.1 FAIL |
| F00 dumbbells, default 0.19 (0.43) | +2.6 | 2.5 in front | 2.5 FAIL |
| F00 bar, default 0.22 (0.47) | +2.8 | 2.1 in front | 2.1 FAIL |
| M00, F44 bar, default 0.30 (0.55) | +3.2, +3.5 | 1.4, 1.3 in front | 1.4, 1.3 |
| M04 bar, default 0.50 (0.67) | +4.4 | 0.2 in front | 0.8 |
| M04 bar, 1.00 (0.80) | +5.3 | 1.2 behind | 1.2 |
| M04 bar, 2.00 (0.89) | +5.9 | 2.2 behind | 2.2 FAIL |

**Why F00 fails and the others do not: it is not her body, it is her weight.** F00 has the lightest default load of the five (thin, untrained, female: body factor 0.45), so the smallest g, so the smallest hinge: her trunk stays 1.3 deg short of the stack and her hips are left in front of the bar (the "forward pelvis" fault of a real press). M04 fails the same way with a light bar (4.1) and the other way round with a very heavy one (2.2). M04's default weight is simply the one whose g happens to give the stack hinge.

**Raising the strictness at lockout does not work** (the builder's first idea, measured as "g to 1" in `rule.log`): g -> 1 brings the bar over mid-foot, the hips do 85 % of that, the hinge goes to 6.0 to 6.7 deg and the hips end 3.1 to 3.7 px BEHIND the bar on all ten presses (stack FAIL x10, hinge step FAIL on five). The stack is not a matter of how strict the balance is; it is a different condition.

### 2. The rule (real overhead-press technique, as three lines of the standing rules)

| Rule | Real technique | What the engine does |
|---|---|---|
| **K1 Lock factor** | The lockout begins when the bar has cleared the head. | lock = s x smooth((load height - head top) / `margin`). It already exists: it is the factor that fades the layback R4 ("ribs down": the spine is straight at lockout, checked by `lockout_spine`). No new number. |
| **K2 The hips go under the bar: the stack hinge** | Head and chest through, glutes tight, no forward pelvis: bar, shoulder and hip on one vertical line. | At the lockout frame find the hinge that puts the load straight over the hip joints (Newton on fk, spine straight). The difference to the balance hinge of that frame is ONE correction, added to every frame x lock. It does not depend on the weight. |
| **K3 The legs place the stack on the foot** | The whole stacked line stands over the foot; a heavy bar closer to mid-foot. | The legs keep what the balance rules gave them. Only if the stacked load is then further behind mid-foot than g allows (heavy sets, where K2 takes hinge away), the legs lean the whole line forward to that limit, same fade. A light bar is allowed to end CLOSER to mid-foot than its g asks; it is never pushed back. |

Order inside `balance_posture`: today's rules for every frame, then K2 and K3 at the lockout frame, then the correction x lock, then the smoothing as now. Per-lift input: none. A lift whose load never rises over the head has lock = 0 and is untouched.

### 3. Prototype numbers (`rule2.log`, default weights)

| | stack today | stack with the rule | lockout hinge today -> rule | hinge correction | bar from mid-foot today -> rule |
|---|---|---|---|---|---|
| press_bar | 0.8 / **2.1** / 1.0 / 1.4 / 1.3 | 0.9 / 0.8 / 0.9 / 0.8 / 0.8 | 4.4 -> 4.2, 2.8 -> 3.9, 3.8 -> 4.0, 3.2 -> 3.9, 3.5 -> 4.1 | -0.1 / +1.1 / +0.2 / +0.6 / +0.7 | 4.6 -> 4.6, 6.8 -> 4.9, 5.4 -> 5.1, 6.0 -> 4.9, 5.9 -> 4.8 |
| press_db | 0.9 / **2.5** / 1.3 / 1.8 / 1.9 | 0.8 / 0.8 / 0.9 / 0.8 / 0.8 | 4.1 -> 4.2, 2.6 -> 4.0, 3.7 -> 4.2, 3.0 -> 3.9, 3.1 -> 4.0 | +0.1 / +1.4 / +0.5 / +0.9 / +1.0 | 4.9 -> 4.8, 7.2 -> 4.9, 5.7 -> 5.0, 6.4 -> 4.9, 6.6 -> 5.0 |

- Every body now locks out the same way: hinge 3.9 to 4.2, bar 4.6 to 5.1 px behind mid-foot. Shoulder 0.8 to 0.9 px and hips 0.2 to 0.6 px in front of the bar.
- Nothing else moves: load line ok on all ten, leg lean unchanged (correction 0.00 on nine, +0.3 on M04 bar), gear to head, turn, fist step and jump equal within 0.05, the same posture and leg lines pass and fail as today (no new failure). The correction is alive on 11 to 13 of the 24 samples.
- Other weights (`shares.log`, M04 and F00): weight 0.10 stack 4.0 -> 0.8, and the `lower_body_moves_less` failure of that light press goes too. Weight 1.00 stack 1.2 to 1.4 -> 0.9; weight 2.00 stack 2.2 to 2.4 -> 0.9 to 1.0.

### 4. Risks

1. **Heavy overrides need the legs (K3) and the leg step then breaks its limit.** At weight 1.00 and 2.00 the legs lean 2.6 and 3.9 deg more at lockout (ankle 9.5 and 10.9 of 20) and `leg_step` fails (limit 1.5 deg per sample). No default weight comes near (largest default g 0.67, leg correction +0.3). For K3 the fade should start earlier, with `s` (load carried) instead of lock: step S3, not prototyped.
2. **The bar still ends about 5 px behind mid-foot**, over the ankle. That is how these skeletons stand (hips 5.5 px behind mid-foot at rest) plus the strictness g. A bar truly over mid-foot needs 6 deg of leg lean at every lockout (measured: "stack mid" in `rule.log`, ankle 11 deg, leg step and `lower_body_moves_less` fail). Not proposed.
3. **The stack hinge is the overhead key in disguise**: 4 px behind the shoulder gives 4 to 4.5 deg of forward trunk. If round 7 or the face-free rule moves that key, the lockout lean moves with it (1 px = about 1.1 deg).
4. The stack is taken over the HIP JOINTS (the hinge turns about them, so the answer is exact in one Newton run). The gate measures the pelvis joint; they are the same in y on the five bodies (0.0 px apart), not checked on the other 45.
5. My posture column was run with the default limits of `checks.posture_checks` (M04 and M44 show `ankle_limit` / `ankle_step` today AND with the rule); the builder's tests use their own limits. Compare lists, not the word FAIL.
6. Prototype: 2 presses x 5 bodies, level head on, 24 samples. Not run: the other 45 bodies, round 7 gear, anything rendered.

### 5. Builder steps (one change each; numbers only; 5 bodies, then all 50)

| Step | Change | PASS test |
|---|---|---|
| S1 | `solve.standing_inputs` also returns `lock` (K1). Nothing reads it. | every track hash-equal; lock = 0 on every frame of the 7 non-press lifts; lock = 1.00 at the lockout frame of both presses on 5 bodies |
| S2 | `solve.balance_posture`: K2 and K3 (the lockout correction x lock, before the smoothing). `families.json` `_standing`: one line of why, no new number. | `tests/load_balance.py` with `KNOWN_STACK` EMPTY: stack <= 1.2 on the ten presses (prototype 0.8 to 0.9), load line ok; lockout hinge 3.8 to 4.4 on every body; leg lean, gear to head, turn, fist, jump within 0.1 of before; a1 to a10, step6 (bar and --db), step11, t2_checks PASS; g5_rules rebased for the two presses only (every other lift byte-equal) |
| S3 | A weight test `tests/s3_stack_weights.py`: both presses, M04 and F00, weight 0.1 / default / 1.0 / 2.0. If the leg step fails at 1.0 or 2.0, fade the LEG part of the correction with `s` instead of lock. | stack <= 1.2 and load line ok at all four weights; leg step <= 1.5 and hinge step <= 2.5; `lower_body_moves_less` ok at weight 0.1 |
| S4 | All 50 bodies, both presses, default weight (numbers only, no render). | stack <= 1.2 on 100 of 100, or the bodies listed with their numbers; hip joint and pelvis joint within 0.2 px in y at lockout on all 50 |
| S5 | Re-solve and re-render the two presses for `technique.html` (side view, M04 and the F00 switch; one Blender at a time). | the page loads; open the lockout frame of press_bar F00: trunk, bar and hips read as one line |
| STOP | The owner looks at the F00 lockout, and at risk 2 (the bar over the ankle, not mid-foot). | |
