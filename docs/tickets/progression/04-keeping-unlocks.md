---
title: Keeping unlocks
labels: [wayfinder:grilling]
parent: MAP.md
status: open
assignee:
blocked_by: [01-decision-constraints.md]
---

# Keeping unlocks

## Question

How does the **Highest level** behave? When is it written (each level up, or each count of XP)? Is it in the backup, and what does LOAD BACKUP do with a file that has no Highest level (version 9)? Does the backup version go up? What does DELETE CHARACTER do with it? An old test character on the OPPO has a high level: what is open the first time the new build starts?

## Owner calls

- D416: XP stays not stored; one number, the Highest level, is stored. A level fall must not close an area.
- D419, D424: the Highest level goes into the backup; new key, and does the version go up from 9?
- D421: LOAD on a version 9 file with no Highest level.
- D157: LOAD must not keep the old phone's Highest level.
- D428: take-back never lowers the Highest level.
- D110: colours stay open.
