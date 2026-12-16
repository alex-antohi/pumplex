---
title: "13: Skeleton file in today's full format"
aliases: [style ticket 13]
type: analysis
created: 2026-12-14
updated: 2026-12-15
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 13: Skeleton file in today's full format

**What to build:** Write each body's skeleton in today's full skeleton format (joints, landmarks, parts with boxes and voxel counts, bones, centre of mass, metrics), with the joints moved by the style rule, so the lift engine reads it unchanged.

**Blocked by:** 05, 09

**Status:** done

- [x] The lift engine's skeleton loader and its prepare step accept the file for the 8 corners.
- [x] Test: every joint lies inside its body part; the part boxes contain their cubes.

## Result

- `style_rule/skeleton_file.py` writes the 8 files to `style_rule/skeletons/`. Test: `style_rule/tests/test_skeleton_file.py`. See STYLE-RULE.md, "The skeleton file".
- The engine reads the files unchanged (`fk.load_skeleton`, `fk.prepare`, `fk.fk` at rest: no limit hit).

## Related

- [[style-tickets]] — all style rule tickets
