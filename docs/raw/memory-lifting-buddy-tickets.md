---
name: lifting-buddy-tickets
description: "Lifting buddy feature (D228-D237): parallel ticket plan, integration branch, commit/push and phone rules the owner set on 12 Dec 2026"
metadata:
  node_type: memory
  type: project
  originSessionId: 275f9b42-2235-4f9d-b849-948ffa0507e4
  modified: 2026-12-13T10:44:27.314Z
---

Lifting buddy feature: decisions D228-D237, spec and tickets in docs/tickets/lifting-buddy/, mockup docs/moodboard/lifting-buddy/. D-numbers: see [[buddy-hub-map]] for the next free one (D238-D240: new order, HISTORY, larger dials, ticket 08; D241: dials done right, ticket 09, from two Fable reviews; owner keeps the dials).

Owner rules (12 Dec 2026, overnight run): start the next ticket AT ONCE when its dependency is done, and run independent tickets in parallel (owner: "why hourly? why not in parallel"). Each ticket session commits AND pushes its own branch (an exception to [[branch-no-push]], which is about PDF/IAP work). Never merge into main: the owner merges. Do not ask the owner questions overnight; sessions record their choices in the ticket file. If tokens run out, continue when they reset (an hourly fallback cron in the manager session does this).

Plan (each session: start_session user_asked, fresh, use_worktree true, /implement on the ticket file, cheaper subagent models):
- 01 done: `claude/priceless-morse-f8906d` (57ba4cb).
- Done and pushed: 02 `claude/compassionate-mendeleev-7f6c2b` (702e784), 03 `claude/strange-bassi-6ae282` (3608842), 04 `claude/sweet-gates-c8316a` (9466c36).
- The app refuses start_session on automated turns (cron, session notes). Then SendMessage an IDLE ticket session to take the next ticket on a new branch instead. Assigned 12 Dec ~21:25: 05 -> ticket-04 session (branch lifting-buddy-05), 06 -> ticket-01 session (lifting-buddy-06), 07 -> ticket-02 session (lifting-buddy-07). 07 done: `lifting-buddy-07` (1baa55a). 05 done: `lifting-buddy-05` (edc0136; strip now sets the coming set). 06 dials: owner found they barely turn and trigger the carousel swipe; fix sent to the ticket-01 session. Integration + ticket 08 run in session local_4bdc3da2-0dd0-4bc7-903d-d1007276698d (branch `lifting-buddy`); when 05 and 06 are pushed, SendMessage that session to merge them.
- 05 reps slider and 06 weight dials: in parallel, each cut from the 04 branch, when 04 is done.
- 07 TIP cues: cut from the 02 branch, when 02 is done. Draft and build; the owner reviews the texts in the morning.
- Last: an integration session. It makes a branch `lifting-buddy` from 01, merges 02, 03, 04, 05, 06 and 07, resolves conflicts (mostly workout.dart), runs the touched tests and analyze, does a phone check, and pushes. Then it writes docs/tickets/lifting-buddy/OVERNIGHT.md in the main checkout (uncommitted): branches, commits, tests, choices to review, tip texts.

Phone: the OPPO LRV4L7TSW8T4BECU (360x791 dp). On it com.alex.pumplex is a release build with TEST data (owner: add, log, delete freely). Use a release build with the upload key and `adb install -r`, then real taps and screenshots (see CLAUDE.md). Parallel sessions share the phone: install right before the test, and do the taps and screenshots in one go. Never touch com.alex.gym_app or com.alex.gym_app.anca. Never type the lock PIN.

Before the owner merges `lifting-buddy` into main: delete the untracked docs/tickets/lifting-buddy/ and docs/moodboard/lifting-buddy/ in the main checkout, and revert docs/decisions.md there (the branch has them). The CLAUDE.md phone edits in the main checkout are also uncommitted.

**Why:** parallel work finishes overnight; one integration branch means the owner does one merge, not seven.
**How to apply:** when a ticket session ends done, check its pushed commit, then start every ticket whose dependency is now met.

Status 12 Dec 2026 ~22:45: ALL tickets 01-09 are on `origin/lifting-buddy` (a3c6909), checked: every ticket branch is an ancestor. OVERNIGHT.md is in the main checkout (uncommitted). Fallback cron deleted. Open for the owner: approve the 32 TIP cues (07-tip-cues.md), feel the dial haptics by hand, optionally run the full test suite, then merge `lifting-buddy` into main (after the main-checkout cleanup above).
Cleanup 13 Dec 2026: the ticket sessions and their worktrees are deleted; local ticket branches deleted (all on origin). Local branch `lifting-buddy` kept for the owner's merge.
14 Dec 2026: owner replaces the dials and the reps slider with W1 (prefill + −10/−2.5/+2.5/+10) and R1 (prefill + −/+), tap number = keypad. Research docs/number-input-options.md, prototype docs/moodboard/number-inputs/. Handed to the 'Wayfinder simplification' session, which owns it.
