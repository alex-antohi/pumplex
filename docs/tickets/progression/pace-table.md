# Pace table

When does a typical lifter reach each level? Facts only. Made on 15 Dec 2026 for ticket [02-pace-table](02-pace-table.md).

## How it was made

- XP per workout = sets × 10 × 1.16 + 50. The 1.16 is the expected value of the 8% critical ×3 (0.92 × 1 + 0.08 × 3). The +50 is the first set of the workout (D160).
- Level curve: `xpToNext` in `lib/game/rules.dart`. It matches `docs/rules.md` section 2 (25 × L for levels 1–4, 150 at level 5, then the formula). No difference found. XP to reach level 2 is 25, level 10 is 1,320, level 50 is 28,740.
- Exercises per workout: `daySizes = [3, 3, 4, 5, 6, 8]` in `lib/game/plan.dart` (D33). A plan with a FOCUS adds 1 move to each day (`buildPlan`); this table does not.
- Sets per exercise: the plan has no set count. A move repeats the set count of its last day (D111). With no last day it plans 1 set (D505). The table uses **3 sets per exercise**, the usual count (`buddyDefaultTarget`). So a workout has 9, 9, 12, 15, 18 and 24 sets from Sofa to Nightmare.
- Every planned set is logged. The lifter trains the stated number of workouts every week, with no missed week.
- Sofa and Warm-up have the same size (3 moves), so they share a column.

| Mode | Sets / workout | XP / workout |
|---|---|---|
| Sofa / Warm-up | 9 | 154.4 |
| Sweat | 12 | 189.2 |
| Pain | 15 | 224.0 |
| Brutal | 18 | 258.8 |
| Nightmare | 24 | 328.4 |

**How to read a cell:** `wk 5 · #13` means week 5, workout number 13 in total. Level 1 is the start (workout 0). Marks in the first column: T = a title opens today (1, 3, 6, 10, 15, 20, 25, 30, 40, 50), C = a mark colour opens today (6, 10, 15, 20).

## 2 workouts a week

