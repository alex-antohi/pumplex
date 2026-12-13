---
title: Parallel build sessions
aliases: [Integration branch]
type: concept
created: 2026-12-13
updated: 2026-12-13
tags: [process, git, sessions]
sources: [simplify-lessons]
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
- On Windows, a removed worktree can leave a locked folder (Gradle or Dart daemon). Delete it after a restart.

## Related

- [[phone-check]]
- [[flow-tests]]
- [[simplify-lessons]]
