---
title: State of the body engine
aliases: [state, old generator]
type: analysis
created: 2026-12-13
updated: 2026-12-13
tags: [body-engine, history]
sources: [grill_2026-12-13.md, owner_notes_2026-12-11.md]
---

# State of the body engine (13 Dec 2026)

- A generator exists: `docs/moodboard/lifter-3d/blender/pilot/GENERATOR.md` (plan) and `pilot/generator/` (code, PROGRESS.md).
- It builds 50 bodies: 2 sexes x 5 fat x 5 muscle, from ANSUR II fits (`fits.json`) plus style numbers (`style.json`: KB 1.65, KD 0.70) and today's steps (`steps.json`).
- Body code today: sex + muscle + fat digit, e.g. M04, F44.
- Height is ONE table, the same for all 50 (GENERATOR.md section 2). The 5 height steps are new: 250 bodies.
- Rendered: only the 8 test bodies (front + side). The other 42: json and meshes, no render.
- Deferred: traps and blades, crack test, outfit masks (D203) and the 4 outfits, heads for the 42.
- Known look issues: legs blockier, plain shoe, shoulders slope straight from the neck.
- Owner notes still open: ../../raw/owner_notes_2026-12-11.md (pointy butts, wide legs on F44/M44, pointy F44 bust, squished F44 head).

## Related

- [[spec]]: the new engine that replaces this
- [[ansur-ii]]: data the old generator also used
- [[owner-notes-2026-12-11]]: notes on these old bodies
