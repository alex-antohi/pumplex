---
title: Build pipeline
aliases: [Train pipeline]
type: concept
created: 2026-12-16
updated: 2026-12-23
tags: [process, pipeline]
sources: [memory-train-pipeline, memory-lighter-pipeline, memory-keep-sessions-clean]
---

# Build pipeline

How the owner and the orchestrator session ship builds. State facts are dated 16 Dec 2026 and can be old.

## The train

- A train is 1-3 tickets. The rules are in docs/pipeline/README.md. Only the orchestrator edits docs/pipeline/STATUS.md.
- Stages: Implement, Review, merge, Test, Promote.
- Implement: at most 2 sessions. Each writes a report in docs/pipeline/reports/. It writes no decision rows (none exist any more), never uses adb, and pushes a branch without a merge.
- Review: a Sonnet session runs /code-review medium and the full suite once.
- Test: the orchestrator runs tools/phone/rc.ps1 and the phone steps of the report. Then the owner tries the build.
- Promote on the owner verdict: OK, blocker (small: RC X.1; large: revert) or follow-up (later train).
- Stop new implement work when 2 trains wait for the owner's phone check. Make no train for migrations or open-feel UI.
- The orchestrator is the only phone gate. A lock file stops two sessions from using the OPPO at once. See [[phone-check]].

## The lighter flow

- This is the flow in force. On 16 Dec 2026 the owner said the train steps were overkill; the train above is history unless the owner asks for it.
- For the rest of an effort, batch the tickets. Sessions push a branch and a short report. The orchestrator merges, runs the full suite once, makes one RC and one phone pass, then asks the owner once. Each change runs only its touched tests.
- Skip a separate review session unless the diff is risky (auth, payments, migrations, over 400 lines).
- Ask the owner before you use the light flow on a new big effort.
- Swipe-log 01-07 reached main on 16 Dec 2026 with the train flow. The C.1 fix came from a phone check: a swipe row used an 18 dp slop and the day pager stole the swipe.

## Clean-up rules

- The orchestrator deletes merged worktrees and local branches without asking. Prove the merge with git merge-base --is-ancestor.
- It archives done sessions and tells long sessions to run /handoff.
- It never deletes unmerged research, the original branch or remote branches without asking.
- The orchestrator starts each build ticket as a fresh worktree session and tells the original session at once.

## Related

- [[cross-map-order]]
- [[d-number-blocks]]
- [[memory-keep-sessions-clean]]
- [[memory-lighter-pipeline]]
- [[memory-train-pipeline]]
- [[parallel-build-sessions]]
- [[phone-check]]
- [[play-release]]
- [[progression]]
- [[tutorial]]
- [[workout-buddy]]
