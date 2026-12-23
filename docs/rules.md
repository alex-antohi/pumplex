# PUMPLEX rules table

Date: 21 November 2026, updated 22 November 2026 (D33–D35, D52, D54) and 1 December 2026 (D151, D160). Status: draft v1.3 (numbers for beta testing). §1 and §2 were checked against the code on 23 December 2026.
Read with [data-schema.md](data-schema.md). The code and its tests win over this table. The D-numbers are labels from the old decision log (`git show 35f1695a:docs/decisions.md`).
Changed on 1 December 2026, built: the XP bonuses count by the workout session, not by the day (D160). DISCARD (it was CANCEL) deletes the sets of the session and their XP (D151).
Every number below is in one constants file, `lib/game/rules.dart`, so it is easy to tune.
There is no difficulty choice in the app now, so no number depends on a mode.

In the app now: §1 (except bounties), §2 (except loot drops and new game+).
Removed on 28 Nov 2026: mastery, §4.1 (D121).
Removed on 22 Nov 2026: the streak and embers of §3 (D34) and achievements (D35).
Removed on 22 Nov 2026: gear and loot, §6 (D38).
Not built yet: §4 and §5.

Sources of the ideas: Habitica (source code), D&D 5e, the Dark Souls and
Bloodborne board games, Gloomhaven. Rule from the brief: **rest never punishes
the user.** So there is no HP loss, no lost XP and no dropped currency.
DISCARD (D151) does not break this rule. DISCARD is the user's own choice, and it removes only the XP of the discarded sets. Missing a day or a week never takes XP.

## 1. XP

Changed on 13 December 2026, built (D406 to D411): one XP rate for every set.

| Source | XP | Idea from |
|---|---|---|
| Working set | 10, the same for every exercise (D406) | Habitica XP per task |
| Every logged set earns XP | There is no cap for one exercise in one workout (D491) | |
| First set of each workout (`xpFirstSetOfSession` = 50) | + 50 | Session bonus (D160). |
| Removed, undone or discarded sets | Their XP goes: the total is a fresh count of the sets that are left (D428) | |
| Critical set | 8% chance, × 3 XP. The burst shows "CRITICAL!" and the XP (D94, D95). | Habitica crits |
| Bounty done | + 100 to + 300 (not built) | Gloomhaven battle goals |
| ~~Old session, weekly streak, achievement, old workout~~ | Removed. There are no saved XP events any more (D416): only sets give XP. | |

The mode rate, the score cap (D91) and the loaded rule (D93) are removed.

**Order of calculation for one set:**

1. Base = 10.
2. Critical roll (8%): × 3.

The roll for a critical set must be repeatable (the seed is the workout id, the move and the set number), so recalculating XP gives the same total.

**Total XP** = the XP of every set + 50 for each session with a set (D160).
The app calculates it from the sessions every time. A rule change updates them.

## 2. Level curve

XP to go from level L to L + 1 (Habitica's formula):

| Level | XP to next level |
|---|---|
| 1–4 | 25 × L |
| 5 | 150 |
| 6 and up | round((0.25 × L² + 10 × L + 139.75) / 10) × 10 |

Examples: level 10 → 260, level 20 → 440, level 30 → 660, level 40 → 940, level 50 → 1,260.
(The first draft said 670 for level 30. The formula gives 660, and the formula wins: D19.)

Pace (a typical session is about 15 sets, or about 200 XP):

- Level 5 after the first one or two sessions.
- About 1 level per session around level 10.
- About 1 level per week (3 to 4 sessions) around level 40.

**Level-up:** a LEVEL burst over the world that needs no tap (D411). It names what the level opens: a title (1, 3, 6, 10, 15, 20, 25, 30, 40, 50), an area (8, 13, 18, 28) or a mark colour (6, 10, 15, 20), else it shows a short line. The ladder is in `lib/game/reward_ladder.dart`. No loot drop: gear is removed (D38). The body does not change; the sliders stay as the user set them.

**Level 50: new game+** (Habitica rebirth, Gloomhaven retirement). Not built. Optional. The level goes back to 1. The character keeps a cosmetic badge and gets + 10% XP for each completed run (max + 30%).

## 3. Streak (removed)

- There is no streak, no week target and no embers (D34, 22 Nov 2026).
- Old rule, as a record ([data-schema.md](data-schema.md) §5.4): a week with N training days was a streak week (N by difficulty: 2, 2, 2, 3, 3, 4). Each streak week in a row gave + 5% set XP, max + 25%.

## 4. How to measure progress

Nothing in this section is built. The app logs weight and reps (D84), but they never change the XP.

**Since D52 there are no set targets.** The ideas below used targets, so they need a new rule before anyone builds them. Ask the owner.

### 4.1 Exercise mastery (removed, D121)

- Mastery was built (D99) and then removed on 28 Nov 2026 (D121). The app shows no mastery marks.
- The old rule: a move had 5 marks, at 10, 50, 100, 250 and 500 lifetime sets of the move.

### 4.2 No progress → swap

- If an exercise gets no new checkmark in 3 weeks (and you did it at least twice in that time), the card suggests a swap from the class pool.
- This is the "change exercises when no progress" arrow in `pumplex.drawio`.
- **On hold:** there is no swap; the user picks exercises from the filtered list (D50). Ask the owner before you build this.

### 4.3 Difficulty climb (D&D milestones)

- **On hold:** there is no difficulty choice in the app now.
- If most of the workout's exercises have 3 or more stars, the app suggests the next difficulty level.
  (The first draft also needed the weekly streak target 3 weeks in a row. D34 removes the streak.)
- The user decides. It is never automatic. The user can also go down at any time.

### 4.4 Character stats (Dark Souls stats)

Working sets feed one stat, by the exercise type:

| Exercise type | Stat |
|---|---|
| Weights, machines | STRENGTH |
| Cardio | ENDURANCE |
| Bodyweight | AGILITY |

- Each working set adds 1 point to its stat.
- The stats show the training balance without numbers about weight.
- They do not change XP (balance can come later).

## 5. Bounties (Gloomhaven battle goals)

- 1 to 3 small missions each week, picked from a list. Examples:
  - "12 sets of push-ups this week."
  - "Train on 3 days."
  - "Try an exercise you have not done yet."
- A bounty gives XP (section 1) and 1 checkmark on a "bounty board". 3 checkmarks = a reward, TBD (it was an item drop; gear is removed, D38).
- Unfinished bounties expire. Nothing is lost.

## 6. Gear and loot (removed)

Removed on 22 Nov 2026 (D38): no items, no unlocks, no loot. Kept here as a record.

- Slots: top, bottom, shoes, head, weapon (from the data schema).
- Rarity colours: common, uncommon, rare, epic, legendary.
- Drop chances on level-up (draft): common 50%, uncommon 30%, rare 14%, epic 5%, legendary 1%.
- Gear is cosmetic in v1.

## 7. Not used (and why)

| Mechanic | Game | Why not |
|---|---|---|
| HP loss for missed tasks | Habitica | Rest must never punish. |
| Dropped souls when you die | Dark Souls | Same. |
| Lost echoes before banking | Bloodborne | Same. |
| Fixed XP per encounter | D&D | Replaced by XP per working set. |

## 8. Data needed (check against data-schema.md)

- Per exercise: checkmarks and stars (calculated from sessions).
- Bounties this week, bounty board checkmarks.
- Stats (calculated from sessions).
- Rebirth count (new game+).

The schema does not yet store bounties, the bounty board or the rebirth count. Add them in the next schema update.
