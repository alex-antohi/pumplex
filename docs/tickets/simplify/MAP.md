---
title: Simplify PUMPLEX
labels: [wayfinder:map]
status: closed
---

# Simplify PUMPLEX

Local tracker: every ticket is a file in this folder whose `parent` is `MAP.md`. A ticket is
**open** or **closed** (`status`), **claimed** when `assignee` is set, and **blocked** while any
file in its `blocked_by` is still open. The **frontier** is the open, unblocked, unclaimed tickets.

## Destination

A spec, `docs/tickets/simplify/SPEC.md`, ready for `/to-tickets`: a massively simpler PUMPLEX for the
player (fewer screens, sheets, taps, words and rules) that keeps every capability, the fun and the character.

## Notes

- This map lives on `wayfinder/simplify` (worktree `.claude/worktrees/simplify`). Edit only this folder on this branch.
  Decisions go in `docs/decisions.md`; D374–D421 are used, D422 is the next free number (13 Dec 2026).
- Charting answers (owner, 13 Dec 2026):
  - Pain, in order: too many sheets for one job (EDIT PLAN, CHALK, FORGE, EDIT sheet); two home states (HOME and
    ACTIVE WORKOUT, START / FINISH / CANCEL); 4 setup steps before the first set; PROFILE's special mechanics;
    too many rules and words; then the code.
  - Player side first. The code gets simpler as a result; a code-only clean-up is fog.
  - Baseline: `main` plus the lifting-buddy build (`origin/lifting-buddy`). The buddy-hub spec
    (`wayfinder/buddy-hub`) is input that this map may change before it is built.
  - Update (owner, 13 Dec 2026): lifting buddy and the Buddy hub are now built and merged into `main`
    (`c1f3251`, D228–D241, D271–D283, D373). The baseline is `main` at `c1f3251`; this branch has it merged.
    The built hub is open to the same simplification as any screen. `baseline.md` has a buddy-hub delta section.
    "Buddy hub fit" is closed and folded into "One home" and "One exercise editor"
  - Every capability stays, but it can move, merge or hide behind one more tap. To remove a capability fully,
    the owner approves each one by name.
  - Untouchable core: the pixel lifter and its editor, classes, areas and scenes, XP with bursts and critical
    sets, levels and titles, the buddy, the sound, the fonts and colours. The number of rules inside the core
    (bonus types, 6 difficulty modes) is open.
  - Measures: screens and sheets, taps from app open to the first logged set (new and returning player), setup
    steps, words the player must learn. Target: half the screens and sheets; a returning player logs a set in
    1 tap from app open.
  - All data in `com.alex.pumplex` can be lost: cut the UPGRADE scene and the old-app import; no old save format
    must load. SAVE BACKUP and LOAD BACKUP stay as a capability; the backup format can change.
    `com.alex.gym_app` and `com.alex.gym_app.anca` are other apps: never touch them.
- Grilling tickets: use the grilling and domain-modeling skills. Words: `GLOSSARY.md`.
- Prototype tickets: a mockup page in `docs/moodboard/simplify/`.
- Reuse the app's existing screens and controls; never build look-alikes (`CLAUDE.md`).
- No joke, tagline or flavour lines in new UI (owner, 29 Nov 2026).
- Sources for today's app: `screenmap/flowchart.md` (newest), `docs/decisions.md`, `docs/app-flow.md` (old, v11).

## Decisions so far

<!-- one line per closed ticket: [title](file): gist -->

- [How simple loggers keep the first set short](10-research-simple-loggers.md): prefill, one check mark, FINISH any time with discard inside, one per-exercise menu, create next to add, near-zero onboarding; game layer on the log screen.
- [Baseline numbers and capability list](01-baseline-numbers.md): 17 screens and sheets; first set in 9 taps (new), 2 (returning), 5 (no plan, no history); 4 setup steps; 63 rules, 556 words. Lists in [baseline.md](baseline.md).
- [One home](02-one-home.md): HOME and the workout are one state; the first LOG SET starts the session, no START WORKOUT; day ladder kept; one exit FINISH (SAVE / DISCARD / KEEP GOING); auto-save after 4 h; no results state; returning player 1 tap to a set. D374–D383.
- [One exercise editor](03-one-exercise-editor.md): CHALK adds and makes (FORGE inside), EDIT changes one exercise, a DAY sheet for the day; the day ladder is the plan, card edits change the plan day at once; YOUR PLAN, FORGE and H7 go; + NEW WORKOUT row on the ladder; BUILD A PLAN only with no plan. 6 exercise sheets → 3. D384–D393.
- [Profile shape](05-profile-shape.md): level bar is the only door; no workout tile, BACK on top; tabs BODY | CLASS | AREA | SESSIONS, no flick; past sessions are a tab; SAVE / LOAD BACKUP and DELETE CHARACTER under the list. Profile screens 3 → 2. D394–D399.
- [Setup to the first set](04-setup-to-first-set.md): setup is CHARACTER, then CLASS with difficulty and LET'S GO; AREA and READY? go (area = class home area); weight, language, sound only in the profile; LET'S GO builds the plan, home opens on plan day 1; new player 9 → 3 taps. D400–D405.
- [Rules and words](06-rules-and-words.md): XP rules 11 → 5 (10 XP a set in every mode; no mode rate, no hidden score cap); 10-set cap, FIRST SET!, CRITICAL! and XP take-back kept; 6 modes shape only the plan; colours open only on title levels; LEVEL card → burst with no tap; one word each: exercise, variant, workout, gear, mode, character, forge; REMOVE / DELETE / MELT / UNDO. D406–D415.
- [New screen map](08-new-screen-map.md): one clickable phone for the whole simple app; screens + sheets 17 → 10 (6 + 4), dialogs 10 → 7, first set 9 / 2 / 3 / 5 → 3 / 1 / 1 / 2 taps; the number keypad is left for the spec to check.
- [Save format](11-save-format.md): XP is computed from the sets, never stored; all old-save code and the original-app import go; a workout holds only its sets; one saved document is the backup file (version 9) with the chosen variants added; LOAD is all or nothing, old files refused. D416–D421.
- [Write the simplify spec](09-write-the-spec.md): [SPEC.md](SPEC.md), 63 stories, build order store → rules → home → sheets → setup, profile in parallel, words last; keypad kept (open point).

## Not yet specified

Nothing. The way to the destination is clear.

## Out of scope

- The more-sports and multiplayer maps: separate efforts; the new design only must not block them.
- The original (Anca) app: a separate app, never merged with main.
- New features: this map only simplifies.
- Code clean-up after the build (merge what is left of `workout.dart`, `chalk.dart`, `setup.dart`, `head_editor.dart`): a separate effort after the build tickets.
