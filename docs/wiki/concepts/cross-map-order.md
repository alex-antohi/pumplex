---
title: Cross-map order
aliases: [Map order]
type: concept
created: 2026-12-16
updated: 2026-12-23
tags: [process, order]
sources: [memory-cross-map-order]
---

# Cross-map order

Several maps change the same files. The owner rule (15 Dec 2026): start work when you can, but never build UI that another map will make old.

## Code lane

One writer at a time on workout.dart, exercise_card.dart, set_rows.dart and lift.dart.

- Done, in main: day-rail, swipe-log, the burger build ([[burger-menu]]) and progression 01-06 ([[progression]]), all by 16 Dec 2026; then [[rows-setup-sheets]] on 20 Dec 2026, which replaced the row swipes.
- Left: the tutorial build with progression 07, last. It teaches the real controls ([[tutorial]]).

## Decision lane

Decision tickets need no code and can run at any time. (The burger place and the level button, which share the Home header, are both built.)

## Device tests

- Every code change is checked on a real phone, not on the emulator (the reasons are in [[phone-check]]).
- One device user at a time. Who checks, and on which phone, is an open owner question: see [[phone-check]].

## Related

- [[build-pipeline]]
- [[burger-menu]]
- [[d-number-blocks]]
- [[memory-cross-map-order]]
- [[phone-check]]
- [[progression]]
- [[rows-setup-sheets]]
- [[tutorial]]