| Level | Opens | Sofa / Warm-up | Sweat | Pain | Brutal | Nightmare |
|---|---|---|---|---|---|---|
| 2 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| **3** | title | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 4 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 5 |  | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 | wk 1 · #1 | wk 1 · #1 |
| **6** | title + colour | wk 2 · #3 | wk 2 · #3 | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 |
| 7 |  | wk 2 · #4 | wk 2 · #4 | wk 2 · #3 | wk 2 · #3 | wk 1 · #2 |
| 8 |  | wk 3 · #6 | wk 3 · #5 | wk 2 · #4 | wk 2 · #4 | wk 2 · #3 |
| 9 |  | wk 4 · #7 | wk 3 · #6 | wk 3 · #5 | wk 3 · #5 | wk 2 · #4 |
| **10** | title + colour | wk 5 · #9 | wk 4 · #7 | wk 3 · #6 | wk 3 · #6 | wk 3 · #5 |
| 11 |  | wk 6 · #11 | wk 5 · #9 | wk 4 · #8 | wk 4 · #7 | wk 3 · #5 |
| 12 |  | wk 7 · #13 | wk 5 · #10 | wk 5 · #9 | wk 4 · #8 | wk 3 · #6 |
| 13 |  | wk 7 · #14 | wk 6 · #12 | wk 5 · #10 | wk 5 · #9 | wk 4 · #7 |
| 14 |  | wk 8 · #16 | wk 7 · #14 | wk 6 · #12 | wk 5 · #10 | wk 4 · #8 |
| **15** | title + colour | wk 10 · #19 | wk 8 · #15 | wk 7 · #13 | wk 6 · #11 | wk 5 · #9 |
| 16 |  | wk 11 · #21 | wk 9 · #17 | wk 8 · #15 | wk 7 · #13 | wk 5 · #10 |
| 17 |  | wk 12 · #23 | wk 10 · #19 | wk 8 · #16 | wk 7 · #14 | wk 6 · #11 |
| 18 |  | wk 13 · #26 | wk 11 · #21 | wk 9 · #18 | wk 8 · #16 | wk 6 · #12 |
| 19 |  | wk 14 · #28 | wk 12 · #23 | wk 10 · #20 | wk 9 · #17 | wk 7 · #14 |
| **20** | title + colour | wk 16 · #31 | wk 13 · #25 | wk 11 · #22 | wk 10 · #19 | wk 8 · #15 |
| 21 |  | wk 17 · #34 | wk 14 · #28 | wk 12 · #23 | wk 10 · #20 | wk 8 · #16 |
| 22 |  | wk 19 · #37 | wk 15 · #30 | wk 13 · #26 | wk 11 · #22 | wk 9 · #18 |
| 23 |  | wk 20 · #40 | wk 17 · #33 | wk 14 · #28 | wk 12 · #24 | wk 10 · #19 |
| 24 |  | wk 22 · #43 | wk 18 · #35 | wk 15 · #30 | wk 13 · #26 | wk 11 · #21 |
| **25** | title | wk 24 · #47 | wk 19 · #38 | wk 16 · #32 | wk 14 · #28 | wk 11 · #22 |
| 26 |  | wk 25 · #50 | wk 21 · #41 | wk 18 · #35 | wk 15 · #30 | wk 12 · #24 |
| 27 |  | wk 27 · #54 | wk 22 · #44 | wk 19 · #37 | wk 16 · #32 | wk 13 · #26 |
| 28 |  | wk 29 · #58 | wk 24 · #47 | wk 20 · #40 | wk 18 · #35 | wk 14 · #27 |
| 29 |  | wk 31 · #62 | wk 25 · #50 | wk 22 · #43 | wk 19 · #37 | wk 15 · #29 |
| **30** | title | wk 33 · #66 | wk 27 · #54 | wk 23 · #45 | wk 20 · #39 | wk 16 · #31 |
| 31 |  | wk 35 · #70 | wk 29 · #57 | wk 24 · #48 | wk 21 · #42 | wk 17 · #33 |
| 32 |  | wk 38 · #75 | wk 31 · #61 | wk 26 · #52 | wk 23 · #45 | wk 18 · #35 |
| 33 |  | wk 40 · #79 | wk 33 · #65 | wk 28 · #55 | wk 24 · #47 | wk 19 · #37 |
| 34 |  | wk 42 · #84 | wk 35 · #69 | wk 29 · #58 | wk 25 · #50 | wk 20 · #40 |
| 35 |  | wk 45 · #89 | wk 37 · #73 | wk 31 · #61 | wk 27 · #53 | wk 21 · #42 |
| 36 |  | wk 47 · #94 | wk 39 · #77 | wk 33 · #65 | wk 28 · #56 | wk 23 · #45 |
| 37 |  | wk 50 · #99 | wk 41 · #81 | wk 35 · #69 | wk 30 · #60 | wk 24 · #47 |
| 38 |  | wk 53 · #105 | wk 43 · #86 | wk 37 · #73 | wk 32 · #63 | wk 25 · #50 |
| 39 |  | wk 56 · #111 | wk 45 · #90 | wk 38 · #76 | wk 33 · #66 | wk 26 · #52 |
| **40** | title | wk 59 · #117 | wk 48 · #95 | wk 40 · #80 | wk 35 · #70 | wk 28 · #55 |
| 41 |  | wk 62 · #123 | wk 50 · #100 | wk 43 · #85 | wk 37 · #73 | wk 29 · #58 |
| 42 |  | wk 65 · #129 | wk 53 · #105 | wk 45 · #89 | wk 39 · #77 | wk 31 · #61 |
| 43 |  | wk 68 · #135 | wk 56 · #111 | wk 47 · #93 | wk 41 · #81 | wk 32 · #64 |
| 44 |  | wk 71 · #142 | wk 58 · #116 | wk 49 · #98 | wk 43 · #85 | wk 34 · #67 |
| 45 |  | wk 75 · #149 | wk 61 · #122 | wk 52 · #103 | wk 45 · #89 | wk 35 · #70 |
| 46 |  | wk 78 · #156 | wk 64 · #127 | wk 54 · #108 | wk 47 · #93 | wk 37 · #74 |
| 47 |  | wk 82 · #163 | wk 67 · #133 | wk 57 · #113 | wk 49 · #98 | wk 39 · #77 |
| 48 |  | wk 86 · #171 | wk 70 · #140 | wk 59 · #118 | wk 51 · #102 | wk 41 · #81 |
| 49 |  | wk 90 · #179 | wk 73 · #146 | wk 62 · #123 | wk 54 · #107 | wk 42 · #84 |
| **50** | title | wk 94 · #187 | wk 76 · #152 | wk 65 · #129 | wk 56 · #112 | wk 44 · #88 |

