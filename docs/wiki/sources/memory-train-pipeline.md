---
title: "Memory: Train pipeline"
aliases: [Train pipeline]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [process, pipeline]
raw_file: raw/memory-train-pipeline.md
---

# Memory: Train pipeline

## Source

- **Raw file**: [raw/memory-train-pipeline.md](../../raw/memory-train-pipeline.md)
- **Type**: project memory note
- **Date**: 16 Dec 2026

## Summary

The staggered 'train' pipeline for builds. The owner approved it on 16 Dec 2026 after a Fable advisor review.

## Key points

- A train is 1-3 tickets. Stages: Implement, Review, merge, Test, Promote.
- Rules are in docs/pipeline/README.md; status in docs/pipeline/STATUS.md; phone script tools/phone/rc.ps1.
- Swipe-log 01-07 reached main on 16 Dec 2026 (2391f023). D635 and D636 were added.
- Next after it: the progression build, on an integration branch. The owner asked about the light flow first.

State facts are dated. Check the repo before you rely on them.

## Related

- [[build-pipeline]]
