---
title: Play release
aliases: [Google Play release]
type: concept
created: 2026-12-16
updated: 2026-12-16
tags: [release, play]
sources: [memory-play-release]
---

# Play release

The app goes to Google Play on the closed testing track. State facts below are dated and change fast.

## Rules

- Build a release with flutter build appbundle in a clean worktree of main. Copy android/key.properties; never read it.
- Upload through the browser. The owner drags the .aab, because it is over the tool file limit.
- Write en and ro release notes. Stop before 'Start rollout' and ask the owner. A new .aab needs the owner OK.
- After each upload, bump pubspec to the next version name and code without asking (owner, 16 Dec 2026).
- Keep the OPPO off Play updates. It runs a sideload with the upload key; a signature difference means an uninstall, and that wipes data.

## State

- 7 Dec 2026: 1.0.2 (vc 4) released.
- 14 Dec 2026: 1.0.3 (vc 5) sent for review.
- 16 Dec 2026: pubspec holds 1.0.4+6. The OPPO sideload is vc 4007; the next sideload needs build-number 2008 or higher.

## Related

- [[build-pipeline]]
- [[memory-play-release]]
- [[phone-check]]
