---
title: Which things get a first-time Tip
labels: [wayfinder:grilling]
status: closed
assignee: claude
parent: MAP.md
blocked_by: [02-tutorial-steps.md]
---

# Which things get a first-time Tip

## Question

Outside the Tutorial, which things get a Tip the first time the player meets them (for example CHALK,
the plan and plan days, FORGE, XP and critical sets, levels and mark colours, the Profile, BACKUP)?
For each: the trigger, the one-line text (en and ro, plain, no joke lines), and whether a nudge or ring
goes with it. How many tips can show in one session, and what waits for later?

## Resolution (15 Dec 2026)

Owner answers, one grilling round (6 questions). Decisions D600–D604 in `docs/decisions.md`; rules in
`docs/product-rules.md` (section Tutorial). D605–D609 are free; D610–D619 stay for ticket 05.

| # | Tip | Trigger | Tool | Old players |
|---|---|---|---|---|
| 1 | CHALK | first open | bubble at the sheet top, ring on body tags | seen |
| 2 | Lifted card | CHALK closes after its first add | ring on the new card's title | yes |
| 3 | Plan days | first Home open with 2+ plan days, before the first set, after the first workout | day page nudges left once, ring on the day name | yes |
| 4 | Buddy tap | first set of the 2nd workout, after the burst and the lift | ring on the Buddy | seen |
| 5 | FORGE | first open | bubble at the sheet top, ring on MOVE | seen |
| 6 | CRITICAL | after the first CRITICAL! burst | none | seen |
| 7 | Level | after the first LEVEL burst | ring on the level button (D617; progression D560–D565) | seen |
| 8 | Backup | after the 3rd SAVE | ring on the burger — **check after burger 05** | yes, after the next SAVE |

- One Tip at a time; at most 2 new Tips per app open; Tips wait for the Tutorial (or SKIP), the bursts and the
  Buddy's lift; a Tip that cannot show waits for its next trigger (D601).
- A Tip ends at the tap or gesture it teaches, or at the next log or tap.
- No Tip for XP in general, mark colours, the DAY sheet or the profile tabs (D600).
- `tip.done` (D545) says tap when the tap-to-log setting is on.

Tip text drafts (Claude drafts, owner reviews, D283; no joke or flavour lines):

| Key | en | ro |
|---|---|---|
| `tip.chalk` | Pick a body part or a tool, then tap ADD IN DAY. | Alege o parte a corpului sau un echipament, apoi atinge ADAUGĂ ÎN ZI. |
| `tip.forge` | Fill the slots to make your own exercise. | Completează câmpurile ca să-ți faci propriul exercițiu. |
| `tip.liftCard` | Hold an exercise name to move it or drop it on the trash. | Ține apăsat numele exercițiului ca să-l muți sau să-l arunci la coș. |
| `tip.planDays` | Swipe for your other days. Hold a day name to move the day. | Glisează ca să vezi celelalte zile. Ține apăsat numele zilei ca s-o muți. |
| `tip.buddy` | Tap me for tips and the history of this lift. | Atinge-mă pentru sfaturi și istoricul acestui exercițiu. |
| `tip.critical` | A critical set gives 3 times the XP. | O serie critică dă de 3 ori mai mult XP. |
| `tip.level` | Tap your level to see your rewards and your profile. | Atinge nivelul ca să-ți vezi recompensele și profilul. | (D617)
| `tip.backup` | Save a backup in the Menu to keep your data on a new phone. | Salvează un backup din Meniu ca să-ți păstrezi datele pe un telefon nou. |

For the spec: the app's ro word for a set is "seria" (`card.trash`); the ticket 02 drafts say "setul". Pick one.
For ticket 05: the "seen" state of each Tip and the tips-off setting.
