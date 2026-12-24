# Accessibility audit and fixes: lessons (main session notes, 24 Dec 2026)

- Method: a changed copy of test/shots_test.dart wrote the semantics tree, the tap sizes and the contrast
  faults of every screen, in English and Romanian, with text up to 2 times larger. No phone and no TalkBack.
- Main fault: a `Semantics` with `excludeSemantics: true` hides the tap of its child. It needs its own
  `onTap`. The profile tabs, the area colours and the head tags had none.
- Fixed: tap actions; the swipes of the head editor as custom actions on the open chip; name and real value
  on the body sliders; "Weight, 60 kg", "Reps, 8 reps" and "Log set 1" on a set row; "no weight" in place of
  "—"; the exercise name on ADD TO TODAY; keypad and keyboard keys as buttons; the keypad number is a live
  region; the logo is one text and stands still when the phone removes animations; keypad and head chips are
  not cut at 2 times text; the unlogged check mark is 3:1 and the placeholder text 4.5:1.
- Tests: test/a11y_fixes_test.dart.
- Open for the owner: tap areas smaller than 48 dp (class dots 24 x 22, FORGE chips 27 high, day squares
  28 x 44, letter keys 40 high). A larger area changes the design.
- Open: a check with TalkBack on a phone.
