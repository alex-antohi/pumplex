---
name: keep-sessions-clean
description: "Owner wants an orchestrator to keep sessions clean: remove merged worktrees/branches, archive done sessions, /handoff long ones (15 Dec 2026)"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 2b5956de-8eb1-408c-b089-64406e7df5e7
  modified: 2026-12-15T17:37:50.590Z
---

Owner (15 Dec 2026): keep sessions clean without asking. Delete worktrees and branches once merged (into main or fully contained in a kept branch). Archive done sessions. Tell a session with a long transcript to run /handoff and go on in a new session. File sessions under the sidebar section "🎼 Orchestrator".

SCOPE (owner correction, same day): orchestrate and clean ONLY the 3 wayfinder maps (progression, burger-menu, tutorial), swipe-log ("Log redone") and day-rail ("Day drag strip"), plus their child sessions. Never touch multiplayer / more-sports (not done) or non-pumplex sessions.

Build tickets (owner OK, 15 Dec 2026): the orchestrator starts each build ticket itself as a fresh worktree session with a short brief, not via the original map/effort session (those can only make cards on a message turn, and are long). Always message the original session at once that its work was started, with the new session's id, so it does not start it twice.

**Why:** many parallel map and ticket sessions pile up.
**How to apply:** only delete local branches that `git merge-base --is-ancestor` or `--contains` proves are kept elsewhere; never delete unmerged research or `original`; do not delete remote branches without asking. See [[archive-as-you-go]], [[cross-map-order]].
