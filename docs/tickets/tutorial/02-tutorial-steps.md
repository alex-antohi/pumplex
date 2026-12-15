---
title: Tutorial steps from Setup to the first FINISH
labels: [wayfinder:grilling]
status: closed
assignee: claude
parent: MAP.md
blocked_by: [01-research-how-apps-teach.md]
---

# Tutorial steps from Setup to the first FINISH

## Question

What are the steps of the Tutorial, in order, from the first open of the app to the first FINISH?
For each step: what it teaches, what starts it, what the player does, what ends it, and which tool it uses
(Buddy tip, nudge, pulsing ring, spotlight). Cover the nudges in the Setup (CHARACTER, the head editor,
CLASS), the first set (swipe right), DONE, edit and delete a set, and FINISH. Also: the swipe-only path
for existing players after the update, how the steps sit with the D512 open-row nudge, where SKIP is,
and what happens if the player leaves mid-step (closes the app, opens CHALK).

## Resolution (15 Dec 2026)

Owner answers, two grilling rounds. Decisions D544–D550 in `docs/decisions.md`; rules in `docs/product-rules.md`
(section Tutorial).

| Step | Starts | Tool | Ends |
|---|---|---|---|
| Setup | each step opens | slider thumbs nudge once; head rings (no text) | — |
| 1 First set | LET'S GO burst ends | spotlight + ring on the open row + tip | the set logs |
| 2 Edit and remove | FIRST SET! burst and the Buddy's lift end | logged row nudges left once + tip | next log or any tap |
| 3 FINISH | no unlogged set left (D454) | ring on FINISH + tip | SAVE, DISCARD or 4-hour auto-save |

- Existing players: step 1 only, once, ring + tip, no spotlight (D548).
- SKIP in the bubble ends all; steps are saved; CHALK or the Profile hides a step (D547).
- Reduced motion and screen readers: D550. No XP (D549). D512 nudge unchanged.

Tip text drafts (owner reviews; ro words to check against D414 / D467):

| Key | en | ro |
|---|---|---|
| `tutorial.logSet` | Swipe the set right to log it. | Glisează seria spre dreapta ca s-o notezi. (D616) |
| `tutorial.swipeFurther` | Swipe further, past the middle. | Glisează mai departe, peste mijloc. |
| `tutorial.swipeNotTap` | Swipe, don't tap. | Glisează, nu atinge. |
| `tutorial.openSet` | Tap a set to open it. | Atinge o serie ca s-o deschizi. (D616) |
| `tutorial.editRemove` | Tap a set to change it. Swipe it left to remove it. | Atinge o serie ca s-o schimbi. Glisează-o spre stânga ca s-o scoți. (D616) |
| `tutorial.finish` | Tap FINISH to save the workout. | Atinge TERMINĂ ca să salvezi antrenamentul. |
| `tip.done` | Swipe right when you are done. | Glisează spre dreapta când ai terminat. |
| `tutorial.skip` | SKIP | SARI PESTE |

Changed by D610: there is no tap-to-log setting, so the lines always say swipe. (Old note: the step 1 and `tip.done` lines
said tap, not swipe.)
