# 01: Bar takes a button set per state (prefactor)

**What to build:** The dialogue bar draws any set of buttons, chosen by the screen state (HOME, NEW WORKOUT choice, active workout, results), with a big button or none, and reports its own height to the workout layout maths. Nothing the lifter sees changes yet: today's buttons come out of the new per-state set.

**Blocked by:** None (can start immediately)

**Status:** done, not merged (branch `claude/buddy-hub-01-097227`)

Spec: `../buddy-hub/SPEC.md`. Decisions: D271, D273, D276. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] The bar takes its buttons (labels, actions, enabled, big or small) from a per-state set, not hard-coded rows.
- [x] Its height follows the set (one row or two) and the workout layout uses that height.
- [x] Today's HOME and workout bars look and behave exactly as before (existing `dialogue_bar_test` passes).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping). *Not run: no visual change, so the brief for this ticket skipped it.*

## Choices (13 Dec 2026)

- `lib/views/dialogue_bar.dart`: `BarButton` (widget key, label, `onTap`, haptic) and `BarSet` (`small`, `big` or none, `oneRow`). `DialogueBar(set:)` draws any set.
- Enabled is `onTap != null`, as before. There is no second flag.
- `BarSet.height` includes the stage front's 3 dp edge: two rows 117 dp, one row with a big button 63 dp, small buttons only 59 dp. A set with only one kind of button is one row.
- In a one-row set the big button is at the right. It takes two times the room of all the small buttons together, so one small + one big is 1 : 2.
- `workoutFrame`, `workoutWorld` and the other layout functions take the bar height as `front`. The default is the two-row height.
- Only `BarSet.workout` exists (HOME uses it with no actions, so all buttons are off, as before). Tickets 06, 08 and 09 add their own sets.
- No new texts: nothing the lifter sees changed. The app's layout did not change, so the 360 x 780 dp checks are the existing ones.

For later tickets:

- 06: the shell places the lifter with `workoutStage` (`lib/views/stage.dart`) and `workoutArena` (`lib/main.dart`). They use the default height. Pass them the one-row height, or the lifter and the scene do not agree.
- 08: the mockup shows BACK as a big button that is not lime. `BarButton` has no quiet look yet; add it there.
