---
title: "Memory: Cross-map order"
aliases: [Cross-map order]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [process, order]
raw_file: raw/memory-cross-map-order.md
---

# Memory: Cross-map order

## Source

- **Raw file**: [raw/memory-cross-map-order.md](../../raw/memory-cross-map-order.md)
- **Type**: project memory note
- **Date**: 15 Dec 2026

## Summary

The owner rule for the order of work across the parallel maps. No UI may go out of date, so some builds wait for others.

## Key points

- Code lane order: day-rail, swipe-log, burger build, progression build, tutorial build last.
- Decision lane (no code) can run now: burger 04-05, progression 04-06, tutorial 03-06.
- Every code ticket is tested on a device. The merging session runs tools/phone/check.ps1; parallel ticket sessions never use the device.
- Status notes inside the file are dated 15 Dec 2026 and are old now.

State facts are dated. Check the repo before you rely on them.

## Related

- [[cross-map-order]]
