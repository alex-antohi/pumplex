# 07 TIP cues per pattern

Status: open. Needs owner: answered (draft and build; the owner reviews the texts after). Spec rule 5. D234.

## What

- About 20 short cues: 1–3 per movement pattern of D69 (horizontal push, vertical push, horizontal pull, vertical pull, squat, hinge, curl, …). Plain coach cues, no jokes.
- i18n keys `buddy.tip.<pattern>.<n>` in en and ro.
- TIP shows the next cue of the card's pattern in the bubble; it cycles.
- Draft the list in this ticket for the owner first; build after approval.

## Done when

- Unit test: every pattern used by a card has at least one cue.
- Widget test: TIP puts a cue in the bubble; a second TIP shows the next one.