## 3 workouts a week

| Level | Opens | Sofa / Warm-up | Sweat | Pain | Brutal | Nightmare |
|---|---|---|---|---|---|---|
| 2 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| **3** | title | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 4 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 5 |  | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 | wk 1 · #1 | wk 1 · #1 |
| **6** | title + colour | wk 1 · #3 | wk 1 · #3 | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 |
| 7 |  | wk 2 · #4 | wk 2 · #4 | wk 1 · #3 | wk 1 · #3 | wk 1 · #2 |
| 8 |  | wk 2 · #6 | wk 2 · #5 | wk 2 · #4 | wk 2 · #4 | wk 1 · #3 |
| 9 |  | wk 3 · #7 | wk 2 · #6 | wk 2 · #5 | wk 2 · #5 | wk 2 · #4 |
| **10** | title + colour | wk 3 · #9 | wk 3 · #7 | wk 2 · #6 | wk 2 · #6 | wk 2 · #5 |
| 11 |  | wk 4 · #11 | wk 3 · #9 | wk 3 · #8 | wk 3 · #7 | wk 2 · #5 |
| 12 |  | wk 5 · #13 | wk 4 · #10 | wk 3 · #9 | wk 3 · #8 | wk 2 · #6 |
| 13 |  | wk 5 · #14 | wk 4 · #12 | wk 4 · #10 | wk 3 · #9 | wk 3 · #7 |
| 14 |  | wk 6 · #16 | wk 5 · #14 | wk 4 · #12 | wk 4 · #10 | wk 3 · #8 |
| **15** | title + colour | wk 7 · #19 | wk 5 · #15 | wk 5 · #13 | wk 4 · #11 | wk 3 · #9 |
| 16 |  | wk 7 · #21 | wk 6 · #17 | wk 5 · #15 | wk 5 · #13 | wk 4 · #10 |
| 17 |  | wk 8 · #23 | wk 7 · #19 | wk 6 · #16 | wk 5 · #14 | wk 4 · #11 |
| 18 |  | wk 9 · #26 | wk 7 · #21 | wk 6 · #18 | wk 6 · #16 | wk 4 · #12 |
| 19 |  | wk 10 · #28 | wk 8 · #23 | wk 7 · #20 | wk 6 · #17 | wk 5 · #14 |
| **20** | title + colour | wk 11 · #31 | wk 9 · #25 | wk 8 · #22 | wk 7 · #19 | wk 5 · #15 |
| 21 |  | wk 12 · #34 | wk 10 · #28 | wk 8 · #23 | wk 7 · #20 | wk 6 · #16 |
| 22 |  | wk 13 · #37 | wk 10 · #30 | wk 9 · #26 | wk 8 · #22 | wk 6 · #18 |
| 23 |  | wk 14 · #40 | wk 11 · #33 | wk 10 · #28 | wk 8 · #24 | wk 7 · #19 |
| 24 |  | wk 15 · #43 | wk 12 · #35 | wk 10 · #30 | wk 9 · #26 | wk 7 · #21 |
| **25** | title | wk 16 · #47 | wk 13 · #38 | wk 11 · #32 | wk 10 · #28 | wk 8 · #22 |
| 26 |  | wk 17 · #50 | wk 14 · #41 | wk 12 · #35 | wk 10 · #30 | wk 8 · #24 |
| 27 |  | wk 18 · #54 | wk 15 · #44 | wk 13 · #37 | wk 11 · #32 | wk 9 · #26 |
| 28 |  | wk 20 · #58 | wk 16 · #47 | wk 14 · #40 | wk 12 · #35 | wk 9 · #27 |
| 29 |  | wk 21 · #62 | wk 17 · #50 | wk 15 · #43 | wk 13 · #37 | wk 10 · #29 |
| **30** | title | wk 22 · #66 | wk 18 · #54 | wk 15 · #45 | wk 13 · #39 | wk 11 · #31 |
| 31 |  | wk 24 · #70 | wk 19 · #57 | wk 16 · #48 | wk 14 · #42 | wk 11 · #33 |
| 32 |  | wk 25 · #75 | wk 21 · #61 | wk 18 · #52 | wk 15 · #45 | wk 12 · #35 |
| 33 |  | wk 27 · #79 | wk 22 · #65 | wk 19 · #55 | wk 16 · #47 | wk 13 · #37 |
| 34 |  | wk 28 · #84 | wk 23 · #69 | wk 20 · #58 | wk 17 · #50 | wk 14 · #40 |
| 35 |  | wk 30 · #89 | wk 25 · #73 | wk 21 · #61 | wk 18 · #53 | wk 14 · #42 |
| 36 |  | wk 32 · #94 | wk 26 · #77 | wk 22 · #65 | wk 19 · #56 | wk 15 · #45 |
| 37 |  | wk 33 · #99 | wk 27 · #81 | wk 23 · #69 | wk 20 · #60 | wk 16 · #47 |
| 38 |  | wk 35 · #105 | wk 29 · #86 | wk 25 · #73 | wk 21 · #63 | wk 17 · #50 |
| 39 |  | wk 37 · #111 | wk 30 · #90 | wk 26 · #76 | wk 22 · #66 | wk 18 · #52 |
| **40** | title | wk 39 · #117 | wk 32 · #95 | wk 27 · #80 | wk 24 · #70 | wk 19 · #55 |
| 41 |  | wk 41 · #123 | wk 34 · #100 | wk 29 · #85 | wk 25 · #73 | wk 20 · #58 |
| 42 |  | wk 43 · #129 | wk 35 · #105 | wk 30 · #89 | wk 26 · #77 | wk 21 · #61 |
| 43 |  | wk 45 · #135 | wk 37 · #111 | wk 31 · #93 | wk 27 · #81 | wk 22 · #64 |
| 44 |  | wk 48 · #142 | wk 39 · #116 | wk 33 · #98 | wk 29 · #85 | wk 23 · #67 |
| 45 |  | wk 50 · #149 | wk 41 · #122 | wk 35 · #103 | wk 30 · #89 | wk 24 · #70 |
| 46 |  | wk 52 · #156 | wk 43 · #127 | wk 36 · #108 | wk 31 · #93 | wk 25 · #74 |
| 47 |  | wk 55 · #163 | wk 45 · #133 | wk 38 · #113 | wk 33 · #98 | wk 26 · #77 |
| 48 |  | wk 57 · #171 | wk 47 · #140 | wk 40 · #118 | wk 34 · #102 | wk 27 · #81 |
| 49 |  | wk 60 · #179 | wk 49 · #146 | wk 41 · #123 | wk 36 · #107 | wk 28 · #84 |
| **50** | title | wk 63 · #187 | wk 51 · #152 | wk 43 · #129 | wk 38 · #112 | wk 30 · #88 |

