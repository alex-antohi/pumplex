# 02 Coach bubble and lines

Status: open. Needs owner: no. Spec rule 7. D231.

## What

- A bubble over the buddy in the world. It shows the newest coach line and keeps it until the next one.
- The i18n keys of the spec table in `en.json` and `ro.json` (Romanian written to the same meaning, no jokes).
- Lines: on card show → setPlan / setPlanBw; on DONE → myTurn, or beatLast when the set beats last time; on NEXT MOVE → nextMove; on ONE MORE SET → oneMore; on UNDO → undo; on the last card after its target → lastMove.
- A pure function picks the line from the state, for unit tests.

## Done when

- Unit tests of the line picker for each event.
- Widget test: after DONE the bubble shows the myTurn text.
- No line holds a joke or filler praise (owner rule).
