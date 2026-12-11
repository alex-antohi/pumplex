# Set logging: options

Date: 11 Dec 2026. Status: proposal. The owner was away; the agent decided where it could and marks what only the owner can decide.
Owner decisions in `docs/decisions.md` win over this file. This file changes no decision. Proposed decision rows are drafts in section 5.

## The problem

Today a set is one tap on the world object (D48). A hold takes one back (D17). The UNDO plate on the stage front also takes one back (D164).
It is fast, but:

- **Easy to miss.** The tap area is the object's hit box, 48 dp at least. On Rustbelt the box is 22 × 30 art px (44 × 60 dp at scale 2). On Frostbite it is 28 × 25 art px. A sweaty thumb at arm's length misses it.
- **Feels thin.** Every set gives the same light haptic. D94 asks for the heavy haptic on a critical set; the code does not do it yet. The finger gets no answer while it is still down.
- **Undo is silent.** An undo removes a mark, with no other sign. The lifter does not know for sure that it worked.

## 1. Self-grill: the 10 hardest questions

**O** = only the owner can decide. **A** = the agent answered it from the docs.

| # | Question | Best answer from the docs | Who |
|---|---|---|---|
| 1 | Can a set make a sound? The brief asks for "sound". | No. D41: no sound, `audioplayers` was removed. Use haptics and pixel motion only. Sound needs a new decision and a package (D26). | **O** |
| 2 | Can a set ask for weight or reps first? | No. D1, D2 and D84: the tap is the set; weight and reps are optional, after the set, on weighted moves only. A form before the set breaks "train, not track". | A |
| 3 | Can we add a big "+ SET" button outside the world? | Not on the card: D163 says "you act in the world, you read on the card". The stage front is part of the world (D164), but its plates are fixed by D164: UNDO, count, EDIT, star. A new plate changes D164. | **O** |
| 4 | Can we make the tap area bigger? | Yes. D100 only sets a minimum (44 dp). A bigger zone around the object breaks no rule, if it does not cover the lifter (tap = profile, D59) or the signs (D163). | A |
| 5 | Can the hold mean something else (for example "hold to lift")? | No. D17: a long press takes the last set back. D155 and D164 kept undo on the world and the plate. | A |
| 6 | Can a set show a rest timer or a session clock? | No. D7: no running clock. A rest timer is a clock. | A |
| 7 | Can the undo show a short sign (−1 SET)? | Yes. No decision says undo is silent; only a code comment does. D95 is about the set burst. The text is plain, not a joke (no remark lines, D134, D135). | A |
| 8 | What haptic does a set give? | D94 fixes the heavy haptic for a critical set. Nothing fixes the normal set. The agent picks: normal set medium, first set of the session and critical heavy, undo light (a different feel). | A |
| 9 | Should the lifter animate the real move (bench press, squat)? | It fits the RPG, but it needs a sprite per move pattern. Pixel art belongs to the design team (D18, section 3). | **O** |
| 10 | Should a swipe on the object (a "lift" gesture) log a set? | It feels more physical, but a swipe on the world fights the sideways carousel rules (D66) and is harder with one sweaty hand than a tap. Not now. | **O** (if wanted) |

## 2. Three options

### Option A (small): a bigger, louder tap

```
┌──────────────────────────────────────┐
│ EXIT  hint…              FINISH  2/5 │  sign strip (D163), no change
│                                      │
│   lifter     ┌ ─ ─ ─ ─ ─ ┐           │
│   (tap =     │  OBJECT   │  ← dashed box = the new hit zone:
│   profile)   │ (sinks 1px│    the object box + 12 art px each side,
│              │ while held)│   never over the lifter
│              └ ─ ─ ─ ─ ─ ┘           │
│        +12 XP   /   −1 SET (on undo) │
├──────────────────────────────────────┤
│ [UNDO] [3 SETS]          [EDIT] [★]  │  stage front (D164), no change
└──────────────────────────────────────┘
```