## 4 workouts a week

| Level | Opens | Sofa / Warm-up | Sweat | Pain | Brutal | Nightmare |
|---|---|---|---|---|---|---|
| 2 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| **3** | title | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 4 |  | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 | wk 1 · #1 |
| 5 |  | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 | wk 1 · #1 | wk 1 · #1 |
| **6** | title + colour | wk 1 · #3 | wk 1 · #3 | wk 1 · #2 | wk 1 · #2 | wk 1 · #2 |
| 7 |  | wk 1 · #4 | wk 1 · #4 | wk 1 · #3 | wk 1 · #3 | wk 1 · #2 |
| 8 |  | wk 2 · #6 | wk 2 · #5 | wk 1 · #4 | wk 1 · #4 | wk 1 · #3 |
| 9 |  | wk 2 · #7 | wk 2 · #6 | wk 2 · #5 | wk 2 · #5 | wk 1 · #4 |
| **10** | title + colour | wk 3 · #9 | wk 2 · #7 | wk 2 · #6 | wk 2 · #6 | wk 2 · #5 |
| 11 |  | wk 3 · #11 | wk 3 · #9 | wk 2 · #8 | wk 2 · #7 | wk 2 · #5 |
| 12 |  | wk 4 · #13 | wk 3 · #10 | wk 3 · #9 | wk 2 · #8 | wk 2 · #6 |
| 13 |  | wk 4 · #14 | wk 3 · #12 | wk 3 · #10 | wk 3 · #9 | wk 2 · #7 |
| 14 |  | wk 4 · #16 | wk 4 · #14 | wk 3 · #12 | wk 3 · #10 | wk 2 · #8 |
| **15** | title + colour | wk 5 · #19 | wk 4 · #15 | wk 4 · #13 | wk 3 · #11 | wk 3 · #9 |
| 16 |  | wk 6 · #21 | wk 5 · #17 | wk 4 · #15 | wk 4 · #13 | wk 3 · #10 |
| 17 |  | wk 6 · #23 | wk 5 · #19 | wk 4 · #16 | wk 4 · #14 | wk 3 · #11 |
| 18 |  | wk 7 · #26 | wk 6 · #21 | wk 5 · #18 | wk 4 · #16 | wk 3 · #12 |
| 19 |  | wk 7 · #28 | wk 6 · #23 | wk 5 · #20 | wk 5 · #17 | wk 4 · #14 |
| **20** | title + colour | wk 8 · #31 | wk 7 · #25 | wk 6 · #22 | wk 5 · #19 | wk 4 · #15 |
| 21 |  | wk 9 · #34 | wk 7 · #28 | wk 6 · #23 | wk 5 · #20 | wk 4 · #16 |
| 22 |  | wk 10 · #37 | wk 8 · #30 | wk 7 · #26 | wk 6 · #22 | wk 5 · #18 |
| 23 |  | wk 10 · #40 | wk 9 · #33 | wk 7 · #28 | wk 6 · #24 | wk 5 · #19 |
| 24 |  | wk 11 · #43 | wk 9 · #35 | wk 8 · #30 | wk 7 · #26 | wk 6 · #21 |
| **25** | title | wk 12 · #47 | wk 10 · #38 | wk 8 · #32 | wk 7 · #28 | wk 6 · #22 |
| 26 |  | wk 13 · #50 | wk 11 · #41 | wk 9 · #35 | wk 8 · #30 | wk 6 · #24 |
| 27 |  | wk 14 · #54 | wk 11 · #44 | wk 10 · #37 | wk 8 · #32 | wk 7 · #26 |
| 28 |  | wk 15 · #58 | wk 12 · #47 | wk 10 · #40 | wk 9 · #35 | wk 7 · #27 |
| 29 |  | wk 16 · #62 | wk 13 · #50 | wk 11 · #43 | wk 10 · #37 | wk 8 · #29 |
| **30** | title | wk 17 · #66 | wk 14 · #54 | wk 12 · #45 | wk 10 · #39 | wk 8 · #31 |
| 31 |  | wk 18 · #70 | wk 15 · #57 | wk 12 · #48 | wk 11 · #42 | wk 9 · #33 |
| 32 |  | wk 19 · #75 | wk 16 · #61 | wk 13 · #52 | wk 12 · #45 | wk 9 · #35 |
| 33 |  | wk 20 · #79 | wk 17 · #65 | wk 14 · #55 | wk 12 · #47 | wk 10 · #37 |
| 34 |  | wk 21 · #84 | wk 18 · #69 | wk 15 · #58 | wk 13 · #50 | wk 10 · #40 |
| 35 |  | wk 23 · #89 | wk 19 · #73 | wk 16 · #61 | wk 14 · #53 | wk 11 · #42 |
| 36 |  | wk 24 · #94 | wk 20 · #77 | wk 17 · #65 | wk 14 · #56 | wk 12 · #45 |
| 37 |  | wk 25 · #99 | wk 21 · #81 | wk 18 · #69 | wk 15 · #60 | wk 12 · #47 |
| 38 |  | wk 27 · #105 | wk 22 · #86 | wk 19 · #73 | wk 16 · #63 | wk 13 · #50 |
| 39 |  | wk 28 · #111 | wk 23 · #90 | wk 19 · #76 | wk 17 · #66 | wk 13 · #52 |
| **40** | title | wk 30 · #117 | wk 24 · #95 | wk 20 · #80 | wk 18 · #70 | wk 14 · #55 |
| 41 |  | wk 31 · #123 | wk 25 · #100 | wk 22 · #85 | wk 19 · #73 | wk 15 · #58 |
| 42 |  | wk 33 · #129 | wk 27 · #105 | wk 23 · #89 | wk 20 · #77 | wk 16 · #61 |
| 43 |  | wk 34 · #135 | wk 28 · #111 | wk 24 · #93 | wk 21 · #81 | wk 16 · #64 |
| 44 |  | wk 36 · #142 | wk 29 · #116 | wk 25 · #98 | wk 22 · #85 | wk 17 · #67 |
| 45 |  | wk 38 · #149 | wk 31 · #122 | wk 26 · #103 | wk 23 · #89 | wk 18 · #70 |
| 46 |  | wk 39 · #156 | wk 32 · #127 | wk 27 · #108 | wk 24 · #93 | wk 19 · #74 |
| 47 |  | wk 41 · #163 | wk 34 · #133 | wk 29 · #113 | wk 25 · #98 | wk 20 · #77 |
| 48 |  | wk 43 · #171 | wk 35 · #140 | wk 30 · #118 | wk 26 · #102 | wk 21 · #81 |
| 49 |  | wk 45 · #179 | wk 37 · #146 | wk 31 · #123 | wk 27 · #107 | wk 21 · #84 |
| **50** | title | wk 47 · #187 | wk 38 · #152 | wk 33 · #129 | wk 28 · #112 | wk 22 · #88 |

