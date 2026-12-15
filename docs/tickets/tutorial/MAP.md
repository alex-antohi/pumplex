---
title: Tutorial
labels: [wayfinder:map]
status: open
---

# Tutorial

Local tracker: every ticket is a file in this folder whose `parent` is `MAP.md`. A ticket is
**open** or **closed** (`status`), **claimed** when `assignee` is set, and **blocked** while any
file in its `blocked_by` is still open. The **frontier** is the open, unblocked, unclaimed tickets.

## Destination

A spec, `docs/tickets/tutorial/SPEC.md`, ready for `/to-tickets`, with its decisions in `docs/decisions.md`
and a moodboard page in `docs/moodboard/tutorial/` for the look. It says how PUMPLEX teaches a player:
the **Tutorial**, **Tips**, **Nudges** and **Reminders** (`GLOSSARY.md`).

## Notes

- This map lives on `wayfinder/tutorial` (worktree `.claude/worktrees/tutorial`), cut from `main` at `afe09ce8`.
  Edit only this folder, `GLOSSARY.md`, `docs/decisions.md`, `docs/product-rules.md` and `docs/moodboard/tutorial/`.
- Decisions: this map owns the block D600–D619 for new decisions (orchestrator, 15 Dec 2026), plus D640–D649 (orchestrator, for the spec). D544–D550 stay.
  Other blocks: progression D551–D579, burger-menu D580–D599, lift-feel / day-rail / swipe-log D620–D639.
  Update `docs/product-rules.md` in the same commit as each decision.
- The swipe-log spec is input: `docs/tickets/swipe-log/SPEC.md` on branch `mockup/set-logging`
  (`git show mockup/set-logging:docs/tickets/swipe-log/SPEC.md`). Point at it; do not repeat it.
  Related decisions: D510 (no hint text), D512 / D517 (open-row nudge until 3 sets), D516 (tap-to-log setting
  designed here), D231 / D283 (the Buddy talks in the Coach bubble; keys in en and ro, Claude drafts, owner reviews).
- Charting answers (owner, 15 Dec 2026):
  - Plan now; build after the swipe-log tickets merge, so the tutorial teaches the real gestures.
  - In scope: teach the swipes (log, DONE, delete); Buddy tips the first time you meet a thing; walk-throughs;
    reminders; the tap-to-log setting (dropped, D610); replay of the tutorial; nudges in the Setup too (character creation).
  - Teaching tools: Buddy tips in the Coach bubble, nudges and the pulsing ring (D212) on the real controls,
    and also a dim layer with a spotlight on one control, if it does not slow the start of the app much.
  - Real data: the player learns on the real first set of plan day 1 (D402); no practice set.
  - New players get the full tutorial. Existing players get only the swipe part, once, on their next open row.
  - One tap skips the tutorial. Tips and reminders still come, once each; a setting turns all tips off.
  - Walk-throughs only for the first workout: the first set (swipe right), DONE and edit or delete a set,
    FINISH. CHALK and the plan get one tip the first time they open.
  - Tip text: plain, short, no joke or flavour lines; en and ro; keys `tutorial.*` and `tip.*`.
- Draw and decide against the app as it will be, not as it is (owner via orchestrator, 15 Dec 2026):
  the swipe-log row with no LOG SET bar (D506–D508, `mockup/set-logging`), the day rail on Home
  (`git show lift-feel:docs/tickets/day-rail/SPEC.md`), and the burger on Home (D539, `wayfinder/burger-menu`).
- Order: the Tutorial is built last, after day-rail, swipe-log, burger and progression.
- "Write the tutorial spec" also waits for tickets on other maps that move the controls the tips point at:
  "Burger place and how the menu opens" (`wayfinder/burger-menu`, `docs/tickets/burger-menu/05-burger-place-and-open.md`),
  Closed on progression: "Level button and level menu" (e18c6e0a, D560–D565; the level Tip follows it, D617) and
  "Unlock moment and AREA tab" (eafac7c5, D566–D570). For the spec: the new-area line (D567) is not a Tip, is not
  in the D601 cap and TIPS OFF does not stop it; it waits for a Tutorial step to end, and a Tip that meets it waits
  for its next trigger. Order on Home: set burst, LEVEL burst, Buddy's lift, area line, then Tips.
- Grilling tickets: use the grilling and domain-modeling skills. Words: `GLOSSARY.md`.
- Prototype tickets: a mockup page in `docs/moodboard/tutorial/`.
- Reuse the app's existing screens and controls; never build look-alikes (`CLAUDE.md`).

## Decisions so far

<!-- one line per closed ticket: [title](file): gist -->

- [How apps and games teach gestures and first use](01-research-how-apps-teach.md): tips in context, one at a time, teach by doing; skip never returns, replay in settings; a swipe is never the only way (tap-to-log is an access need); spotlight on one live control; no source for "stuck" rules, TipKit-style caps proposed.
- [Tutorial steps from Setup to the first FINISH](02-tutorial-steps.md): Setup nudges only, no text; 3 steps on the real first workout (first set with spotlight, edit and remove tip, FINISH ring); SKIP ends all; existing players get step 1 only; no XP. D544–D550.
- [Which things get a first-time Tip](04-tips-list.md): 8 Tips (CHALK, lifted card, plan days, Buddy tap, FORGE, first CRITICAL!, first level up, backup in the Menu), each with a ring on its real control; one at a time, 2 per app open, after the Tutorial; CHALK and FORGE tips in a bubble at the sheet top; old players get only the lifted-card, plan-days and backup Tips; level and backup Tips: check after progression 05 and burger 05. D600–D604.
- [Reminders, skip, replay and the tap-to-log setting](05-reminders-skip-replay.md): no tap-to-log setting, the swipe only (changes D516); TIPS ON/OFF and REPLAY TUTORIAL in a new Menu group (open point for the burger map); replay = all 3 steps on the next open row; Reminders after 2 short swipes, 2 taps on the open row, or a 4-week break, bubble + ring, 1 per open, 3 times per trigger; seen flags in the Save and backup; ro word serie / seria, burst PRIMA SERIE!. D610–D616.
- [The look of a tutorial step](03-tutorial-look.md): spotlight (variant B) on step 1 only: two lit holes (open row, Coach bubble), 0.2 s fade, taps go through, SKIP in the bubble; ring + bubble elsewhere. D618.
- [Write the tutorial spec](06-write-the-spec.md): [SPEC.md](SPEC.md); one Teacher module (facts in, one Lesson out), a teach layer per screen, a new shared ring, SKIP beside the bubble; needs table for swipe-log, day-rail, burger, progression; Fable review D619, D640–D645; owner questions Q1–Q8 open (D646–D649).

## Not yet specified

- Screen-reader and reduced-motion versions of the Tips and Reminders (the Tutorial steps: D550; Reminders: a static ring, D614).
- Tutorial and tips for features still on other maps (progression, more sports, multiplayer): add when they land.

## Out of scope

- A redesign of the Setup (CHARACTER, CLASS): this map only adds teaching to it.
- Store, marketing or intro screens before the Setup.
- New Buddy art or animations.
- Phone notifications: a Reminder shows only inside the app.
