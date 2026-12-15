---
title: Keeping unlocks
labels: [wayfinder:grilling]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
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

## Resolution

Done on 15 Dec 2026 with the owner. Decisions D555–D559.

- **Where (D555):** a new field `highestLevel` in the profile. The profile is in the backup, so no new save key (D424 holds). XP stays not stored (D416 changes only by this one number).
- **When (D556):** each count of the level (app start, after a set, after LOAD) sets Highest = the bigger of Highest and the level. UNDO, REMOVE, DISCARD, MELT and rule changes never lower it (D428). Areas, mark colours (D110) and items open by the Highest level. A picked area or colour stays picked when the level falls.
- **Backup (D557):** the version stays 9; the field is optional. A file with no field: Highest = the level counted from its sets. A file with the field: the bigger of the field and the counted level. The old phone's number never stays (D157, D421).
- **DELETE CHARACTER:** wipes the Highest level with the profile (D555).
- **First start of the new build (D558):** a profile with no field gets the level counted now. Its opens come quietly, with no unlock card. The OPPO test character opens every area up to its level.
- **Level reached again (D559):** an unlock card shows only when the Highest level passes a ladder level. No card for a level the player had before.
