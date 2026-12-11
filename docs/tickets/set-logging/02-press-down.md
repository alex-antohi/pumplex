# 02 The object sinks while the finger is down

Status: done. Needs owner: no. Spec rule 2.

## What

- `AreaScene` keeps a `_down` flag from `onTapDown` / `onTapUp` / `onTapCancel` (and the long-press end).
- While `_down`, the object is translated 1 art px down (key `world-object-sprite` on the transform for tests).

## Done when

- Widget test: after a pointer down on the object, the object offset is 1 art px × scale; after up it is 0.
