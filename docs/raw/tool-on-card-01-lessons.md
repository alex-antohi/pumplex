# Tool on the card, ticket 01: fixed focus row (26 Dec 2026)

- ADD EXERCISE has four parts that never move: UPPER, LOWER, CORE, FULL BODY. The muscles of the lit part are
  below them. The owner did not like chips that take the place of other chips.
- The focus chips use their own search words (`focus.<id>`), made only by one table (`chalkFocus`). The old
  `body.*` and `pattern.*` words stay for FORGE, which is hidden. A jump has the old legs word, but only the
  FULL BODY focus word.
- A row of equal chips with large text: measure the words with `TextPainter` and the screen's text scaler.
  Then choose two or three chips in a line, and put a two-word label on two lines. `FittedBox` is the last
  step, so no word is cut.
- A widget test that measures words must load the real font with `FontLoader`. The test font is much wider.
- Not checked: the phone and TalkBack (ticket 06).
