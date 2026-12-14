---
title: "13: Skeleton file in today's full format"
aliases: [style ticket 13]
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule, ticket]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# 13: Skeleton file in today's full format

**What to build:** Write each body's skeleton in today's full skeleton format (joints, landmarks, parts with boxes and voxel counts, bones, centre of mass, metrics), with the joints moved by the style rule, so the lift engine reads it unchanged.

**Blocked by:** 05, 09

**Status:** ready-for-agent

- [ ] The lift engine's skeleton loader and its prepare step accept the file for the 8 corners.
- [ ] Test: every joint lies inside its body part; the part boxes contain their cubes.

## Related

- [[style-tickets]] — all style rule tickets
