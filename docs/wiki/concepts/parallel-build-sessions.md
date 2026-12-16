---
title: Parallel build sessions
aliases: [Integration branch]
type: concept
created: 2026-12-13
updated: 2026-12-16
tags: [process, git, sessions]
sources: [simplify-lessons, home-list-lessons]
---

# Parallel build sessions

Many build tickets run at once in separate sessions. They meet on one integration branch.

## How

- Cut the spec into tracer-bullet tickets with blocking edges. Start every ticket whose blockers merged.
- Each ticket session works in its own worktree. When done, it merges into the integration branch
  (fetch first, keep both sides' intent), reruns the touched tests and pushes. Never main.
- Give a cheaper model (Sonnet) to each build session. Give a Fable advisor to hard tickets (data model,
  architecture) before any code.
- Tell parallel sessions which shared files they both touch (main.dart, workout.dart, the i18n files).
- Send each tester the new commit after each merge. Route each bug to the session that knows the area.
- Archive a session and remove its worktree as soon as its work is merged.
- Give each bug one owner session. Tell the tester and the owner which session has it.
- A message to a busy session waits behind its turn. A "change of plan" can arrive after the session acts.
- Send later bugs in an area to the session that built it, not to a new session.
- A session cannot be started from an automated turn (another session's report). Propose a card, or
  start it on the owner's own message.
- Hand out D-numbers in the briefs. See [[decision-log]].
- The owner deletes merged remote branches; the auto-mode guard blocks it.
- On Windows, a removed worktree can leave a locked folder (Gradle or Dart daemon). Delete it after a restart.

## Related

- [[phone-check]]
- [[flow-tests]]
- [[simplify-lessons]]
- [[home-list-lessons]]
- [[decision-log]]
- [[build-pipeline]]
- [[lifting-buddy]]
