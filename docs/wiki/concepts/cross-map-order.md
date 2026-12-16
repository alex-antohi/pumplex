---
title: Cross-map order
aliases: [Map order]
type: concept
created: 2026-12-16
updated: 2026-12-16
tags: [process, order]
sources: [memory-cross-map-order]
---

# Cross-map order

Several maps change the same files. The owner rule (15 Dec 2026): start work when you can, but never build UI that another map will make old.

## Code lane

One writer at a time on workout.dart, exercise_card.dart, set_rows.dart and lift.dart.

1. Day-rail tickets.
2. Swipe-log tickets, after day-rail 04.
3. Burger build 03-04, then the progression build ([[progression]]). The progression build waits for day-rail, swipe-log, the tutorial map and the burger map in main (D573).
4. Tutorial build last. It teaches the real swipes, rail, burger and level button ([[tutorial]]).

State on 15 Dec 2026: the day rail and the burger build were in main. Swipe-log reached main on 16 Dec 2026 (see [[build-pipeline]]).

## Decision lane

Decision tickets need no code and can run now. The burger place ([[burger-menu]]) closes before the progression level button, because both use the Home header.

## Device tests

- Every code ticket is tested on a phone or the emulator.
- The merging session runs tools/phone/check.ps1 after each merge. One device user at a time.
- The Samsung had the Play install on 15 Dec 2026, so sideload checks go to the OPPO. See [[phone-check]].

## Related

- [[build-pipeline]]
- [[burger-menu]]
- [[d-number-blocks]]
- [[memory-cross-map-order]]
- [[phone-check]]
- [[progression]]
- [[tutorial]]
