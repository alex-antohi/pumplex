---
name: lighter-pipeline
description: "Owner (16 Dec 2026): ticket/train ceremony is overkill; finish efforts with fewer stages"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 71b6e241-18e6-4c1c-b122-33d8cc5c3742
  modified: 2026-12-16T09:34:52.438Z
---

Owner, 16 Dec 2026, during swipe-log train C: "all those tickets were a little overkill, can you just get it done?"

**Why:** the train pipeline (implement, separate review session, per-train RC, owner verdict per train) slowed the swipe-log effort down.
**How to apply:** for the rest of an effort, batch the remaining tickets: sessions push a branch and a short report, the orchestrator merges, runs the full suite once, does one RC + one phone pass for everything, then asks the owner once before main. Skip separate Sonnet review sessions unless the diff is risky (auth, payments, migrations, >400 lines). Ask before applying the same light flow to the next big effort (progression, tutorial). Related: [[train-pipeline]].
