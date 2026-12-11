# 04 The undo shows −1 SET

Status: done. Needs owner: no. Spec rule 4.

## What

- `AreaScene` gets `undoRun` (goes up on every undo). When it goes up and the count went down, the scene shows `workout.minusOne` in `burstMutedInk` at the burst place for 800 ms (key `undo-text`). It does not rise with reduced motion.
- New text key `workout.minusOne` in `en.json` and `ro.json`.

## Done when

- Widget test: after an undo the text `−1 SET` shows, and after 1 s it is gone. After a set it does not show.
