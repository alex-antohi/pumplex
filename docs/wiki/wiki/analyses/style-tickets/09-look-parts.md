---
title: "09: Look parts for each sex"
aliases: [style ticket 09]
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 09: Look parts for each sex

**What to build:** One base set of forearms, fists and boots for each sex, from method 1's art, scaled by the muscle and fat factors (forearms, fists) and by foot length (boots). After this ticket no body needs a method 1 build to render.

**Blocked by:** 08

**Status:** done

- [x] Every body renders with no method 1 blend. (Forearm, fist and boot art is saved in `rules/look_parts.json`; `tests/test_inputs.py` checks that the entry reads no method 1 file.)
- [x] Test: fists are at least as wide as the wrist; boots follow the foot length. (`tests/test_look_parts.py`, also every row against method 1 within 2 cubes on the 8 corners.)
- [x] The page shows the 8 corners with the rule-built parts. (Rendered 15 Dec 2026; owner marks them again.)

## Related

- [[style-tickets]] — all style rule tickets
