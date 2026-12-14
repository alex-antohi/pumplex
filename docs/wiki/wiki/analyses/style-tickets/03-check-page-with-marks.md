---
title: "03: Check page with saved marks"
aliases: [style ticket 03]
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule, ticket]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# 03: Check page with saved marks

**What to build:** A page that shows method 1 and the rule-built body side by side, front and side view, for M40, M00, F00 and F44, with PASS / FAIL and a note per body. The marks are saved in a file in the repo, not only in the browser, and the marks from the eye test (R1, R2) are carried over. One render command renders the bodies from the module output and waits while another Blender runs.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] The page shows 4 bodies, method 1 next to the new body, front and side.
- [ ] Marks and notes are saved to a file in the repo and load again after a rebuild; the eye test marks are kept.
- [ ] The render command waits for a running Blender instead of exiting.
- [ ] The page reads the body list file from ticket 01, so later tickets add bodies without editing the page code.

## Related

- [[style-tickets]] — all style rule tickets
