---
title: "Memory: Keep sessions clean"
aliases: [Keep sessions clean]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [process, orchestrator]
raw_file: raw/memory-keep-sessions-clean.md
---

# Memory: Keep sessions clean

## Source

- **Raw file**: [raw/memory-keep-sessions-clean.md](../../raw/memory-keep-sessions-clean.md)
- **Type**: project memory note
- **Date**: 15 Dec 2026

## Summary

The owner rule that the orchestrator keeps sessions, branches and worktrees clean without asking.

## Key points

- Delete worktrees and local branches once they are merged. Prove it with git merge-base --is-ancestor.
- Archive done sessions. Tell a long session to run /handoff.
- Scope: only the map efforts (progression, burger-menu, tutorial), swipe-log and day-rail, plus their child sessions.
- The orchestrator starts each build ticket as a fresh worktree session and messages the original session at once.

State facts are dated. Check the repo before you rely on them.

## Related

- [[build-pipeline]]