- The hit zone grows around the object, clipped so it never covers the lifter.
- The object sinks one art pixel while the finger is down: the press is felt before the release.
- Haptics: a normal set is medium, the first set of a session and a critical set are heavy (D94), an undo is light.
- An undo shows a short grey "−1 SET" over the object, like the set burst.
- Decisions touched: none changed. It builds D94 (heavy haptic) and goes beyond the D100 minimum.
- Risk: low. A larger zone can take a tap meant for the scene's empty floor; the floor has no other action.
- Effort: about 1 day, 4 small tickets.

### Option B (medium): A + a LIFT plate on the stage front

```
├──────────────────────────────────────┤
│ [UNDO] [3 SETS] [  + SET  ] [EDIT][★]│  a lime plate in the thumb zone,
└──────────────────────────────────────┘  the same action as the object tap
```

- Everything in A, plus a wide lime "+ SET" plate in the middle of the stage front. It is in the thumb zone, always at the same place, in every area.
- The object tap stays. The plate gives the same burst, marks and XP.
- Decisions touched: **D164** (the plates on the stage front), and the spirit of **D48** (the world object is the one set button). Needs the owner.
- Risk: medium. On a 360 dp phone the plate row is full (UNDO, count, EDIT, star). The count plate must shrink, or the plate goes on a second row and the card loses about 44 dp (fewer history lines, D116).
- Effort: about 1 day after A.

### Option C (bold): the lifter does the set

```
│   lifter swings ──►  OBJECT          │  the lifter plays the move's pattern
│   (push / pull /       ✦ +12 XP      │  (push, pull, squat, hinge …) and hits
│    squat sprite)                     │  the object; then the mark lands
```

- Everything in A. Each set plays a short lifter animation for the move's pattern (D69 patterns), then the object reacts.
- A third set in a row on the same card gets a bigger burst (the same XP; no combo XP, no streak).
- Decisions touched: **D18** and section 3 (pixel art is the design team's), D95 (the burst). No XP change (D19, D94).
- Risk: high. About 13 patterns × 2 sexes × frames of new art. A long animation can make fast logging feel slow; it must never block the next tap.
- Effort: weeks, most of it art.

## 3. Recommendation

**Build Option A now.** It fixes the three real problems (missed taps, thin feel, silent undo), it breaks no decision, and it needs no owner answer. It keeps the one-tap speed.

Ask the owner about B (a LIFT plate) and C (lifter animations) as later steps. They need decision changes or new art. The agent did not build them.

Why not B now: D164 was approved by the owner on 3 Dec 2026, with a fixed set of plates. Adding a plate eight days later, without asking, goes against that approval.
Why not C now: it is mostly art, and D18 gives art to the design team.

## 4. What does not change

- One tap = one working set (D17, D48). A hold = take one back (D17). The UNDO plate stays (D164).
- No reps or weight before a set, no table (D1, D2). The D84 / D85 weight strip stays as it is.
- No clock, no rest timer, no START button beyond D150's START WORKOUT (D7).
- No sound (D41). XP rules do not change (D19, D91–D95, D160).

## 5. Draft decision rows for the owner (not in `docs/decisions.md`)

These are drafts. The owner adds, changes or drops them.

| Draft | Text |
|---|---|
| D186 (draft) | The set tap zone is the object's hit box plus 12 art px on each side, inside the scene, never over the lifter. The object sinks 1 art px while a finger is down. A normal set gives the medium haptic, the first set of a session and a critical set the heavy haptic (D94), an undo the light haptic. An undo shows a grey −1 SET over the object for about 0.8 s. |
| D187 (draft, option B) | The stage front has a lime + SET plate in the middle. It adds one set to the card, the same as the object tap. Changes D164. |
| D188 (draft, option C) | Each set plays a short lifter animation for the move's pattern. The design team makes the frames (D18). It never blocks the next tap. |
