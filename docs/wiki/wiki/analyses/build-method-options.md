---
title: Body build method options (after fix round 3)
date: 2026-12-13
status: waiting for owner decision
---

# Body build method options

After three fix rounds the slice engine passes the measurement checks but shapes read as plates and corners (flat chest slab, shoulder corner, neck collar, sail lats, hooked buttock). Cause: one superellipse per height cannot hold two pecs, a spine groove or a glute fold.

Fable compared three ways forward (read-only, nothing run, licence facts from memory):

| | A. Slices, restructured | B. Slices + SDF muscle primitives | C. Template mesh (MakeHuman CC0) |
|---|---|---|---|
| Look | Smooth doll, no muscle shapes | Blobby action figure | Real anatomy |
| Sonnet hours | 10-16 | 12-20 | 14-22 |
| Check risk | Low | High | Medium |
| Owner approves | Nothing | Nothing | One download |

Recommendation: C. Keep model.py (ANSUR sections) as the measurement truth; replace tubes.py and fuse.py as the shape source. MakeHuman base mesh and targets are CC0 (app code AGPL, not used). Targets are plain text vertex offsets, loadable with numpy. Fit target weights to the sections, then scale per section until C6 passes. Main risk: superhero exaggeration artefacts. SMPL/STAR/SMPL-X ruled out (account + non-commercial licence).

Checks: C1-C5, C10, C6-C9 transfer. C11 and the web gate need bone weights instead of tube vertices; run C11 report-only at first.

First ticket (5 h, no rig): after the owner's OK, download base mesh + targets, numpy loader, build M40 and F44 at 170 cm fitted to model.py, render front and side, add beside current bodies on check.html. Done: C6 passes on trunk and legs, C11 reported, owner says the shape reads as a body. Fallback: A (front/back profiles only).

Owner questions: OK to download base.obj and targets from github.com/makehumancommunity/makehuman? Keep face, fingers and toes, or smooth to plain head and mitten hands?

Related: [spec](spec.md), [log](../log.md)

## Result of option B (2026-12-14)
Tried on M40 and M44 max: fails C6 on both, and looks worse (balloon pecs, glute ball, hunched back). Not approved. See [log](../log.md).

## Licence check (2026-12-14)
Downloaded MakeHuman assets (base.obj, targets) carry "explicitly released as CC0 in september 2020"; LICENSE.ASSETS.md is CC0 1.0 (commercial use allowed, no attribution required, no trademark rights). The MakeHuman app source is AGPL and is not used. Keep using assets only, never the app code or the MPFB2 add-on (GPL). Not legal advice.
