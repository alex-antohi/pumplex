# 01: The Teacher and its saved state

**What to build:** the pure Teacher module that decides what teaching shows, with its saved state, and no screen yet. It takes a facts snapshot at each ask (Home visible, a burst on, the Buddy's lift on, the new-area line pending, the open row, no unlogged set left, FINISH in view, plan day count, reduced motion, screen reader) and about ten true events (set logged, short swipe, row-body tap, logged-row tap, other tap, CHALK add, FINISH result, CRITICAL seen, LEVEL seen, SKIP, REPLAY, app open). It gives back one Lesson or none (id, text key, target, spotlight, nudge, SKIP, place), with the priority Tutorial step > new-area line > Reminder > Tip (D641). It holds every rule of the spec: the 3 steps (D545, D648), the old-player path (D548, D646), the nine Tips and their caps (D600–D604, D645, D649), the Reminders and their caps (D613, D614), REPLAY (D612).

The state lives in one new store key, written at the first start of this build (new player: no sets; old player: sets saved or in the open workout) and at every LOAD BACKUP (D642). The key goes in the backup file and the restored keys; a file with no key uses the old-player rule (D646); a bad value does not refuse the file; the backup version stays. DELETE CHARACTER clears it. TIPS ON / OFF is its own phone key like SOUND, kept by LOAD and DELETE CHARACTER (D647). One switch in the global test config turns teaching off for every test (D643).

**Blocked by:** None (can start immediately; the build starts after day-rail, swipe-log, burger 01–04 and progression are in main).

**Status:** ready-for-agent

- [ ] Unit tests drive the Teacher with event lists and facts and check the Lesson: step order, steps saved over a restart, SKIP ends all, old player gets step 1 then step 2 and no step 3, each Tip once and "each time X while unseen", 2 Tips and 1 Reminder per app open, Reminder 3-show and 20-set stops, priority with the new-area line, TIPS OFF / ON, REPLAY, no Lesson while a burst or the lift is on.
- [ ] Store tests: the key is written at the first start (new and old player); LOAD with the key, with no key (old-player rule) and with a bad key; DELETE CHARACTER clears it and keeps TIPS OFF.
- [ ] The global test switch is on; the whole app behaves as before for every existing test.
- [ ] No UI change.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