## Other set counts (same method)

Pain (15 sets a workout at 3 sets per move), 3 workouts a week. Week and workout number.

| Level | 3 sets per move (table above) | 1 set per move (new moves, D505) | 3 sets per move + 1 focus move |
|---|---|---|---|
| 5 | wk 1 · #2 | wk 1 · #3 | wk 1 · #1 |
| 10 | wk 2 · #6 | wk 5 · #13 | wk 2 · #6 |
| 20 | wk 8 · #22 | wk 15 · #44 | wk 7 · #19 |
| 30 | wk 15 · #45 | wk 32 · #94 | wk 13 · #39 |
| 50 | wk 43 · #129 | wk 89 · #267 | wk 38 · #112 |

## Findings (facts only)

- Levels 2 to 4 come in the first workout in every mode. Level 5 comes in workout 1 or 2 (Brutal and Nightmare in workout 1).
- Level 10 (title and colour) comes at week 2–5 depending on mode and frequency: Nightmare at 4 a week is week 2, Sofa at 2 a week is week 5.
- Level 20 (last colour) comes at week 4 (Nightmare, 4 a week) up to week 16 (Sofa, 2 a week). At 3 a week the range is week 5 to week 11.
- Level 30 comes at week 8 to week 33. Level 50 comes at week 22 to week 94: about 0.4 to 1.8 years.
- The curve is steep at the end. Levels 40 to 50 need 10,820 XP of the 28,740 total (38%). Levels 1 to 10 need 1,320 XP (4.6%).
- The mode only changes the pace through the sets in the plan (XP per set is the same, D406). Nightmare is about 2.1 times as fast as Sofa for the same workouts a week (328 against 154 XP).
- The set count matters. With 1 set per move, level 10 for Pain at 3 a week comes later (see the last table). `rules.md` says "a typical session is about 15 sets"; a plan reaches 15 sets or more at 3 sets per move only from Pain on (Sweat has 12).
