---
title: "15: All 50 bodies on one page"
aliases: [style ticket 15]
type: analysis
created: 2026-12-16
updated: 2026-12-16
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 15: All 50 bodies on one page

**What to build:** One check page with the 50 bodies of one height (175 cm; both sexes, muscle 0 to 4, fat 0 to 4), front view, so the owner can find steps that look wrong before the next ticket adds heights.

**Blocked by:** 12

**Status:** done. The owner, in chat, on the page with variant D (16 December 2026): "everything looks good". All 50 bodies are PASS in `all50/marks_r4.json`.

- [x] All 50 bodies build and render with the check page's camera, light and outline.
- [x] The page shows one table for men and one for women, muscle across and fat down, at one scale, with the 10 approved bodies marked.
- [x] Each body has PASS, FAIL and a note; marks are saved with the picture's sha.
- [x] Marks are written to a file on disk.
- [x] Bodies and steps that look wrong are listed here, not fixed.

## Result (16 December 2026)

Page: http://localhost:8139/docs/moodboard/lifter-3d/style_rule/all50/index.html. Code: `style_rule/all50/` (`make.py`, `blender_all50.py`, `index.html`). The front views of M00, M04, M22, F04, F44 and M40 are byte-identical to the check page's frames.

Marks: the saver (`page/save_marks.py`) takes only the groups `marks` and `eye_test`, so the page keeps the marks in the browser only (one entry for each body, with the sha), with buttons to copy or download them. To write them into the file: add `all50` to `GROUPS`, restart the saver, set `IN_FILE = true` in the page.

Looks wrong (not fixed):

- M34, M43, M44: the shoulder top is a flat shelf and the arm stands far out; the arm joins the shoulder badly.
- M30 to M44, most on M34 and M44: one long chest line across with bent ends; it can read as a breast.
- Fat 2 to 3, both sexes: the curved belly line appears suddenly.
- Fat 1 to 2, men: the abs lines of M12 to M14 are gone on M22 to M24.
- Side chest lines (men): on M13, M14 and M24, not on M23 or M33; on M13 they are broken, with a small mark on one side only.
- M00 has no chest line, M10 and M20 have two short dashes: more fat adds a line.
- M01 to M11: the chest and abs cross almost disappears.
- F00 to F10: the waist grows 8 cubes (22 to 30), more than each later fat step (mostly 4 to 6).
- F14: two dark shadow patches on one side of the trunk look like lumps.

## Related

- [[style-tickets]]: all style rule tickets
