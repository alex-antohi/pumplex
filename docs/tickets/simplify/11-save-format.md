---
title: Save format
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 06-rules-and-words.md
---

# Save format

## Question

What is the simplest store shape now that no old save must load (map Notes) and the XP rules are simpler
(D406–D408)? XP no longer depends on the mode or a hidden score. Can XP be computed from the sets (10 a set, the
10-set cap, the first-set bonus, the repeatable critical roll) and not stored as XP events? What goes: the
old-app freeze (`oldSetXp`), legacy XP, the stored mode per session, `recapSeen`? What must the new backup
format hold so that SAVE BACKUP and LOAD BACKUP stay? Player side first: the player sees no change but a
faster, safer backup.

## Resolution (13 Dec 2026)

Decisions D416–D421 in `docs/decisions.md`. The owner said "yes to all" to the recommended answers in one round
(relayed by the map session). That yes stands as the OK on this summary.

- XP is not stored: it always comes from the saved sets with today's rules. The XP events key goes, and the
  take-back needs no extra code. A rule change also changes old XP (D416). The CRITICAL! roll seed stays as it is;
  the D408 test for a removed middle set still applies. No round asked about the seed; keeping it is the simplest
  choice.
- All old-save code goes: legacy sessions and XP events, `oldSetXp`, the UPGRADE scene, the old and `*_v0_backup`
  keys, `recapSeen` and the original-app import in the app. `tools/import_original.mjs` stays on `main` for the
  owner to decide (D417).
- A workout record holds id, day, times, source and the sets with kg and reps. Class, mode, area, `score` and
  `loaded` go (D418).
- The backup holds everything the player made, now with the chosen variants. Language, sound and screen state
  stay on the phone (D419).
- One saved document is the backup file (version 9); screen state has its own small keys (D420).
- LOAD checks the whole file first: all or nothing. Old files (version 8 and older) are refused (D421).

Player side: the same SAVE BACKUP and LOAD BACKUP buttons; the backup is complete, faster and cannot half-load.
Code side (for the spec): about 600 lines of migration code in `lib/store.dart` go, and `importBackup` has one path.
No new fog.
