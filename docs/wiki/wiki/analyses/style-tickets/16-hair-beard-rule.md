---
title: "16: Hair and beard rule, first pair"
aliases: [style ticket 16]
type: analysis
created: 2026-12-16
updated: 2026-12-16
tags: [body-engine, style-rule, ticket]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# 16: Hair and beard rule, first pair

**What to build:** A rule that puts a hair style and a beard on any rule-built head, shown with one hair (crop) and one beard (full). The bald head, the hair and the beard are separate pieces, so any hair goes with any beard. Each piece is whole from all sides (front, side, back), because the new bodies turn. The choice goes in as two names, the same names as in the app (`hairStyleIds`, `facialHairIds`). Hair and beard have their own colour codes, so each takes its own colour later, as in the app (D197).

**Blocked by:** 05, 15

**Status:** ready-for-agent

- [ ] The head without hair and beard is a full head: no hole and no wrong colour where the hair was.
- [ ] Crop and the full beard fit the head on all 5 fat numbers of both sexes: no gap to the skin, no skin cube through the hair, nothing over the visor or the mouth.
- [ ] Test: the body under the head does not change with any choice. Test: without a choice the 10 approved bodies stay as they are, cube by cube.
- [ ] Hair and beard have two different colour groups.
- [ ] A check page shows crop, the full beard, both and none, from the front, the side and the back, on a thin and a wide head of both sexes, with marks for the owner.

## Related

- [[style-tickets]]: all style rule tickets
- [[05-head-rule]]: the head
- [[17-hair-styles]], [[18-beards]]: the other styles
