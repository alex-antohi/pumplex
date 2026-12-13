---
title: Profile shape
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 01-baseline-numbers.md
---

# Profile shape

## Question

What is the simplest PROFILE that still holds the lifter editor, past sessions, backup and restore, and
DELETE CHARACTER? Do the small workout tile, the session tile and the BODY / CLASS / AREA tabs stay?

## Resolution (13 Dec 2026)

Decisions D394–D399 in `docs/decisions.md` (owner, two grilling rounds and a prototype; round 2 by the owner's
"yes to all", relayed by the main session).

- One door: only the level bar opens the profile. The small workout tile and the shrink go; the profile is full
  height with BACK at the top (D394).
- One tab row: BODY | CLASS | AREA | SESSIONS. The tabs are the only switch (the flick goes). It opens on BODY
  (D394).
- Past sessions are the SESSIONS tab: the LAST SESSION tile and the LIFTER tile go; a row opens one session, read
  only (D395).
- SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER sit together under the list on SESSIONS; both confirms stay (D396).
- Back: head editor → BODY, one session → list, any tab → home; a tab change is not a back step (D397).
- Not changed: the head editor, the mark colours on AREA, the difficulty on CLASS (counts are ticket 06's). The
  empty list shows only NOTHING HERE YET. (D398).
- Words: **Profile** and **Past sessions** in `GLOSSARY.md`; "history" is not the list (D399).
- Effect: profile screens 3 → 2 (S9 merges into S8; S10 stays). Top row 3 items → 1 (BACK). Ways to switch the
  editor 2 → 1. Taps from the profile to past sessions: 1 (was 1); to a backup button: 1 (was 0, the cost of a
  short top row).
- Prototype: `docs/moodboard/simplify/profile-shape.html` (5 phones: each tab and one session). No new fog.
