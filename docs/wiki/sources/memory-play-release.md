---
title: "Memory: Play release"
aliases: [Play release]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [release, play]
raw_file: raw/memory-play-release.md
---

# Memory: Play release

## Source

- **Raw file**: [raw/memory-play-release.md](../../raw/memory-play-release.md)
- **Type**: project memory note
- **Date**: 14-16 Dec 2026

## Summary

The plan and state for uploads to the Google Play closed testing track.

## Key points

- Track: closed testing (Alpha). Version code 4 (1.0.2) went live 7 Dec 2026; 1.0.3 vc5 went to review 14 Dec 2026.
- pubspec holds the next Play release: 1.0.4+6 (16 Dec 2026). Bump it after each upload.
- The OPPO sideload uses versionCode 4007; split-per-abi adds 2000, so the next sideload needs build-number 2008 or higher.
- A new .aab needs the owner OK. Stop before 'Start rollout'.

State facts are dated. Check the repo before you rely on them.

## Related

- [[play-release]]
